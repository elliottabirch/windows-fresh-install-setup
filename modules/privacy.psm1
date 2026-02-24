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

# --- Private: Set-PrivacyToggles ---

function Set-PrivacyToggles {
    Write-Status -Status "INFO" -Message "Configuring privacy toggles"

    # Advertising ID (HKLM policy)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo" `
        -Name "DisabledByGroupPolicy" -Value 1 -Description "Disable advertising ID"

    # Activity history (HKLM policy)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" `
        -Name "EnableActivityFeed" -Value 0 -Description "Disable activity feed"
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" `
        -Name "PublishUserActivities" -Value 0 -Description "Disable publish user activities"
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" `
        -Name "UploadUserActivities" -Value 0 -Description "Disable upload user activities"

    # Tailored Experiences -- two layers (direct setting + policy)
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy" `
        -Name "TailoredExperiencesWithDiagnosticDataEnabled" -Value 0 `
        -Description "Disable tailored experiences"
    Set-RegistryTweak -Path "HKCU:\Software\Policies\Microsoft\Windows\CloudContent" `
        -Name "DisableTailoredExperiencesWithDiagnosticData" -Value 1 `
        -Description "Disable tailored experiences (policy)"

    # Location -- per-app HKCU ConsentStore default deny (not global HKLM disable)
    # REG_SZ "Deny" defaults location to off for all apps, but users can still
    # enable per-app via Settings > Privacy > Location
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location" `
        -Name "Value" -Value "Deny" -Type String -Description "Default deny location access (per-app override via Settings)"

    # Remove the old HKLM global disable if it exists (from previous code or prior runs)
    # This undoes the global disable to allow per-app control
    $hklmLocationPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors"
    if (Test-Path $hklmLocationPath) {
        Remove-ItemProperty -Path $hklmLocationPath -Name "DisableLocation" -ErrorAction SilentlyContinue
        Write-Status -Status "DONE" -Message "Remove global location disable" -Detail "Allows per-app control"
    }

    # Online Speech Recognition
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy" `
        -Name "HasAccepted" -Value 0 -Description "Disable online speech recognition"

    # Find My Device
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\FindMyDevice" `
        -Name "AllowFindMyDevice" -Value 0 -Description "Disable Find My Device"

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

    # App Launch Tracking -- prevents Windows from tracking which apps you launch
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" `
        -Name "Start_TrackProgs" -Value 0 -Description "Disable app launch tracking"
}

# --- Private: Disable-WindowsSpotlight ---

function Disable-WindowsSpotlight {
    Write-Status -Status "INFO" -Message "Disabling Windows Spotlight and lock screen suggestions"

    # Use ContentDeliveryManager HKCU keys (Home/Pro compatible).
    # Do NOT use the Enterprise-only CloudContent "DisableWindowsSpotlight*" policy
    # -- it has no effect on Home/Pro.
    $cdmPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"

    Set-RegistryTweak -Path $cdmPath -Name "RotatingLockScreenEnabled" -Value 0 `
        -Description "Disable Windows Spotlight on lock screen"

    Set-RegistryTweak -Path $cdmPath -Name "RotatingLockScreenOverlayEnabled" -Value 0 `
        -Description "Disable lock screen tips and fun facts overlay"

    # Also set in debloat.psm1 Suppress-Notifications -- intentional redundancy for
    # module self-containment (Set-RegistryTweak is idempotent, skips if already set)
    Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-338387Enabled" -Value 0 `
        -Description "Disable lock screen tips subscribed content"

    # This specific CloudContent key works on Pro (harmless no-op on Home).
    # NOT the same as the Enterprise-only "DisableWindowsSpotlight*" policy key.
    Set-RegistryTweak -Path "HKCU:\Software\Policies\Microsoft\Windows\CloudContent" `
        -Name "DisableSpotlightCollectionOnDesktop" -Value 1 `
        -Description "Disable Windows Spotlight on desktop"
}

# --- Private: Set-DeliveryOptimization ---

function Set-DeliveryOptimization {
    Write-Status -Status "INFO" -Message "Setting Delivery Optimization to This PC only"

    # DODownloadMode=0 disables P2P but keeps DO service for CDN acceleration. Do NOT disable DoSvc.
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization" `
        -Name "DODownloadMode" -Value 0 `
        -Description "Set Delivery Optimization to HTTP Only (no P2P)"
}

# --- Private: Disable-TelemetryTasks ---

function Disable-TelemetryTasks {
    # Disable only (not delete) -- reversible. Phase 9 remediation can re-disable if Windows Update re-enables.
    Write-Status -Status "INFO" -Message "Disabling telemetry scheduled tasks"

    $telemetryTasks = @(
        # Customer Experience Improvement Program
        @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "Consolidator" }
        @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "UsbCeip" }
        @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "KernelCeipTask" }
        # Device Management / Feedback
        @{ Path = "\Microsoft\Windows\Feedback\Siuf\"; Name = "DmClient" }
        @{ Path = "\Microsoft\Windows\Feedback\Siuf\"; Name = "DmClientOnScenarioDownload" }
        # Xbox telemetry
        @{ Path = "\Microsoft\XblGameSave\"; Name = "XblGameSaveTask" }
        # Disk diagnostic data
        @{ Path = "\Microsoft\Windows\DiskDiagnostic\"; Name = "Microsoft-Windows-DiskDiagnosticDataCollector" }
        # Windows Error Reporting queue
        @{ Path = "\Microsoft\Windows\Windows Error Reporting\"; Name = "QueueReporting" }
        # Maps telemetry
        @{ Path = "\Microsoft\Windows\Maps\"; Name = "MapsToastTask" }
        @{ Path = "\Microsoft\Windows\Maps\"; Name = "MapsUpdateTask" }
    )

    foreach ($taskDef in $telemetryTasks) {
        $task = Get-ScheduledTask -TaskName $taskDef.Name -TaskPath $taskDef.Path -ErrorAction SilentlyContinue
        if ($null -eq $task) {
            Write-Status -Status "SKIP" -Message "Disable task $($taskDef.Name)" -Detail "Not found"
            continue
        }
        if ($task.State -eq "Disabled") {
            Write-Status -Status "SKIP" -Message "Disable task $($taskDef.Name)" -Detail "Already disabled"
            continue
        }
        Disable-ScheduledTask -TaskName $taskDef.Name -TaskPath $taskDef.Path -ErrorAction SilentlyContinue | Out-Null
        Write-Status -Status "DONE" -Message "Disable task $($taskDef.Name)"
    }
}

# --- Exported: Invoke-Privacy ---

function Invoke-Privacy {
    [CmdletBinding()]
    param()
    Set-TelemetrySettings
    Disable-TelemetryServices
    Set-PrivacyToggles
    Disable-WindowsSpotlight
    Set-DeliveryOptimization
    Disable-TelemetryTasks
}

Export-ModuleMember -Function Invoke-Privacy
