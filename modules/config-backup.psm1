# modules/config-backup.psm1
# Configuration backup and restore: registry exports, app config bidirectional backup/restore, checklist trigger.
# Uses Write-Status, Write-ModuleSummary from lib/common.psm1 and Set-RegistryTweak from lib/registry.psm1 (loaded by orchestrator).

# --- Private: Export-RegistryBackup ---

function Export-RegistryBackup {
    <#
    .SYNOPSIS
    Exports HKCU, HKLM\SOFTWARE, and HKLM\SYSTEM\CurrentControlSet to timestamped .reg files.
    Uses E:\Backups\Registry when E: exists, falls back to backups\Registry in the repo.
    #>
    Write-Status -Status "INFO" -Message "Starting registry backup"

    $timestamp = Get-Date -Format 'yyyy-MM-dd'

    # Primary: E:\Backups\Registry. Fallback: repo backups\Registry
    if (Test-Path "E:\") {
        $backupDir = "E:\Backups\Registry"
    }
    else {
        $backupDir = Join-Path $PSScriptRoot "..\backups\Registry"
        Write-Status -Status "INFO" -Message "E: drive not found, using local fallback" -Detail $backupDir
    }

    if (-not (Test-Path $backupDir)) {
        New-Item -Path $backupDir -ItemType Directory -Force | Out-Null
        Write-Status -Status "DONE" -Message "Created registry backup directory" -Detail $backupDir
    }

    $hives = @(
        @{ Name = "HKCU"; Key = "HKCU"; Slow = $false },
        @{ Name = "HKLM_SOFTWARE"; Key = "HKLM\SOFTWARE"; Slow = $true },
        @{ Name = "HKLM_SYSTEM_CCS"; Key = "HKLM\SYSTEM\CurrentControlSet"; Slow = $false }
    )

    foreach ($hive in $hives) {
        $outFile = Join-Path $backupDir "$($hive.Name)_$timestamp.reg"

        if ($hive.Slow) {
            Write-Status -Status "INFO" -Message "HKLM\SOFTWARE export may take 30-60 seconds"
        }

        $result = reg.exe export $hive.Key $outFile /y 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Status -Status "DONE" -Message "Registry backup: $($hive.Name)"
        }
        else {
            Write-Status -Status "FAIL" -Message "Registry backup: $($hive.Name)" -Detail "$result"
        }
    }
}

# --- Private: Get-AppDataConfig ---

function Get-AppDataConfig {
    <#
    .SYNOPSIS
    Reads and returns config/appdata-backup.json manifest.
    #>
    $configPath = Join-Path $PSScriptRoot "..\config\appdata-backup.json"

    if (-not (Test-Path $configPath)) {
        Write-Status -Status "FAIL" -Message "AppData config not found" -Detail $configPath
        return $null
    }

    $config = Get-Content $configPath -Raw | ConvertFrom-Json
    return $config
}

# --- Private: Copy-AppConfig ---

function Copy-AppConfig {
    <#
    .SYNOPSIS
    Core bidirectional copy. Copies source to destination with idempotent skip-if-exists.
    #>
    param(
        [string]$Source,
        [string]$Destination,
        [string]$AppName,
        [string]$Type  # "directory" or "file"
    )

    if (-not (Test-Path $Source)) {
        Write-Status -Status "SKIP" -Message "Config: $AppName" -Detail "Source not found: $Source"
        return
    }

    if (Test-Path $Destination) {
        Write-Status -Status "SKIP" -Message "Config: $AppName" -Detail "Already exists at destination"
        return
    }

    # Create parent directory if needed
    $parentDir = Split-Path $Destination -Parent
    if (-not (Test-Path $parentDir)) {
        New-Item -Path $parentDir -ItemType Directory -Force | Out-Null
    }

    if ($Type -eq "directory") {
        Copy-Item -Path $Source -Destination $Destination -Recurse -Force
    }
    else {
        Copy-Item -Path $Source -Destination $Destination -Force
    }

    Write-Status -Status "DONE" -Message "Config: $AppName"
}

# --- Private: Restore-AppConfigs ---

function Restore-AppConfigs {
    <#
    .SYNOPSIS
    Reads manifest and restores app configs from E:\Backups into AppData.
    Restore direction: E:\Backups -> AppData
    #>
    Write-Status -Status "INFO" -Message "Restoring app configs from backup"

    $config = Get-AppDataConfig
    if ($null -eq $config) { return }

    $backupRoot = $config.backup_root

    foreach ($app in $config.apps) {
        $expandedSource = [Environment]::ExpandEnvironmentVariables($app.source)
        $backupPath = Join-Path $backupRoot $app.backup_dir

        # Restore direction: backup -> AppData
        Copy-AppConfig -Source $backupPath -Destination $expandedSource -AppName $app.name -Type $app.type
    }
}

