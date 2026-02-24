# modules/privacy.psm1
# Privacy and telemetry module: telemetry settings, service management, privacy toggles, Spotlight, Delivery Optimization, scheduled tasks.
# Uses Write-Status from common.psm1 and Set-RegistryTweak from registry.psm1 (loaded by orchestrator).

# --- Private: Set-TelemetrySettings ---

function Set-TelemetrySettings {
    Write-Status -Status "INFO" -Message "Configuring telemetry to minimum level"

    # AllowTelemetry=1 (Required Diagnostic Data) -- the minimum on Home/Pro.
    # Setting 0 is misleading: Microsoft forces minimum=1 on non-Enterprise SKUs anyway.
    # Real enforcement comes from disabling DiagTrack service + telemetry scheduled tasks.
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" `
        -Name "AllowTelemetry" -Value 1 -Description "Set telemetry to Required (minimum for Home/Pro)"

    # MaxTelemetryAllowed caps the maximum level regardless of user Settings toggle
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" `
        -Name "MaxTelemetryAllowed" -Value 1 -Description "Cap maximum telemetry to Required level"
}

# --- Private: Disable-TelemetryServices ---

function Disable-TelemetryServices {
    Write-Status -Status "INFO" -Message "Disabling telemetry and error reporting services"

    foreach ($svcName in @("DiagTrack", "dmwappushservice", "WerSvc")) {
        try {
            $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
            if ($null -eq $svc) {
                Write-Status -Status "SKIP" -Message "Disable $svcName service" -Detail "Service not found"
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

# --- Private: Set-PrivacyToggles (placeholder -- Task 2 fills this in) ---

# --- Exported: Invoke-Privacy ---

function Invoke-Privacy {
    [CmdletBinding()]
    param()
    Set-PrivacySettings
}

Export-ModuleMember -Function Invoke-Privacy
