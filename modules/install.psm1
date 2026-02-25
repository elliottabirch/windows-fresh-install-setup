# modules/install.psm1
# Program installation: WinGet bootstrap, topological dependency sort, sequential interactive install,
# idempotency via Test-AppInstalled, failure tracking with dependency cascade skip, and retry prompt.
# Uses Write-Status, Write-ModuleSummary, Test-CommandExists, Test-AppInstalled from lib/common.psm1.
# Reads package list from config/packages.json.

# --- Private: Get-InstallConfig ---

function Get-InstallConfig {
    <#
    .SYNOPSIS
    Reads and parses config/packages.json. Returns parsed JSON or $null on failure.
    Same pattern as Get-DebloatConfig in debloat.psm1.
    #>
    $configPath = Join-Path $PSScriptRoot "..\config\packages.json"
    if (-not (Test-Path $configPath)) {
        Write-Status -Status "FAIL" -Message "Package config not found" -Detail $configPath
        return $null
    }
    return (Get-Content -Path $configPath -Raw | ConvertFrom-Json)
}

# --- Private: Initialize-WinGet ---

function Initialize-WinGet {
    <#
    .SYNOPSIS
    Multi-layer WinGet bootstrap. Ensures winget CLI is available before installs begin.
    Layer 1: Check if winget already on PATH.
    Layer 2: Repair-WinGetPackageManager via Microsoft.WinGet.Client PSGallery module.
    Layer 3: Fallback via Add-AppxPackage -RegisterByFamilyName for App Installer.
    Returns $true if winget is available, $false if all layers fail.
    #>

    # Layer 1: Check if winget already works
    if (Test-CommandExists "winget") {
        $ver = winget --version 2>&1 | Select-Object -First 1
        Write-Status -Status "DONE" -Message "WinGet available" -Detail $ver
        return $true
    }

    Write-Status -Status "INFO" -Message "WinGet not found" -Detail "Bootstrapping..."

    # Layer 2: Try Repair-WinGetPackageManager (official Microsoft approach)
    try {
        $progressPreference = 'SilentlyContinue'
        Install-PackageProvider -Name NuGet -Force -ErrorAction Stop | Out-Null
        Install-Module -Name Microsoft.WinGet.Client -Force -Repository PSGallery -ErrorAction Stop | Out-Null
        Repair-WinGetPackageManager -AllUsers -ErrorAction Stop
        Write-Status -Status "DONE" -Message "WinGet bootstrapped" -Detail "via Repair-WinGetPackageManager"
        return $true
    }
    catch {
        Write-Status -Status "FAIL" -Message "Repair-WinGetPackageManager failed" -Detail $_.Exception.Message
    }

    # Layer 3: Fallback -- trigger App Installer registration
    try {
        Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction Stop
        Start-Sleep -Seconds 5
        if (Test-CommandExists "winget") {
            Write-Status -Status "DONE" -Message "WinGet bootstrapped" -Detail "via App Installer registration"
            return $true
        }
    }
    catch {
        Write-Status -Status "FAIL" -Message "App Installer registration failed" -Detail $_.Exception.Message
    }

    Write-Status -Status "FAIL" -Message "WinGet bootstrap failed" -Detail "All methods exhausted -- cannot proceed with program installation"
    return $false
}

# --- Private: Get-InstallOrder ---