# --- Private: Backup-AppConfigs ---

function Backup-AppConfigs {
    <#
    .SYNOPSIS
    Reads manifest and backs up app configs from AppData to E:\Backups.
    Backup direction: AppData -> E:\Backups
    #>
    Write-Status -Status "INFO" -Message "Backing up app configs to backup location"

    $config = Get-AppDataConfig
    if ($null -eq $config) { return }

    $backupRoot = $config.backup_root

    foreach ($app in $config.apps) {
        $expandedSource = [Environment]::ExpandEnvironmentVariables($app.source)
        $backupPath = Join-Path $backupRoot $app.backup_dir

        # Backup direction: AppData -> backup
        Copy-AppConfig -Source $expandedSource -Destination $backupPath -AppName $app.name -Type $app.type
    }
}

# --- Private: Invoke-ConfigBackupChecklists ---

function Invoke-ConfigBackupChecklists {
    <#
    .SYNOPSIS
    Offers to run config-related checklists (peripherals.md, licensed-software.md, account-logins.md)
    using Invoke-Checklist.ps1. Only triggers specific checklists, not all in the directory.
    #>
    $checklistDir = Join-Path $PSScriptRoot "..\checklists"
    $runnerScript = Join-Path $PSScriptRoot "..\scripts\Invoke-Checklist.ps1"

    if (-not (Test-Path $checklistDir)) {
        Write-Status -Status "SKIP" -Message "Config checklists" -Detail "No checklists directory found"
        return
    }

    if (-not (Test-Path $runnerScript)) {
        Write-Status -Status "SKIP" -Message "Config checklists" -Detail "Invoke-Checklist.ps1 not found"
        return
    }

    # Target only these specific config checklists
    $configChecklists = @("peripherals.md", "licensed-software.md", "account-logins.md")

    # Verify at least one exists
    $available = @()
    foreach ($cl in $configChecklists) {
        $clPath = Join-Path $checklistDir $cl
        if (Test-Path $clPath) {
            $available += @{ Name = [System.IO.Path]::GetFileNameWithoutExtension($cl); Path = $clPath }
        }
    }

    if ($available.Count -eq 0) {
        Write-Status -Status "SKIP" -Message "Config checklists" -Detail "No config checklist files found"
        return
    }

    Write-Host ""
    Write-Host "  Configuration backup & restore complete. The following checklists cover" -ForegroundColor Cyan
    Write-Host "  manual setup steps for peripherals, licensed software, and account logins:" -ForegroundColor Cyan
    Write-Host ""
    for ($i = 0; $i -lt $available.Count; $i++) {
        Write-Host "    $($i + 1). $($available[$i].Name)" -ForegroundColor White
    }
    Write-Host ""

    $response = Read-Host "  Run config checklists? (y/n)"
    if ($response -ne 'y') {
        Write-Status -Status "SKIP" -Message "Config checklists" -Detail "User skipped"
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

# --- Exported: Invoke-ConfigBackup ---

function Invoke-ConfigBackup {
    <#
    .SYNOPSIS
    Main entry point called by orchestrator. Exports registry backups, restores app configs
    from E:\Backups into AppData, and offers config-related checklists.

    Note: This runs RESTORE (not backup) because on a fresh install, we want to pull
    configs from E:\Backups into AppData locations before first app launch.
    #>
    [CmdletBinding()]
    param()

    Export-RegistryBackup
    Restore-AppConfigs
    Invoke-ConfigBackupChecklists

    Write-ModuleSummary "Configuration Backup & Restore"
}

# --- Exported: Backup-AppData ---

function Backup-AppData {
    <#
    .SYNOPSIS
    Standalone exported function for manual use (backup direction).
    Users run this BEFORE a reinstall to populate E:\Backups with current app configs.
    #>
    [CmdletBinding()]
    param()

    Write-Status -Status "INFO" -Message "Starting AppData backup (AppData -> E:\Backups)"
    Backup-AppConfigs
    Write-Status -Status "INFO" -Message "AppData backup complete"
}

Export-ModuleMember -Function Invoke-ConfigBackup, Backup-AppData
