# modules/edrive.psm1
# E: drive re-registration: Start Menu shortcuts, Defender exclusions, startup entries, uninstall registry entries.
# Makes portable apps on E:\Utilities visible to Windows -- searchable in Start Menu, auto-starting on boot,
# excluded from Defender false positives, and listed in Settings > Apps.
# Uses Write-Status, Write-ModuleSummary from lib/common.psm1 and Set-RegistryTweak from lib/registry.psm1 (loaded by orchestrator).
# Reads app manifest from config/edrive.json.

# --- Private: Get-EDriveConfig ---

function Get-EDriveConfig {
    <#
    .SYNOPSIS
    Reads and parses config/edrive.json. Returns parsed JSON or $null on failure.
    Same pattern as Get-DebloatConfig in debloat.psm1.
    #>
    $configPath = Join-Path $PSScriptRoot "..\config\edrive.json"
    if (-not (Test-Path $configPath)) {
        Write-Status -Status "FAIL" -Message "E: drive config not found" -Detail $configPath
        return $null
    }
    return (Get-Content -Path $configPath -Raw | ConvertFrom-Json)
}

# --- Private: New-StartMenuShortcut ---

function New-StartMenuShortcut {
    <#
    .SYNOPSIS
    Creates a .lnk shortcut in the system-wide Start Menu Programs folder.
    Uses WScript.Shell COM object. Idempotent: skips if shortcut already exists.
    COM object is released in finally block to prevent resource leaks.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$AppName,

        [Parameter(Mandatory)]
        [string]$ExePath,

        [Parameter(Mandatory)]
        [string]$WorkingDir
    )

    $shortcutDir = "C:\ProgramData\Microsoft\Windows\Start Menu\Programs"
    $shortcutPath = Join-Path $shortcutDir "$AppName.lnk"

    if (Test-Path $shortcutPath) {
        Write-Status -Status "SKIP" -Message "Start Menu shortcut: $AppName" -Detail "Already exists"
        return
    }

    $wshShell = $null
    try {
        $wshShell = New-Object -ComObject WScript.Shell
        $shortcut = $wshShell.CreateShortcut($shortcutPath)
        $shortcut.TargetPath = $ExePath
        $shortcut.WorkingDirectory = $WorkingDir
        $shortcut.IconLocation = "$ExePath,0"
        $shortcut.Description = $AppName
        $shortcut.Save()
        Write-Status -Status "DONE" -Message "Start Menu shortcut: $AppName"
    }
    catch {
        Write-Status -Status "FAIL" -Message "Start Menu shortcut: $AppName" -Detail $_.Exception.Message
    }
    finally {
        if ($null -ne $wshShell) {
            [System.Runtime.Interopservices.Marshal]::ReleaseComObject($wshShell) | Out-Null
        }
    }
}

# --- Private: New-StartupEntry ---

function New-StartupEntry {
    <#
    .SYNOPSIS
    Creates an HKCU Run key entry so the app auto-starts on login.
    Uses Set-RegistryTweak from lib/registry.psm1 for idempotent write.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$AppName,

        [Parameter(Mandatory)]
        [string]$ExePath
    )

    $runKeyPath = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"
    Set-RegistryTweak -Path $runKeyPath -Name $AppName -Value "`"$ExePath`"" `
        -Type "String" -Description "Startup: $AppName"
}

# --- Private: Add-DefenderExclusion ---

function Add-DefenderExclusion {
    <#
    .SYNOPSIS
    Adds a folder exclusion to Windows Defender via Add-MpPreference.
    Idempotent: checks existing exclusions first and skips if already present.
    Folder-level exclusions cover exe + driver/DLL files (e.g., WinRing0x64.sys).
    #>
    param(
        [Parameter(Mandatory)]
        [string]$AppName,

        [Parameter(Mandatory)]
        [string]$FolderPath
    )

    $existing = (Get-MpPreference).ExclusionPath
    if ($existing -and ($FolderPath -in $existing)) {
        Write-Status -Status "SKIP" -Message "Defender exclusion: $AppName" -Detail "Already excluded"
        return
    }

    try {
        Add-MpPreference -ExclusionPath $FolderPath -Force -ErrorAction Stop
        Write-Status -Status "DONE" -Message "Defender exclusion: $AppName" -Detail $FolderPath
    }
    catch {
        Write-Status -Status "FAIL" -Message "Defender exclusion: $AppName" -Detail $_.Exception.Message
    }
}

# --- Private: New-UninstallEntry ---

