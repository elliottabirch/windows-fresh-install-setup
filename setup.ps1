# Main Windows Fresh Install Setup orchestrator.
# Self-elevates to admin, runs system check, creates restore point,
# presents menu, dispatches modules with phase banners and dependency enforcement.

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
Import-Module "$PSScriptRoot\lib\registry.psm1" -Force
Import-Module "$PSScriptRoot\lib\menu.psm1" -Force
Import-Module "$PSScriptRoot\lib\checkpoint.psm1" -Force

# --- Logging Setup ---
$logDir = Join-Path $PSScriptRoot "logs"
if (-not (Test-Path $logDir)) { New-Item -Path $logDir -ItemType Directory -Force | Out-Null }
$logFile = Join-Path $logDir "setup_$(Get-Date -Format 'yyyyMMdd_HHmmss').log"
Start-Transcript -Path $logFile -Append

# --- Load Module Registry ---
$registryPath = Join-Path $PSScriptRoot "config\modules.json"
$registry = Get-Content -Path $registryPath -Raw | ConvertFrom-Json
$allModules = $registry.modules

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

    # PowerShell version check
    $psVersion = $PSVersionTable.PSVersion
    Write-Status -Status "INFO" -Message "PowerShell $($psVersion.Major).$($psVersion.Minor)" -Detail "PS 5.1+ required for all modules"

    # WinGet availability (needed for install module)
    if (Test-CommandExists "winget") {
        $wingetVer = ""
        try {
            $wingetVer = winget --version 2>&1 | Select-Object -First 1
        } catch {
            $wingetVer = "(version check failed)"
        }
        Write-Status -Status "DONE" -Message "WinGet installed" -Detail "$wingetVer"
    } else {
        Write-Status -Status "SKIP" -Message "WinGet not found" -Detail "Required for Program Installation module"
    }

    Write-Host ""

    # Reset counters so system check stats don't carry into module runs
    Reset-StatusCounters
}

# --- Restore Point Creation (CONF-01) ---
function New-SetupRestorePoint {
    try {
        Enable-ComputerRestore -Drive "C:\" -ErrorAction SilentlyContinue

        # Bypass 24-hour creation frequency limit
        $regPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore"
        Set-ItemProperty -Path $regPath -Name "SystemRestorePointCreationFrequency" -Value 0 -Type DWord -Force

        Checkpoint-Computer -Description "Pre-FreshInstallSetup" -RestorePointType MODIFY_SETTINGS
        Write-Status -Status "DONE" -Message "System restore point created" -Detail "Pre-FreshInstallSetup"
    }
    catch {
        Write-Status -Status "FAIL" -Message "System restore point" -Detail $_.Exception.Message
    }
}

# --- Phase Banner ---
function Write-PhaseBanner {
    param(
        [Parameter(Mandatory)]
        [string]$PhaseName
    )
    Write-Host ""
    Write-Host "  ========================================" -ForegroundColor Cyan
    Write-Host "  $PhaseName" -ForegroundColor Cyan
    Write-Host "  ========================================" -ForegroundColor Cyan
    Write-Host ""
}

# --- Dependency Enforcement ---
function Test-ModuleDependencies {
    param(
        [Parameter(Mandatory)]
        [PSObject]$Module,

        [Parameter(Mandatory)]
        [hashtable]$Status
    )
    $unmet = @()
    if ($Module.depends) {
        foreach ($depId in $Module.depends) {
            if ($Status[$depId] -ne "DONE") { $unmet += $depId }
        }
    }
    return $unmet
}

$phaseNames = @{
    2 = "Debloating"
    3 = "Privacy & Telemetry"
    4 = "UI & Quality of Life"
    5 = "Program Installation"
    6 = "E: Drive Re-Registration"
    7 = "Gaming Optimization"
    8 = "Configuration Backup"
    9 = "Post-Update Remediation"
}

# Run system check
Show-SystemCheck

# Create restore point before any module modifications
New-SetupRestorePoint

# --- Main Menu Loop ---
do {
    Show-Menu -Modules $allModules -Status $moduleStatus
    $selection = Get-ModuleSelection -Modules $allModules

    if ($selection -eq 'Q') { break }

    if ($selection -eq '0') {
        # Run all modules in order with phase banners
        $currentPhase = 0
        foreach ($mod in ($allModules | Sort-Object { $_.order })) {
            # Skip already completed modules
            if ($moduleStatus[$mod.id] -eq "DONE") {
                Write-Status -Status "SKIP" -Message "$($mod.name)" -Detail "Already completed"
                continue
            }

            # Print phase banner when phase changes
            if ($mod.phase -ne $currentPhase) {
                $currentPhase = $mod.phase
                $phaseName = $phaseNames[$currentPhase]
                if ($phaseName) {
                    Write-PhaseBanner -PhaseName $phaseName
                }
            }

            Reset-StatusCounters
            Write-Host ""
            Write-Host "Running: $($mod.name)" -ForegroundColor Cyan
            Write-Host ""

            # Import and run the module
            $modulePath = Join-Path $PSScriptRoot $mod.script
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
        $selectableModules = @($allModules)
        if ($index -ge 1 -and $index -le $selectableModules.Count) {
            $mod = $selectableModules[$index - 1]

            # Check dependencies before running
            $unmet = Test-ModuleDependencies -Module $mod -Status $moduleStatus
            if ($unmet.Count -gt 0) {
                $unmetNames = ($unmet | ForEach-Object {
                    $depId = $_
                    ($allModules | Where-Object { $_.id -eq $depId }).name
                }) -join ", "
                Write-Host ""
                Write-Host "  WARNING: Unmet dependencies: $unmetNames" -ForegroundColor Yellow
                Write-Host "  These modules have not completed yet." -ForegroundColor Yellow
                Write-Host ""
                $response = Read-Host "  Continue anyway? (y/n)"
                if ($response -ne "y") { continue }
            }

            Reset-StatusCounters
            Write-Host ""
            Write-Host "Running: $($mod.name)" -ForegroundColor Cyan
            Write-Host ""

            # Import and run the module
            $modulePath = Join-Path $PSScriptRoot $mod.script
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
