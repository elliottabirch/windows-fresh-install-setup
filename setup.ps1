# windows/setup.ps1
# Main Windows setup orchestrator.
# Self-elevates to admin, runs system check, presents menu, dispatches modules.

param([switch]$Resume)

# --- Self-Elevation Block ---
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)) {
    $arguments = "-ExecutionPolicy Bypass -NoProfile -File `"$PSCommandPath`""
    if ($Resume) { $arguments += " -Resume" }
    Start-Process PowerShell.exe -Verb RunAs -ArgumentList $arguments
    exit
}

# We are admin from here
Set-Location $PSScriptRoot

# --- Module Imports ---
Import-Module "$PSScriptRoot\lib\common.psm1" -Force
Import-Module "$PSScriptRoot\lib\menu.psm1" -Force
Import-Module "$PSScriptRoot\lib\checkpoint.psm1" -Force

# --- Logging Setup ---
$logDir = Join-Path (Join-Path $PSScriptRoot "..") "logs"
if (-not (Test-Path $logDir)) { New-Item -Path $logDir -ItemType Directory -Force | Out-Null }
$logFile = Join-Path $logDir "setup_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"
Start-Transcript -Path $logFile -Append

# --- Load Module Registry ---
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$registryPath = Join-Path $repoRoot "config\modules.json"
$registry = Get-Content -Path $registryPath -Raw | ConvertFrom-Json
$allModules = $registry.modules
$windowsModules = @($allModules | Where-Object { $_.platform -eq "windows" })

# --- Resume Check ---
$moduleStatus = @{}

if ($Resume) {
    $resumeState = Get-ResumeState
    if ($null -ne $resumeState) {
        Write-Host ""
        Write-Host "Resuming setup..." -ForegroundColor Cyan
        Write-Host ""

        # Mark previously completed modules as DONE
        foreach ($completedId in $resumeState.CompletedModules) {
            $moduleStatus[$completedId] = "DONE"
        }

        # Clean up the scheduled task
        Remove-RebootResume
    }
}

# --- System Check Scan ---
function Show-SystemCheck {
    Write-Host ""
    Write-Host "System Check" -ForegroundColor Cyan
    Write-Host "============" -ForegroundColor Cyan
    Write-Host ""

    # OS info
    $os = (Get-CimInstance Win32_OperatingSystem).Caption
    $build = [Environment]::OSVersion.Version.Build
    Write-Status -Status "INFO" -Message "OS: $os (Build $build)"

    # Admin status
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
    if ($isAdmin) {
        Write-Status -Status "DONE" -Message "Running as Administrator"
    } else {
        Write-Status -Status "FAIL" -Message "Not running as Administrator"
    }

    # Key tool checks
    $tools = @(
        @{ Name = "Git"; Command = "git"; VersionArg = "--version" },
        @{ Name = "WinGet"; Command = "winget"; VersionArg = "--version" },
        @{ Name = "Scoop"; Command = "scoop"; VersionArg = "--version" },
        @{ Name = "WSL"; Command = "wsl"; VersionArg = "--version" },
        @{ Name = "Node.js"; Command = "node"; VersionArg = "--version" },
        @{ Name = "Python"; Command = "python"; VersionArg = "--version" },
        @{ Name = "PowerShell 7"; Command = "pwsh"; VersionArg = "--version" }
    )

    foreach ($tool in $tools) {
        if (Test-CommandExists $tool.Command) {
            $ver = ""
            try {
                $ver = & $tool.Command $tool.VersionArg 2>&1 | Select-Object -First 1
            } catch {
                $ver = "(version check failed)"
            }
            Write-Status -Status "DONE" -Message "$($tool.Name) installed" -Detail "$ver"
        } else {
            Write-Status -Status "SKIP" -Message "$($tool.Name) not found"
        }
    }

    Write-Host ""

    # Reset counters so system check stats don't carry into module runs
    Reset-StatusCounters
}

# Run system check
Show-SystemCheck

# --- Main Menu Loop ---
do {
    Show-Menu -Modules $allModules -Status $moduleStatus -CurrentPlatform "windows"
    $selection = Get-ModuleSelection -Modules $allModules -CurrentPlatform "windows"

    if ($selection -eq 'Q') { break }

    if ($selection -eq '0') {
        # Run all Windows modules
        foreach ($mod in $windowsModules) {
            # Skip already completed modules
            if ($moduleStatus[$mod.id] -eq "DONE") {
                Write-Status -Status "SKIP" -Message "$($mod.name)" -Detail "Already completed"
                continue
            }

            Reset-StatusCounters
            Write-Host ""
            Write-Host "Running: $($mod.name)" -ForegroundColor Cyan
            Write-Host ""

            # Import and run the module
            $modulePath = Join-Path $repoRoot $mod.script
            Import-Module $modulePath -Force
            Invoke-ModuleWithErrorHandling -ModuleName $mod.name -Action ([scriptblock]::Create("& $($mod.function)"))

            # Update status based on result (if FAIL was recorded, mark as FAIL)
            if ($script:Counters.Fail -gt 0) {
                $moduleStatus[$mod.id] = "FAIL"
            } else {
                $moduleStatus[$mod.id] = "DONE"
            }
        }
    } else {
        # Run single selected module
        $index = [int]$selection
        $selectableModules = @($allModules | Where-Object { $_.platform -eq "windows" })
        if ($index -ge 1 -and $index -le $selectableModules.Count) {
            $mod = $selectableModules[$index - 1]

            Reset-StatusCounters
            Write-Host ""
            Write-Host "Running: $($mod.name)" -ForegroundColor Cyan
            Write-Host ""

            # Import and run the module
            $modulePath = Join-Path $repoRoot $mod.script
            Import-Module $modulePath -Force
            Invoke-ModuleWithErrorHandling -ModuleName $mod.name -Action ([scriptblock]::Create("& $($mod.function)"))

            # Update status
            if ($script:Counters.Fail -gt 0) {
                $moduleStatus[$mod.id] = "FAIL"
            } else {
                $moduleStatus[$mod.id] = "DONE"
            }
        }
    }
} until ($false)

# --- Cleanup ---
Stop-Transcript
