# modules/gaming.psm1
# Gaming optimization: VBS/HVCI, power plan, Game Mode, services, registry tweaks, NVIDIA DRS, checklists.
# Uses Write-Status, Write-ModuleSummary from lib/common.psm1 and Set-RegistryTweak from lib/registry.psm1 (loaded by orchestrator).

# --- Private: Disable-MemoryIntegrity (GAME-01) ---

function Disable-MemoryIntegrity {
    Write-Status -Status "INFO" -Message "Disabling VBS / Memory Integrity (Core Isolation)"

    # Disable HVCI (Memory Integrity) -- 5-15% FPS improvement in CPU-bound games
    Set-RegistryTweak -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" `
        -Name "Enabled" -Value 0 -Description "Disable Memory Integrity (HVCI)"

    # Disable VBS (Virtualization Based Security)
    Set-RegistryTweak -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" `
        -Name "EnableVirtualizationBasedSecurity" -Value 0 -Description "Disable VBS"

    # DO NOT use bcdedit /set hypervisorlaunchtype off -- that breaks WSL2, Hyper-V, and Docker.
    # Disabling HVCI and VBS via registry is sufficient for the gaming performance benefit
    # while preserving virtualization compatibility.

    Write-Status -Status "INFO" -Message "VBS/HVCI changes require reboot to take effect"
}

# --- Private: Set-GamingPowerPlan (GAME-02) ---

function Set-GamingPowerPlan {
    Write-Status -Status "INFO" -Message "Configuring power plan and Game Mode"

    # High Performance GUID is a well-known constant across Windows versions
    $highPerfGuid = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c"

    # Check current active plan
    $activePlan = powercfg /getactivescheme
    if ($activePlan -match $highPerfGuid) {
        Write-Status -Status "SKIP" -Message "Set High Performance power plan" -Detail "Already active"
    }
    else {
        powercfg /setactive $highPerfGuid
        if ($LASTEXITCODE -eq 0) {
            Write-Status -Status "DONE" -Message "Set High Performance power plan"
        }
        else {
            Write-Status -Status "FAIL" -Message "Set High Performance power plan" -Detail "Exit code: $LASTEXITCODE"
        }
    }

    # Game Mode
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\GameBar" `
        -Name "AutoGameModeEnabled" -Value 1 -Description "Enable Game Mode"

    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\GameBar" `
        -Name "AllowAutoGameMode" -Value 1 -Description "Allow automatic Game Mode activation"
}

# --- Private: Disable-GamingServices (GAME-03) ---

function Disable-GamingServices {
    Write-Status -Status "INFO" -Message "Disabling non-essential services for gaming"

    # DiagTrack NOT included here -- already disabled by privacy.psm1 (PRIV-02)

    foreach ($svcName in @("SysMain", "XblAuthManager", "XblGameSave", "XboxGipSvc", "XboxNetApiSvc")) {
        # Warn about controller impact before XboxGipSvc
        if ($svcName -eq "XboxGipSvc") {
            Write-Status -Status "INFO" -Message "Warning: Disabling XboxGipSvc may affect Xbox/compatible game controllers. Re-enable if controllers stop working."
        }

        try {
            $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
            if ($null -eq $svc) {
                Write-Status -Status "SKIP" -Message "Disable $svcName service" -Detail "Service not found"
                continue
            }
            if ($svc.StartType -eq "Disabled") {
                Write-Status -Status "SKIP" -Message "Disable $svcName service" -Detail "Already disabled"
                continue
            }
            if ($svc.Status -eq "Running") {
                Stop-Service -Name $svcName -Force -ErrorAction Stop
            }
            Set-Service -Name $svcName -StartupType Disabled -ErrorAction Stop
            Write-Status -Status "DONE" -Message "Disable $svcName service"
        }
        catch {
            Write-Status -Status "FAIL" -Message "Disable $svcName service" -Detail $_.Exception.Message
        }
    }
}

# --- Private: Set-GamingRegistryTweaks (GAME-04 + additional evidence-based tweaks) ---