function Get-InstallOrder {
    <#
    .SYNOPSIS
    Kahn's algorithm for topological sort of packages based on depends_on fields.
    Input: flat array of all packages (extracted from all categories).
    Returns topologically ordered array. Falls back to original order if cycle detected.
    #>
    param(
        [Parameter(Mandatory)]
        [array]$Packages
    )

    $byId = @{}
    $inDegree = @{}
    $adj = @{}

    foreach ($pkg in $Packages) {
        $byId[$pkg.id] = $pkg
        $inDegree[$pkg.id] = 0
        $adj[$pkg.id] = @()
    }

    foreach ($pkg in $Packages) {
        if ($pkg.depends_on) {
            foreach ($dep in $pkg.depends_on) {
                if ($adj.ContainsKey($dep)) {
                    $adj[$dep] += $pkg.id
                    $inDegree[$pkg.id]++
                }
                # If dep is not in our package set, ignore it (external dependency)
            }
        }
    }

    # Kahn's algorithm: start with nodes that have no incoming edges
    $queue = [System.Collections.Queue]::new()
    foreach ($id in $inDegree.Keys) {
        if ($inDegree[$id] -eq 0) {
            $queue.Enqueue($id)
        }
    }

    $ordered = @()
    while ($queue.Count -gt 0) {
        $current = $queue.Dequeue()
        $ordered += $byId[$current]
        foreach ($neighbor in $adj[$current]) {
            $inDegree[$neighbor]--
            if ($inDegree[$neighbor] -eq 0) {
                $queue.Enqueue($neighbor)
            }
        }
    }

    # Cycle detection: if ordered count doesn't match input, there's a cycle
    if ($ordered.Count -ne $Packages.Count) {
        Write-Status -Status "FAIL" -Message "Dependency cycle detected" -Detail "Falling back to config file order"
        return $Packages
    }

    return $ordered
}

# --- Private: Install-WinGetPackage ---

function Install-WinGetPackage {
    <#
    .SYNOPSIS
    Installs a single package via winget. Checks if already installed first (idempotent).
    Interactive mode (each installer shows its own UI).
    Returns "DONE", "SKIP", or "FAIL".
    #>
    param(
        [Parameter(Mandatory)]
        [string]$PackageId,

        [Parameter(Mandatory)]
        [string]$DisplayName,

        [string]$Override = ""
    )

    # Idempotency: skip if already installed
    if (Test-AppInstalled -PackageId $PackageId) {
        Write-Status -Status "SKIP" -Message "Install $DisplayName" -Detail "Already installed"
        return "SKIP"
    }

    Write-Status -Status "RUN" -Message "Installing $DisplayName" -Detail $PackageId
    Write-Status -Status "INFO" -Message "Check for installer windows" -Detail "Some installers open behind the console -- look for UI prompts"

    # Build winget command arguments
    # Interactive mode per user decision: each installer shows its own UI
    # --accept-source-agreements avoids the source EULA prompt that blocks automation
    $wingetArgs = @("install", "--id", $PackageId, "--exact", "--accept-source-agreements")

    if ($Override -ne "") {
        $wingetArgs += @("--override", $Override)
    }

    # Execute winget install
    & winget @wingetArgs

    # Check exit code
    switch ($LASTEXITCODE) {
        0 {
            Write-Status -Status "DONE" -Message "Install $DisplayName"
            return "DONE"
        }
        -1978335135 {
            # APPINSTALLER_CLI_ERROR_PACKAGE_ALREADY_INSTALLED
            Write-Status -Status "SKIP" -Message "Install $DisplayName" -Detail "Already installed (winget confirmed)"
            return "SKIP"
        }
        default {
            Write-Status -Status "FAIL" -Message "Install $DisplayName" -Detail "Exit code: $LASTEXITCODE"
            return "FAIL"
        }
    }
}

# --- Private: Invoke-BulkInstall ---