function New-UninstallEntry {
    <#
    .SYNOPSIS
    Creates an HKLM Uninstall registry key so the app appears in Settings > Apps > Installed Apps.
    Uses EDrive_ prefix to avoid naming collisions with official installers (per pitfall #4).
    Idempotent: skips if registry key already exists.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$AppName,

        [Parameter(Mandatory)]
        [string]$InstallLocation,

        [Parameter(Mandatory)]
        [string]$ExePath
    )

    $keyPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\EDrive_$AppName"

    if (Test-Path $keyPath) {
        Write-Status -Status "SKIP" -Message "Uninstall entry: $AppName" -Detail "Already registered"
        return
    }

    try {
        New-Item -Path $keyPath -Force | Out-Null
        Set-ItemProperty -Path $keyPath -Name "DisplayName" -Value $AppName -Type String -Force
        Set-ItemProperty -Path $keyPath -Name "InstallLocation" -Value $InstallLocation -Type String -Force
        Set-ItemProperty -Path $keyPath -Name "DisplayIcon" -Value "$ExePath,0" -Type String -Force
        Set-ItemProperty -Path $keyPath -Name "NoModify" -Value 1 -Type DWord -Force
        Set-ItemProperty -Path $keyPath -Name "NoRepair" -Value 1 -Type DWord -Force
        Set-ItemProperty -Path $keyPath -Name "UninstallString" -Value "" -Type String -Force
        Set-ItemProperty -Path $keyPath -Name "Publisher" -Value "E: Drive Portable" -Type String -Force
        Write-Status -Status "DONE" -Message "Uninstall entry: $AppName"
    }
    catch {
        Write-Status -Status "FAIL" -Message "Uninstall entry: $AppName" -Detail $_.Exception.Message
    }
}

# --- Private: Show-FallbackSummary ---

function Show-FallbackSummary {
    <#
    .SYNOPSIS
    Prints a summary report of missing E: drive apps with actionable install instructions.
    Groups apps into: winget-installable, manual download (URL only), and no fallback available.
    #>
    param(
        [Parameter(Mandatory)]
        [array]$MissingApps
    )

    Write-Host ""
    Write-Status -Status "INFO" -Message "Missing E: drive apps" -Detail "$($MissingApps.Count) app(s) not found"

    $wingetApps = $MissingApps | Where-Object { $_.fallback.winget }
    $urlApps = $MissingApps | Where-Object { $_.fallback.url -and -not $_.fallback.winget }
    $noFallback = $MissingApps | Where-Object { -not $_.fallback }

    if ($wingetApps.Count -gt 0) {
        Write-Host ""
        Write-Host "  Install via winget:" -ForegroundColor Cyan
        foreach ($app in $wingetApps) {
            Write-Host "    winget install --id $($app.fallback.winget) --exact" -ForegroundColor White
        }
    }

    if ($urlApps.Count -gt 0) {
        Write-Host ""
        Write-Host "  Download manually:" -ForegroundColor Cyan
        foreach ($app in $urlApps) {
            Write-Host "    $($app.name): $($app.fallback.url)" -ForegroundColor White
        }
    }

    if ($noFallback.Count -gt 0) {
        Write-Host ""
        Write-Host "  No fallback available:" -ForegroundColor Yellow
        foreach ($app in $noFallback) {
            Write-Host "    $($app.name)" -ForegroundColor Yellow
        }
    }
}

# --- Exported: Invoke-EDrive ---

function Invoke-EDrive {
    <#
    .SYNOPSIS
    Entry point for E: drive portable app registration. Called by the orchestrator.
    Reads config/edrive.json, iterates apps, and applies registration operations per app flags.
    When E:\Utilities is absent or individual apps are missing, collects into fallback report.

    Flag processing order per app: D -> S -> M -> U
    D (Defender exclusion) MUST run before S (Startup) to prevent WinRing0 driver quarantine.
    #>
    [CmdletBinding()]
    param()

    # Load config
    $config = Get-EDriveConfig
    if ($null -eq $config) { return }

    Write-Status -Status "INFO" -Message "E: Drive Re-Registration" -Detail "$($config.apps.Count) app(s) in manifest"

    # Check if base path exists
    if (-not (Test-Path $config.base_path)) {
        Write-Status -Status "INFO" -Message "E: drive not found" -Detail "$($config.base_path) is not available"
        Show-FallbackSummary -MissingApps $config.apps
        Write-ModuleSummary "E: Drive Re-Registration"
        return
    }

    # Process each app
    $missing = @()
    foreach ($app in $config.apps) {
        $appFolder = Join-Path $config.base_path $app.path
        $exePath = Join-Path $appFolder $app.exe

        # Check if app folder exists
        if (-not (Test-Path $appFolder)) {
            $missing += $app
            continue
        }

        # Check if exe exists
        if (-not (Test-Path $exePath)) {
            Write-Status -Status "FAIL" -Message "Exe not found: $($app.name)" -Detail $exePath
            continue
        }

        # Process flags in D -> S -> M -> U order (enforced regardless of config array order)
        # D before S is CRITICAL: Defender exclusion must exist before startup
        # to prevent WinRing0 driver quarantine on hardware monitoring tools
        $flags = $app.flags
        if ("D" -in $flags) { Add-DefenderExclusion -AppName $app.name -FolderPath $appFolder }
        if ("S" -in $flags) { New-StartupEntry -AppName $app.name -ExePath $exePath }
        if ("M" -in $flags) { New-StartMenuShortcut -AppName $app.name -ExePath $exePath -WorkingDir $appFolder }
        if ("U" -in $flags) { New-UninstallEntry -AppName $app.name -InstallLocation $appFolder -ExePath $exePath }
    }

    # Show fallback summary for missing apps
    if ($missing.Count -gt 0) {
        Show-FallbackSummary -MissingApps $missing
    }

    Write-ModuleSummary "E: Drive Re-Registration"
}

Export-ModuleMember -Function Invoke-EDrive
