# windows/lib/checkpoint.psm1
# Reboot checkpoint management for the Windows setup tool.
# Provides scheduled task registration and JSON state persistence for
# resuming setup after a Windows reboot (e.g., after WSL2 installation).

function Register-RebootResume {
    <#
    .SYNOPSIS
    Saves setup state and registers a scheduled task to resume after reboot.

    .PARAMETER ResumeModule
    The module ID to resume from after reboot.

    .PARAMETER CompletedModules
    Array of module IDs that have already completed.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$ResumeModule,

        [string[]]$CompletedModules = @()
    )

    $setupRoot = (Resolve-Path (Join-Path (Join-Path $PSScriptRoot "..") "..")).Path
    $statePath = Join-Path $setupRoot ".setup-state.json"

    # Build state object
    $state = @{
        ResumeModule     = $ResumeModule
        Timestamp        = (Get-Date).ToUniversalTime().ToString("o")
        CompletedModules = $CompletedModules
        Version          = "1"
    }

    # Write BOM-less UTF-8 JSON (NOT Out-File which writes UTF-16LE in PS 5.1)
    $json = $state | ConvertTo-Json -Depth 4
    [System.IO.File]::WriteAllText($statePath, $json)

    # Create a one-time scheduled task to re-launch setup with -Resume
    $setupScript = Join-Path $setupRoot "windows\setup.ps1"
    $action = New-ScheduledTaskAction -Execute "PowerShell.exe" `
        -Argument "-ExecutionPolicy Bypass -NoProfile -File `"$setupScript`" -Resume"
    $trigger = New-ScheduledTaskTrigger -AtLogOn -User $env:USERNAME
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
    Register-ScheduledTask -TaskName "DevSetup-Resume" -Action $action -Trigger $trigger `
        -Settings $settings -Description "Resume dev setup after reboot" -Force | Out-Null

    Write-Host ""
    Write-Host "Setup will resume automatically after reboot." -ForegroundColor Cyan
    Write-Host ""
}

function Remove-RebootResume {
    <#
    .SYNOPSIS
    Removes the scheduled task and deletes the state file.
    #>
    $setupRoot = (Resolve-Path (Join-Path (Join-Path $PSScriptRoot "..") "..")).Path

    Unregister-ScheduledTask -TaskName "DevSetup-Resume" -Confirm:$false -ErrorAction SilentlyContinue
    Remove-Item (Join-Path $setupRoot ".setup-state.json") -ErrorAction SilentlyContinue
}

function Get-ResumeState {
    <#
    .SYNOPSIS
    Reads the setup state file and returns the parsed object.

    .OUTPUTS
    [PSObject] The parsed state object, or $null if no state file exists or version mismatch.
    #>
    $setupRoot = (Resolve-Path (Join-Path (Join-Path $PSScriptRoot "..") "..")).Path
    $statePath = Join-Path $setupRoot ".setup-state.json"

    if (-not (Test-Path $statePath)) {
        return $null
    }

    try {
        $state = Get-Content -Path $statePath -Raw | ConvertFrom-Json

        # Validate version field
        if ($state.Version -ne "1") {
            Write-Warning "Unrecognized state file version: $($state.Version). Ignoring."
            return $null
        }

        return $state
    } catch {
        Write-Warning "Failed to read state file: $($_.Exception.Message)"
        return $null
    }
}

function Request-Reboot {
    <#
    .SYNOPSIS
    Registers the resume checkpoint and prompts the user to reboot.

    .PARAMETER Reason
    The reason for the reboot (displayed to the user).

    .PARAMETER ResumeModule
    The module ID to resume from after reboot.

    .PARAMETER CompletedModules
    Array of module IDs that have already completed.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Reason,

        [Parameter(Mandatory)]
        [string]$ResumeModule,

        [string[]]$CompletedModules = @()
    )

    # Save state and create scheduled task
    Register-RebootResume -ResumeModule $ResumeModule -CompletedModules $CompletedModules

    Write-Host ""
    Write-Host "  ========================================" -ForegroundColor Yellow
    Write-Host "  REBOOT REQUIRED" -ForegroundColor Yellow
    Write-Host "  ========================================" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  Reason: $Reason" -ForegroundColor White
    Write-Host ""
    Write-Host "  Setup will resume automatically after you log back in." -ForegroundColor Cyan
    Write-Host "  Press Enter to reboot now, or close this window to reboot later." -ForegroundColor DarkGray
    Write-Host ""

    Read-Host "  Press Enter to reboot"
    Restart-Computer -Force
}

Export-ModuleMember -Function @(
    'Register-RebootResume',
    'Remove-RebootResume',
    'Get-ResumeState',
    'Request-Reboot'
)