function Invoke-BulkInstall {
    <#
    .SYNOPSIS
    Installs all packages in topological order with failure tracking and dependency cascade skip.
    Maintains $failed (direct failures) and $skippedDeps (skipped due to failed dependency) hashtables.
    After all packages: shows summary of failures and offers retry prompt for direct failures.
    Returns summary hashtable with total, done, skip, fail counts.
    #>
    param(
        [Parameter(Mandatory)]
        [array]$OrderedPackages
    )

    $failed = @{}       # id -> error message (direct install failures)
    $skippedDeps = @{}  # id -> blocking dependency id (skipped due to failed dep)
    $doneCount = 0
    $skipCount = 0

    foreach ($pkg in $OrderedPackages) {
        # Check if any depends_on entry is in $failed or $skippedDeps
        $blockedBy = $null
        if ($pkg.depends_on) {
            foreach ($dep in $pkg.depends_on) {
                if ($failed.ContainsKey($dep) -or $skippedDeps.ContainsKey($dep)) {
                    $blockedBy = $dep
                    break
                }
            }
        }

        if ($blockedBy) {
            $skippedDeps[$pkg.id] = $blockedBy
            Write-Status -Status "SKIP" -Message "Install $($pkg.name)" -Detail "Dependency '$blockedBy' failed"
            continue
        }

        # Determine override parameter
        $overrideParam = ""
        if ($pkg.override) {
            $overrideParam = $pkg.override
        }

        $result = Install-WinGetPackage -PackageId $pkg.id -DisplayName $pkg.name -Override $overrideParam
        switch ($result) {
            "DONE" { $doneCount++ }
            "SKIP" { $skipCount++ }
            "FAIL" { $failed[$pkg.id] = "Exit code: $LASTEXITCODE" }
        }
    }

    # Summary of failures
    $totalFailed = $failed.Count + $skippedDeps.Count
    if ($totalFailed -gt 0) {
        Write-Host ""
        Write-Status -Status "INFO" -Message "Installation complete with issues"

        if ($failed.Count -gt 0) {
            Write-Status -Status "INFO" -Message "Direct failures ($($failed.Count)):"
            foreach ($id in $failed.Keys) {
                Write-Status -Status "FAIL" -Message $id -Detail $failed[$id]
            }
        }

        if ($skippedDeps.Count -gt 0) {
            Write-Status -Status "INFO" -Message "Skipped due to dependency failures ($($skippedDeps.Count)):"
            foreach ($id in $skippedDeps.Keys) {
                Write-Status -Status "SKIP" -Message $id -Detail "Blocked by $($skippedDeps[$id])"
            }
        }

        # Retry prompt for direct failures only (not dep-skipped)
        $retryIds = @($failed.Keys)
        if ($retryIds.Count -gt 0) {
            Write-Host ""
            $response = Read-Host "Retry $($retryIds.Count) failed package(s)? (y/n)"
            if ($response -eq "y") {
                Write-Status -Status "INFO" -Message "Retrying failed packages..."
                foreach ($id in $retryIds) {
                    $pkg = $OrderedPackages | Where-Object { $_.id -eq $id }
                    $overrideParam = ""
                    if ($pkg.override) {
                        $overrideParam = $pkg.override
                    }
                    $retryResult = Install-WinGetPackage -PackageId $pkg.id -DisplayName $pkg.name -Override $overrideParam
                    if ($retryResult -eq "DONE") {
                        $doneCount++
                        $failed.Remove($id)
                    }
                }
            }
        }
    }

    return @{
        Total   = $OrderedPackages.Count
        Done    = $doneCount
        Skip    = $skipCount
        Fail    = $failed.Count
        DepSkip = $skippedDeps.Count
    }
}

# --- Private: Invoke-ManualChecklists ---