function Set-GamingRegistryTweaks {
    Write-Status -Status "INFO" -Message "Applying gaming registry tweaks"

    # SystemResponsiveness: Reserve only 10% CPU for non-gaming tasks (default is 20%)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" `
        -Name "SystemResponsiveness" -Value 10 `
        -Description "Reserve 10% CPU for non-gaming tasks (default 20%)"

    # Win32PrioritySeparation: Optimize foreground process priority for gaming
    Set-RegistryTweak -Path "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl" `
        -Name "Win32PrioritySeparation" -Value 0x26 `
        -Description "Optimize foreground process priority for gaming"

    # HAGS (Hardware-Accelerated GPU Scheduling)
    # Required for DLSS 3/4 Frame Generation on RTX 40/50 series; ~0.3% avg FPS impact
    Set-RegistryTweak -Path "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" `
        -Name "HwSchMode" -Value 2 `
        -Description "Enable Hardware-Accelerated GPU Scheduling (required for DLSS 3/4 Frame Generation)"

    # MPO disable (Multiplane Overlay)
    # Documented NVIDIA workaround: https://nvidia.custhelp.com/app/answers/detail/a_id/5157
    # Fixes alt-tab stuttering and rendering glitches on Win11 24H2
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Microsoft\Windows\Dwm" `
        -Name "OverlayTestMode" -Value 5 `
        -Description "Disable Multiplane Overlay (fixes alt-tab stuttering on 24H2)"
}

# --- Private: Backup-NvidiaDRS (GAME-06) ---

function Backup-NvidiaDRS {
    Write-Status -Status "INFO" -Message "Backing up NVIDIA DRS profile files"

    $drsPath = "C:\ProgramData\NVIDIA Corporation\Drs"
    # Hardcoded -- only 1 machine, no config variability
    $backupPath = "E:\Backups\NVIDIA\Drs"
    $drsFiles = @("nvdrsdb0.bin", "nvdrsdb1.bin", "nvdrssel.bin")

    if (-not (Test-Path $drsPath)) {
        Write-Status -Status "SKIP" -Message "NVIDIA DRS backup" -Detail "DRS folder not found (drivers not installed?)"
        return
    }

    if (-not (Test-Path $backupPath)) {
        New-Item -Path $backupPath -ItemType Directory -Force | Out-Null
        Write-Status -Status "DONE" -Message "Created backup directory" -Detail $backupPath
    }

    foreach ($file in $drsFiles) {
        $src = Join-Path $drsPath $file
        if (Test-Path $src) {
            Copy-Item -Path $src -Destination (Join-Path $backupPath $file) -Force
            Write-Status -Status "DONE" -Message "Backup $file"
        }
        else {
            Write-Status -Status "SKIP" -Message "Backup $file" -Detail "Not found in DRS folder"
        }
    }
}

# --- Private: Restore-NvidiaDRS (GAME-06) ---

function Restore-NvidiaDRS {
    <#
    .SYNOPSIS
    Restores NVIDIA DRS profile files from backup. Exported for manual use.
    Not called by Invoke-Gaming -- the nvidia-gaming.md checklist instructs users
    to restore DRS after driver install.
    #>
    Write-Status -Status "INFO" -Message "Restoring NVIDIA DRS profile files from backup"

    $drsPath = "C:\ProgramData\NVIDIA Corporation\Drs"
    $backupPath = "E:\Backups\NVIDIA\Drs"
    $drsFiles = @("nvdrsdb0.bin", "nvdrsdb1.bin", "nvdrssel.bin")

    if (-not (Test-Path $backupPath)) {
        Write-Status -Status "SKIP" -Message "NVIDIA DRS restore" -Detail "Backup folder not found: $backupPath"
        return
    }

    if (-not (Test-Path $drsPath)) {
        Write-Status -Status "SKIP" -Message "NVIDIA DRS restore" -Detail "NVIDIA drivers must be installed first"
        return
    }

    foreach ($file in $drsFiles) {
        $src = Join-Path $backupPath $file
        $dst = Join-Path $drsPath $file
        if (Test-Path $src) {
            Copy-Item -Path $src -Destination $dst -Force
            Write-Status -Status "DONE" -Message "Restore $file"
        }
        else {
            Write-Status -Status "SKIP" -Message "Restore $file" -Detail "Not found in backup"
        }
    }

    Write-Status -Status "INFO" -Message "DRS restore takes effect on next NVIDIA driver load (reboot or driver restart)"
}

# --- Private: Invoke-GamingChecklists ---

function Invoke-GamingChecklists {
    <#
    .SYNOPSIS
    Offers to run gaming-specific checklists (nvidia-gaming.md, game-launchers.md)
    using Invoke-Checklist.ps1. Only triggers specific gaming checklists, not all
    checklists in the directory (unlike install.psm1 which discovers all).
    #>
    $checklistDir = Join-Path $PSScriptRoot "..\checklists"
    $runnerScript = Join-Path $PSScriptRoot "..\scripts\Invoke-Checklist.ps1"

    if (-not (Test-Path $checklistDir)) {
        Write-Status -Status "SKIP" -Message "Gaming checklists" -Detail "No checklists directory found"
        return
    }

    if (-not (Test-Path $runnerScript)) {
        Write-Status -Status "SKIP" -Message "Gaming checklists" -Detail "Invoke-Checklist.ps1 not found"
        return
    }

    # Target only these specific gaming checklists
    $gamingChecklists = @("nvidia-gaming.md", "game-launchers.md")

    # Verify at least one exists
    $available = @()
    foreach ($cl in $gamingChecklists) {
        $clPath = Join-Path $checklistDir $cl
        if (Test-Path $clPath) {
            $available += @{ Name = [System.IO.Path]::GetFileNameWithoutExtension($cl); Path = $clPath }
        }
    }

    if ($available.Count -eq 0) {
        Write-Status -Status "SKIP" -Message "Gaming checklists" -Detail "No gaming checklist files found"
        return
    }

    Write-Host ""
    Write-Host "  Automated gaming tweaks complete. The following checklists cover" -ForegroundColor Cyan
    Write-Host "  settings that need manual configuration:" -ForegroundColor Cyan
    Write-Host ""
    for ($i = 0; $i -lt $available.Count; $i++) {
        Write-Host "    $($i + 1). $($available[$i].Name)" -ForegroundColor White
    }
    Write-Host ""

    $response = Read-Host "  Run gaming checklists? (y/n)"
    if ($response -ne 'y') {
        Write-Status -Status "SKIP" -Message "Gaming checklists" -Detail "User skipped"
        Write-Host ""
        Write-Host "  To run later:" -ForegroundColor DarkGray
        foreach ($cl in $available) {
            Write-Host "    .\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\$([System.IO.Path]::GetFileName($cl.Path))" -ForegroundColor DarkGray
        }
        return
    }

    foreach ($cl in $available) {
        Write-Host ""
        Write-Status -Status "INFO" -Message "Starting checklist: $($cl.Name)"

        $skipThis = Read-Host "  Run '$($cl.Name)' checklist? (y/s=skip)"
        if ($skipThis -eq 's') {
            Write-Status -Status "SKIP" -Message "Checklist: $($cl.Name)"
            continue
        }

        & $runnerScript -ChecklistPath $cl.Path
    }
}

# --- Exported: Invoke-Gaming ---

function Invoke-Gaming {
    <#
    .SYNOPSIS
    Entry point for gaming optimization. Called by the orchestrator.
    Applies scriptable Windows gaming tweaks (VBS/HVCI, power plan, Game Mode,
    services, registry tweaks), backs up NVIDIA DRS profiles, then offers
    gaming-specific checklists for manual NVIDIA and launcher configuration.

    Note: Restore-NvidiaDRS is NOT called here -- it is available as a standalone
    function for manual use. The nvidia-gaming.md checklist instructs users to
    restore DRS after driver install.
    #>
    [CmdletBinding()]
    param()

    Disable-MemoryIntegrity
    Set-GamingPowerPlan
    Disable-GamingServices
    Set-GamingRegistryTweaks
    Backup-NvidiaDRS
    Invoke-GamingChecklists

    Write-ModuleSummary "Gaming Optimization"
}

Export-ModuleMember -Function Invoke-Gaming, Restore-NvidiaDRS
