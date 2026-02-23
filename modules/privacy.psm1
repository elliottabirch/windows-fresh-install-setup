# modules/privacy.psm1
# Privacy and telemetry module: diagnostic data, DiagTrack, advertising ID, activity history, location, inking/typing telemetry.
# Uses Write-Status from common.psm1 and Set-RegistryTweak from registry.psm1 (loaded by orchestrator).

# --- Private: Set-PrivacySettings ---

function Set-PrivacySettings {
    Write-Status -Status "INFO" -Message "Applying privacy and telemetry settings"

    # Telemetry (HKLM -- machine-wide policy)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" `
        -Name "AllowTelemetry" -Value 0 -Description "Disable telemetry (minimum diagnostic data)"

    # DiagTrack services (use Stop-Service + Set-Service, not registry)
    foreach ($svcName in @("DiagTrack", "dmwappushservice")) {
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

    # Advertising ID (HKLM)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo" `
        -Name "DisabledByGroupPolicy" -Value 1 -Description "Disable advertising ID"

    # Activity history (HKLM policy)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" `
        -Name "EnableActivityFeed" -Value 0 -Description "Disable activity feed"
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" `
        -Name "PublishUserActivities" -Value 0 -Description "Disable publish user activities"
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" `
        -Name "UploadUserActivities" -Value 0 -Description "Disable upload user activities"

    # Location (HKLM policy)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors" `
        -Name "DisableLocation" -Value 1 -Description "Disable location tracking"

    # Inking & typing (HKCU)
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\InputPersonalization" `
        -Name "RestrictImplicitInkCollection" -Value 1 -Description "Restrict implicit ink collection"
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\InputPersonalization" `
        -Name "RestrictImplicitTextCollection" -Value 1 -Description "Restrict implicit text collection"
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\InputPersonalization\TrainedDataStore" `
        -Name "HarvestContacts" -Value 0 -Description "Disable contact harvesting for typing"
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Personalization\Settings" `
        -Name "AcceptedPrivacyPolicy" -Value 0 -Description "Reject personalization privacy policy"

    # Feedback frequency (HKCU)
    Set-RegistryTweak -Path "HKCU:\SOFTWARE\Microsoft\Siuf\Rules" `
        -Name "NumberOfSIUFInPeriod" -Value 0 -Description "Disable feedback prompts"
    Remove-ItemProperty -Path "HKCU:\SOFTWARE\Microsoft\Siuf\Rules" -Name "PeriodInNanoSeconds" -ErrorAction SilentlyContinue
}

# --- Exported: Invoke-Privacy ---

function Invoke-Privacy {
    [CmdletBinding()]
    param()
    Set-PrivacySettings
}

Export-ModuleMember -Function Invoke-Privacy