function Invoke-ManualChecklists {
    <#
    .SYNOPSIS
    Discovers checklist markdown files and offers to walk through each one interactively
    using the Invoke-Checklist.ps1 runner script.
    #>
    $checklistDir = Join-Path $PSScriptRoot "..\checklists"
    $runnerScript = Join-Path $PSScriptRoot "..\scripts\Invoke-Checklist.ps1"

    if (-not (Test-Path $checklistDir)) {
        Write-Status -Status "SKIP" -Message "Manual checklists" -Detail "No checklists directory found"
        return
    }

    if (-not (Test-Path $runnerScript)) {
        Write-Status -Status "SKIP" -Message "Manual checklists" -Detail "Invoke-Checklist.ps1 not found"
        return
    }

    $installChecklists = @("drivers.md", "manual-installs.md", "asus-motherboard.md", "wow-dev-prereqs.md")
    $checklists = $installChecklists | ForEach-Object {
        $path = Join-Path $checklistDir $_
        if (Test-Path $path) { Get-Item $path }
    } | Where-Object { $null -ne $_ }
    if ($checklists.Count -eq 0) {
        Write-Status -Status "SKIP" -Message "Manual checklists" -Detail "No checklist files found"
        return
    }

    Write-Host ""
    Write-Status -Status "INFO" -Message "Manual install checklists available" -Detail "$($checklists.Count) checklist(s)"
    Write-Host ""
    Write-Host "  Automated winget installs are done. The following checklists cover" -ForegroundColor Cyan
    Write-Host "  drivers and programs that need manual download or configuration:" -ForegroundColor Cyan
    Write-Host ""
    for ($i = 0; $i -lt $checklists.Count; $i++) {
        $name = [System.IO.Path]::GetFileNameWithoutExtension($checklists[$i].Name)
        Write-Host "    $($i + 1). $name" -ForegroundColor White
    }
    Write-Host ""

    $response = Read-Host "  Run manual install checklists? (y/n)"
    if ($response -ne 'y') {
        Write-Status -Status "SKIP" -Message "Manual checklists" -Detail "User skipped"
        Write-Host ""
        Write-Host "  To run later:" -ForegroundColor DarkGray
        foreach ($cl in $checklists) {
            Write-Host "    .\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\$($cl.Name)" -ForegroundColor DarkGray
        }
        return
    }

    foreach ($cl in $checklists) {
        $name = [System.IO.Path]::GetFileNameWithoutExtension($cl.Name)
        Write-Host ""
        Write-Status -Status "INFO" -Message "Starting checklist: $name"

        $skipThis = Read-Host "  Run '$name' checklist? (y/s=skip)"
        if ($skipThis -eq 's') {
            Write-Status -Status "SKIP" -Message "Checklist: $name"
            continue
        }

        & $runnerScript -ChecklistPath $cl.FullName
    }
}

# --- Exported: Invoke-Install ---

function Invoke-Install {
    <#
    .SYNOPSIS
    Entry point for program installation. Called by the orchestrator.
    Bootstraps WinGet, reads config/packages.json, resolves dependency order,
    and installs all packages sequentially in interactive mode.

    .PARAMETER ChecklistsOnly
    Skip winget package installation and go straight to manual install checklists.
    Useful when packages are already installed and you only need the checklists.
    #>
    [CmdletBinding()]
    param(
        [switch]$ChecklistsOnly
    )

    Write-Status -Status "INFO" -Message "Program Installation" -Detail "Starting..."

    # If not explicitly set, ask the user
    if (-not $ChecklistsOnly) {
        $mode = Read-Host "  Run mode: (a)ll = winget install + checklists, (c)hecklists only? [a]"
        if ($mode -eq 'c') { $ChecklistsOnly = $true }
    }

    if (-not $ChecklistsOnly) {
        # Step 1: Bootstrap WinGet
        if (-not (Initialize-WinGet)) {
            Write-Status -Status "FAIL" -Message "Program Installation" -Detail "Cannot proceed without WinGet"
            return
        }

        # Step 2: Read package config
        $config = Get-InstallConfig
        if ($null -eq $config) { return }

        # Step 3: Extract flat package list from all categories
        $allPackages = @()
        foreach ($category in $config.categories) {
            Write-Status -Status "INFO" -Message "Category: $($category.name)" -Detail "$($category.packages.Count) package(s)"
            $allPackages += $category.packages
        }

        if ($allPackages.Count -eq 0) {
            Write-Status -Status "INFO" -Message "No packages configured" -Detail "Add packages to config/packages.json"
            Write-ModuleSummary "Program Installation"
            return
        }

        Write-Status -Status "INFO" -Message "Total packages" -Detail "$($allPackages.Count) to process"

        # Step 4: Resolve topological install order
        $orderedPackages = Get-InstallOrder -Packages $allPackages

        # Step 5: Install in order with failure tracking
        $results = Invoke-BulkInstall -OrderedPackages $orderedPackages

        # Step 6: Final summary
        Write-Status -Status "INFO" -Message "Results" -Detail "Done: $($results.Done), Skip: $($results.Skip), Fail: $($results.Fail), DepSkip: $($results.DepSkip)"
    }
    else {
        Write-Status -Status "SKIP" -Message "WinGet package installation" -Detail "ChecklistsOnly mode"
    }

    # Step 7: Offer manual install checklists
    Invoke-ManualChecklists

    Write-ModuleSummary "Program Installation"
}

Export-ModuleMember -Function Invoke-Install
