# modules/remediation.psm1
# Post-update remediation: detect and re-apply settings reverted by Windows Update.
# Uses Write-Status from common.psm1, Set-RegistryTweak and Test-RegistryValue from registry.psm1 (loaded by orchestrator).
# Reads bloatware list from config/debloat.json (single source of truth).
# Does NOT import or call debloat/privacy/ui-tweaks modules -- defines check lists inline per anti-pattern guidance.

# --- Private: Test-RemediationDebounce ---

function Test-RemediationDebounce {
    <#
    .SYNOPSIS
    Checks lockfile to determine if remediation ran recently (within 30 minutes).
    Returns $true if debounced (should skip), $false if clear to run.
    #>
    $lockfilePath = "$env:ProgramData\FreshInstallSetup\remediation.lock"

    if (-not (Test-Path $lockfilePath)) { return $false }

    try {
        $lastRun = Get-Content $lockfilePath -Raw | ForEach-Object { [datetime]::Parse($_.Trim()) }
        $elapsed = (Get-Date) - $lastRun
        return ($elapsed.TotalMinutes -lt 30)
    }
    catch {
        # Corrupted lockfile -- allow run
        return $false
    }
}

# --- Private: Set-RemediationLockfile ---

function Set-RemediationLockfile {
    <#
    .SYNOPSIS
    Writes current ISO 8601 timestamp to lockfile. Creates parent directory if missing.
    #>
    $lockfilePath = "$env:ProgramData\FreshInstallSetup\remediation.lock"
    $dir = Split-Path $lockfilePath -Parent

    if (-not (Test-Path $dir)) {
        New-Item -Path $dir -ItemType Directory -Force | Out-Null
    }
    (Get-Date).ToString("o") | Set-Content -Path $lockfilePath -Force
}

# --- Private: Write-RemediationLog ---

function Write-RemediationLog {
    <#
    .SYNOPSIS
    Appends a JSON Lines entry to the remediation log file.
    Writes to ProgramData fallback always; additionally writes to E: if drive exists.
    #>
    param(
        [string[]]$Remediated = @(),
        [string[]]$Failed = @()
    )

    $entry = @{
        timestamp    = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        remediated   = $Remediated
        failed       = $Failed
        total_fixed  = $Remediated.Count
        total_failed = $Failed.Count
    }

    $line = ($entry | ConvertTo-Json -Compress)

    # Fallback path (always write here)
    $fallbackDir = "$env:ProgramData\FreshInstallSetup"
    if (-not (Test-Path $fallbackDir)) {
        New-Item -Path $fallbackDir -ItemType Directory -Force | Out-Null
    }
    Add-Content -Path "$fallbackDir\remediation.log" -Value $line -Encoding UTF8

    # Primary path: E:\Backups (write additionally if E: exists)
    if (Test-Path "E:\") {
        $primaryDir = "E:\Backups"
        if (-not (Test-Path $primaryDir)) {
            New-Item -Path $primaryDir -ItemType Directory -Force | Out-Null
        }
        Add-Content -Path "$primaryDir\remediation.log" -Value $line -Encoding UTF8
    }
}

# --- Private: Write-RemediationSignal ---

function Write-RemediationSignal {
    <#
    .SYNOPSIS
    Writes signal file for toast notification consumption by the logon toast task.
    #>
    param(
        [string[]]$Items
    )

    $signalPath = "$env:ProgramData\FreshInstallSetup\remediation-signal.json"
    $signalDir = Split-Path $signalPath -Parent

    if (-not (Test-Path $signalDir)) {
        New-Item -Path $signalDir -ItemType Directory -Force | Out-Null
    }

    @{
        Timestamp = (Get-Date).ToString("o")
        Items     = $Items
    } | ConvertTo-Json | Set-Content -Path $signalPath -Force
}

# --- Private: Repair-Bloatware ---

function Repair-Bloatware {
    <#
    .SYNOPSIS
    Checks if previously removed bloatware apps have been reinstalled by Windows Update.
    Removes any that reappeared and re-deprovisions them.
    Returns array of remediated app names.
    #>
    $configPath = Join-Path $PSScriptRoot "..\config\debloat.json"
    if (-not (Test-Path $configPath)) {
        Write-Status -Status "FAIL" -Message "Remediation: debloat.json not found" -Detail $configPath
        return @()
    }

    $config = Get-Content -Path $configPath -Raw | ConvertFrom-Json
    $remediated = @()
    $deprovBase = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\Deprovisioned"

    # Check exact-name apps from remove list
    foreach ($appName in $config.remove) {
        $pkg = Get-AppxPackage -Name $appName -AllUsers -ErrorAction SilentlyContinue
        if ($null -ne $pkg) {
            Write-Status -Status "RUN" -Message "Remediate bloatware: $appName" -Detail "Reinstalled by Windows Update"
            $pkg | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue

            # Re-deprovision
            try {
                $provisioned = Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -eq $appName }
                if ($provisioned) {
                    Remove-AppxProvisionedPackage -Online -PackageName $provisioned.PackageName -ErrorAction Stop | Out-Null
                }
            }
            catch {
                Write-Status -Status "FAIL" -Message "Re-deprovision $appName" -Detail $_.Exception.Message
            }

            # Ensure Deprovisioned registry key exists
            $familyName = if ($pkg.PackageFamilyName) { $pkg.PackageFamilyName } else { "${appName}_8wekyb3d8bbwe" }
            $deprovKey = "$deprovBase\$familyName"
            if (-not (Test-Path $deprovKey)) {
                New-Item -Path $deprovKey -Force | Out-Null
            }

            Write-Status -Status "DONE" -Message "Remediate bloatware: $appName"
            $remediated += $appName
        }
    }

    # Check wildcard patterns
    foreach ($pattern in $config.remove_wildcards) {
        $matchedPkgs = Get-AppxPackage -Name $pattern -AllUsers -ErrorAction SilentlyContinue
        if ($null -eq $matchedPkgs) { continue }

        foreach ($pkg in $matchedPkgs) {
            $pkgName = $pkg.Name

            # Respect keep list
            if ($pkgName -in $config.keep) { continue }

            Write-Status -Status "RUN" -Message "Remediate bloatware: $pkgName" -Detail "Matched wildcard $pattern"
            $pkg | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue

            try {
                $provisioned = Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -eq $pkgName }
                if ($provisioned) {
                    Remove-AppxProvisionedPackage -Online -PackageName $provisioned.PackageName -ErrorAction Stop | Out-Null
                }
            }
            catch {
                Write-Status -Status "FAIL" -Message "Re-deprovision $pkgName" -Detail $_.Exception.Message
            }

            $deprovKey = "$deprovBase\$($pkg.PackageFamilyName)"
            if (-not (Test-Path $deprovKey)) {
                New-Item -Path $deprovKey -Force | Out-Null
            }

            Write-Status -Status "DONE" -Message "Remediate bloatware: $pkgName"
            $remediated += $pkgName
        }
    }

    return $remediated
}

# --- Private: Repair-TelemetryAndServices ---

function Repair-TelemetryAndServices {
    <#
    .SYNOPSIS
    Checks and re-disables telemetry services, registry keys, and scheduled tasks
    that Windows Update is known to re-enable.
    Returns array of remediated item names.
    #>
    $remediated = @()

    # --- Services ---
    $servicesToCheck = @("DiagTrack", "dmwappushservice", "WerSvc", "SysMain")

    foreach ($svcName in $servicesToCheck) {
        $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
        if ($null -eq $svc) { continue }
        if ($svc.StartType -ne 'Disabled') {
            Write-Status -Status "RUN" -Message "Remediate service: $svcName" -Detail "Was re-enabled (StartType: $($svc.StartType))"
            if ($svc.Status -eq 'Running') {
                Stop-Service -Name $svcName -Force -ErrorAction SilentlyContinue
            }
            Set-Service -Name $svcName -StartupType Disabled -ErrorAction SilentlyContinue
            Write-Status -Status "DONE" -Message "Remediate service: $svcName"
            $remediated += "Service:$svcName"
        }
    }

    # --- Telemetry registry keys ---
    $telemetryKeys = @(
        @{ Path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"; Name = "AllowTelemetry"; Value = 1; Desc = "Telemetry level (Required minimum)" }
        @{ Path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection"; Name = "MaxTelemetryAllowed"; Value = 1; Desc = "Maximum telemetry cap" }
    )

    foreach ($key in $telemetryKeys) {
        if (-not (Test-RegistryValue -Path $key.Path -Name $key.Name -ExpectedValue $key.Value)) {
            Set-RegistryTweak -Path $key.Path -Name $key.Name -Value $key.Value -Description "Remediate: $($key.Desc)"
            $remediated += "Registry:$($key.Name)"
        }
    }

    # --- Telemetry scheduled tasks ---
    $telemetryTasks = @(
        @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "Consolidator" }
        @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "UsbCeip" }
        @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "KernelCeipTask" }
        @{ Path = "\Microsoft\Windows\Feedback\Siuf\"; Name = "DmClient" }
        @{ Path = "\Microsoft\Windows\Feedback\Siuf\"; Name = "DmClientOnScenarioDownload" }
        @{ Path = "\Microsoft\XblGameSave\"; Name = "XblGameSaveTask" }
        @{ Path = "\Microsoft\Windows\DiskDiagnostic\"; Name = "Microsoft-Windows-DiskDiagnosticDataCollector" }
        @{ Path = "\Microsoft\Windows\Windows Error Reporting\"; Name = "QueueReporting" }
        @{ Path = "\Microsoft\Windows\Maps\"; Name = "MapsToastTask" }
        @{ Path = "\Microsoft\Windows\Maps\"; Name = "MapsUpdateTask" }
    )

    foreach ($taskDef in $telemetryTasks) {
        $task = Get-ScheduledTask -TaskName $taskDef.Name -TaskPath $taskDef.Path -ErrorAction SilentlyContinue
        if ($null -eq $task) { continue }
        if ($task.State -ne "Disabled") {
            Disable-ScheduledTask -TaskName $taskDef.Name -TaskPath $taskDef.Path -ErrorAction SilentlyContinue | Out-Null
            Write-Status -Status "DONE" -Message "Remediate task: $($taskDef.Name)" -Detail "Was re-enabled"
            $remediated += "Task:$($taskDef.Name)"
        }
    }

    return $remediated
}

# --- Private: Repair-ContentDelivery ---

function Repair-ContentDelivery {
    <#
    .SYNOPSIS
    Checks all ContentDeliveryManager HKCU keys and related notification suppressions.
    Windows cumulative updates are confirmed to reset these by design.
    Returns array of remediated key names.
    #>
    $remediated = @()
    $cdmPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"

    # All 20 ContentDeliveryManager keys (from debloat.psm1 Suppress-Notifications)
    $cdmKeys = @(
        @{ Name = "ContentDeliveryAllowed"; Value = 0; Desc = "Content delivery" }
        @{ Name = "OemPreInstalledAppsEnabled"; Value = 0; Desc = "OEM pre-installed apps" }
        @{ Name = "PreInstalledAppsEnabled"; Value = 0; Desc = "Pre-installed apps" }
        @{ Name = "PreInstalledAppsEverEnabled"; Value = 0; Desc = "Pre-installed apps ever" }
        @{ Name = "SilentInstalledAppsEnabled"; Value = 0; Desc = "Silent app installs" }
        @{ Name = "SoftLandingEnabled"; Value = 0; Desc = "Soft landing tips" }
        @{ Name = "SystemPaneSuggestionsEnabled"; Value = 0; Desc = "System pane suggestions" }
        @{ Name = "FeatureManagementEnabled"; Value = 0; Desc = "Feature management (24H2)" }
        @{ Name = "SubscribedContent-310093Enabled"; Value = 0; Desc = "Welcome Experience" }
        @{ Name = "SubscribedContent-314563Enabled"; Value = 0; Desc = "My People suggestions" }
        @{ Name = "SubscribedContent-338387Enabled"; Value = 0; Desc = "Lock screen tips" }
        @{ Name = "SubscribedContent-338388Enabled"; Value = 0; Desc = "Tips and tricks" }
        @{ Name = "SubscribedContent-338389Enabled"; Value = 0; Desc = "Tips and tricks" }
        @{ Name = "SubscribedContent-338393Enabled"; Value = 0; Desc = "Suggested content in Settings" }
        @{ Name = "SubscribedContent-346480Enabled"; Value = 0; Desc = "Suggested in Settings" }
        @{ Name = "SubscribedContent-346481Enabled"; Value = 0; Desc = "Account-related notifications" }
        @{ Name = "SubscribedContent-353694Enabled"; Value = 0; Desc = "Suggested content in Settings" }
        @{ Name = "SubscribedContent-353696Enabled"; Value = 0; Desc = "Suggested content in Settings" }
        @{ Name = "SubscribedContent-353698Enabled"; Value = 0; Desc = "Timeline suggestions" }
        @{ Name = "SubscribedContent-310094Enabled"; Value = 0; Desc = "Tips, tricks and suggestions" }
    )

    foreach ($key in $cdmKeys) {
        if (-not (Test-RegistryValue -Path $cdmPath -Name $key.Name -ExpectedValue $key.Value)) {
            Set-RegistryTweak -Path $cdmPath -Name $key.Name -Value $key.Value -Description "Remediate: $($key.Desc)"
            $remediated += $key.Name
        }
    }

    # Additional notification suppressions (from debloat.psm1)
    $additionalKeys = @(
        @{ Path = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"; Name = "Start_IrisRecommendations"; Value = 0; Desc = "Start menu Iris recommendations" }
        @{ Path = "HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement"; Name = "ScoobeSystemSettingEnabled"; Value = 0; Desc = "Finish setting up suggestions" }
        @{ Path = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested"; Name = "Enabled"; Value = 0; Desc = "Suggested notifications toast disabled" }
    )

    foreach ($key in $additionalKeys) {
        if (-not (Test-RegistryValue -Path $key.Path -Name $key.Name -ExpectedValue $key.Value)) {
            Set-RegistryTweak -Path $key.Path -Name $key.Name -Value $key.Value -Description "Remediate: $($key.Desc)"
            $remediated += $key.Name
        }
    }

    return $remediated
}

# --- Private: Repair-PrivacyToggles ---

function Repair-PrivacyToggles {
    <#
    .SYNOPSIS
    Checks privacy registry keys from privacy.psm1 that may be reset by Windows Update.
    Returns array of remediated key names.
    #>
    $remediated = @()

    $privacyKeys = @(
        @{ Path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo"; Name = "DisabledByGroupPolicy"; Value = 1; Type = "DWord"; Desc = "Advertising ID disabled" }
        @{ Path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System"; Name = "EnableActivityFeed"; Value = 0; Type = "DWord"; Desc = "Activity feed disabled" }
        @{ Path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System"; Name = "PublishUserActivities"; Value = 0; Type = "DWord"; Desc = "Publish user activities disabled" }
        @{ Path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System"; Name = "UploadUserActivities"; Value = 0; Type = "DWord"; Desc = "Upload user activities disabled" }
        @{ Path = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy"; Name = "TailoredExperiencesWithDiagnosticDataEnabled"; Value = 0; Type = "DWord"; Desc = "Tailored experiences disabled" }
        @{ Path = "HKCU:\Software\Policies\Microsoft\Windows\CloudContent"; Name = "DisableTailoredExperiencesWithDiagnosticData"; Value = 1; Type = "DWord"; Desc = "Tailored experiences policy" }
    )

    foreach ($key in $privacyKeys) {
        if (-not (Test-RegistryValue -Path $key.Path -Name $key.Name -ExpectedValue $key.Value)) {
            Set-RegistryTweak -Path $key.Path -Name $key.Name -Value $key.Value -Description "Remediate: $($key.Desc)"
            $remediated += $key.Name
        }
    }

    # Location: REG_SZ "Deny" (special case -- needs -Type String)
    $locationPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location"
    if (-not (Test-RegistryValue -Path $locationPath -Name "Value" -ExpectedValue "Deny")) {
        Set-RegistryTweak -Path $locationPath -Name "Value" -Value "Deny" -Type String -Description "Remediate: Location default deny"
        $remediated += "location:Value"
    }

    return $remediated
}

# --- Private: Repair-UISettings ---

function Repair-UISettings {
    <#
    .SYNOPSIS
    Checks UI registry keys from ui-tweaks.psm1 and debloat.psm1 that may be reset by Windows Update.
    Returns array of remediated key names.
    #>
    $remediated = @()
    $explorerAdvancedPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"

    # --- Taskbar settings (from ui-tweaks.psm1 Set-TaskbarDefaults) ---
    $taskbarKeys = @(
        @{ Path = $explorerAdvancedPath; Name = "TaskbarDa"; Value = 0; Desc = "Hide Widgets button" }
        @{ Path = $explorerAdvancedPath; Name = "TaskbarMn"; Value = 0; Desc = "Hide Chat/Teams button" }
        @{ Path = $explorerAdvancedPath; Name = "ShowTaskViewButton"; Value = 0; Desc = "Hide Task View button" }
        @{ Path = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search"; Name = "SearchboxTaskbarMode"; Value = 1; Desc = "Search icon only" }
    )

    # --- Start menu tracking (from debloat.psm1 and privacy.psm1) ---
    $startTrackingKeys = @(
        @{ Path = $explorerAdvancedPath; Name = "Start_TrackDocs"; Value = 0; Desc = "Recently opened items in Start" }
        @{ Path = $explorerAdvancedPath; Name = "Start_TrackProgs"; Value = 0; Desc = "App launch tracking" }
    )

    foreach ($key in $taskbarKeys) {
        if (-not (Test-RegistryValue -Path $key.Path -Name $key.Name -ExpectedValue $key.Value)) {
            Set-RegistryTweak -Path $key.Path -Name $key.Name -Value $key.Value -Description "Remediate: $($key.Desc)"
            $remediated += $key.Name
        }
    }

    foreach ($key in $startTrackingKeys) {
        if (-not (Test-RegistryValue -Path $key.Path -Name $key.Name -ExpectedValue $key.Value)) {
            Set-RegistryTweak -Path $key.Path -Name $key.Name -Value $key.Value -Description "Remediate: $($key.Desc)"
            $remediated += $key.Name
        }
    }

    # --- Classic context menu (from ui-tweaks.psm1 Set-ExplorerDefaults) ---
    # Status (2026-02): Works on 24H2 but Microsoft has signaled deprecation.
    # No alternative registry-only method exists. If this breaks in a future
    # cumulative update, the check will still ensure the key is present but
    # the classic menu may no longer respond to it.
    $contextMenuGuid = "{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}"
    $contextMenuPath = "HKCU:\Software\Classes\CLSID\$contextMenuGuid\InprocServer32"
    $needsContextMenuFix = $false

    if (-not (Test-Path $contextMenuPath)) {
        $needsContextMenuFix = $true
    }
    else {
        $currentDefault = (Get-ItemProperty -Path $contextMenuPath -Name "(Default)" -ErrorAction SilentlyContinue)."(Default)"
        if ($currentDefault -ne "") {
            $needsContextMenuFix = $true
        }
    }

    if ($needsContextMenuFix) {
        try {
            New-Item -Path $contextMenuPath -Force | Out-Null
            Set-ItemProperty -Path $contextMenuPath -Name "(Default)" -Value "" -Force
            Write-Status -Status "DONE" -Message "Remediate: Classic right-click context menu"
            $remediated += "ClassicContextMenu"
        }
        catch {
            Write-Status -Status "FAIL" -Message "Remediate: Classic right-click context menu" -Detail $_.Exception.Message
        }
    }

    # --- Start menu recommended section (from ui-tweaks.psm1 Set-StartMenuDefaults) ---
    $startMenuKeys = @(
        @{ Path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer"; Name = "HideRecommendedSection"; Value = 1; Desc = "Hide Start Recommended (policy)" }
        @{ Path = "HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Start"; Name = "HideRecommendedSection"; Value = 1; Desc = "Hide Start Recommended (PolicyManager)" }
        @{ Path = "HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Education"; Name = "IsEducationEnvironment"; Value = 1; Desc = "Education environment flag" }
    )

    foreach ($key in $startMenuKeys) {
        if (-not (Test-RegistryValue -Path $key.Path -Name $key.Name -ExpectedValue $key.Value)) {
            Set-RegistryTweak -Path $key.Path -Name $key.Name -Value $key.Value -Description "Remediate: $($key.Desc)"
            $remediated += $key.Name
        }
    }

    # --- Copilot policies (from debloat.psm1 Disable-SystemFeatures) ---
    $copilotKeys = @(
        @{ Path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot"; Name = "TurnOffWindowsCopilot"; Value = 1; Desc = "Copilot disabled (HKLM)" }
        @{ Path = "HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot"; Name = "TurnOffWindowsCopilot"; Value = 1; Desc = "Copilot disabled (HKCU)" }
    )

    foreach ($key in $copilotKeys) {
        if (-not (Test-RegistryValue -Path $key.Path -Name $key.Name -ExpectedValue $key.Value)) {
            Set-RegistryTweak -Path $key.Path -Name $key.Name -Value $key.Value -Description "Remediate: $($key.Desc)"
            $remediated += $key.Name
        }
    }

    # --- Widgets policy (from debloat.psm1 Disable-SystemFeatures) ---
    if (-not (Test-RegistryValue -Path "HKLM:\SOFTWARE\Policies\Microsoft\Dsh" -Name "AllowNewsAndInterests" -ExpectedValue 0)) {
        Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Dsh" -Name "AllowNewsAndInterests" -Value 0 -Description "Remediate: Widgets policy"
        $remediated += "AllowNewsAndInterests"
    }

    # --- Bing search (from debloat.psm1 Disable-SystemFeatures) ---
    $bingKeys = @(
        @{ Path = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer"; Name = "DisableSearchBoxSuggestions"; Value = 1; Desc = "Bing search suggestions (HKLM)" }
        @{ Path = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search"; Name = "BingSearchEnabled"; Value = 0; Desc = "Bing search (HKCU)" }
    )

    foreach ($key in $bingKeys) {
        if (-not (Test-RegistryValue -Path $key.Path -Name $key.Name -ExpectedValue $key.Value)) {
            Set-RegistryTweak -Path $key.Path -Name $key.Name -Value $key.Value -Description "Remediate: $($key.Desc)"
            $remediated += $key.Name
        }
    }

    return $remediated
}

# --- Private: Register-RemediationTask ---

function Register-RemediationTask {
    <#
    .SYNOPSIS
    Registers the SYSTEM scheduled task triggered by Windows Update Event ID 19.
    Uses CIM class MSFT_TaskEventTrigger (New-ScheduledTaskTrigger lacks event trigger support).
    Idempotent: skips if task already registered.
    #>
    $taskName = "FreshInstallSetup-Remediation"

    # Check if already registered (idempotent)
    $existing = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($null -ne $existing) {
        Write-Status -Status "SKIP" -Message "Register remediation task" -Detail "Already registered"
        return
    }

    # Event trigger: Windows Update success (Event ID 19)
    $triggerClass = Get-CimClass -ClassName MSFT_TaskEventTrigger `
        -Namespace Root/Microsoft/Windows/TaskScheduler
    $trigger = $triggerClass | New-CimInstance -ClientOnly
    $trigger.Enabled = $true
    $trigger.Subscription = @"
<QueryList>
  <Query Id="0" Path="Microsoft-Windows-WindowsUpdateClient/Operational">
    <Select Path="Microsoft-Windows-WindowsUpdateClient/Operational">
      *[System[Provider[@Name='Microsoft-Windows-WindowsUpdateClient'] and EventID=19]]
    </Select>
  </Query>
</QueryList>
"@

    # Resolve runner script path relative to module location
    $setupRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
    $runnerScript = Join-Path $setupRoot "scripts\Invoke-Remediation-Runner.ps1"

    $action = New-ScheduledTaskAction -Execute "PowerShell.exe" `
        -Argument "-ExecutionPolicy Bypass -NoProfile -File `"$runnerScript`""

    $principal = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

    Register-ScheduledTask -TaskName $taskName -Action $action -Principal $principal `
        -Settings $settings -Trigger $trigger `
        -Description "Re-apply debloating/privacy/UI settings after Windows Update" -Force | Out-Null

    Write-Status -Status "DONE" -Message "Register remediation task" -Detail "Triggers on Windows Update Event ID 19"
}

# --- Private: Register-RemediationToastTask ---

function Register-RemediationToastTask {
    <#
    .SYNOPSIS
    Registers the user-context logon task for toast notifications.
    Installs BurntToast module if not available. Creates the toast display script.
    Idempotent: skips if task already registered.
    #>
    $taskName = "FreshInstallSetup-RemediationToast"

    # Check if already registered (idempotent)
    $existing = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($null -ne $existing) {
        Write-Status -Status "SKIP" -Message "Register toast task" -Detail "Already registered"
        return
    }

    # Install BurntToast module if not available
    if (-not (Get-Module -ListAvailable -Name BurntToast)) {
        Install-Module BurntToast -Force -Scope AllUsers -ErrorAction SilentlyContinue
    }

    # Create the toast display script
    $toastScriptDir = "$env:ProgramData\FreshInstallSetup"
    if (-not (Test-Path $toastScriptDir)) {
        New-Item -Path $toastScriptDir -ItemType Directory -Force | Out-Null
    }

    $toastScriptPath = "$toastScriptDir\Show-RemediationToast.ps1"
    $toastScriptContent = @'
# Show-RemediationToast.ps1
# Reads remediation signal file and shows BurntToast notification.
# Called by FreshInstallSetup-RemediationToast scheduled task at user logon.

$signalPath = "$env:ProgramData\FreshInstallSetup\remediation-signal.json"
if (-not (Test-Path $signalPath)) { exit 0 }

try {
    $signal = Get-Content $signalPath -Raw | ConvertFrom-Json
    Remove-Item $signalPath -Force -ErrorAction SilentlyContinue

    # Check BurntToast availability -- skip silently if not installed
    if (-not (Get-Module -ListAvailable -Name BurntToast)) { exit 0 }
    Import-Module BurntToast -ErrorAction SilentlyContinue

    $count = $signal.Items.Count
    New-BurntToastNotification `
        -Text "Windows Setup Remediation", "$count setting(s) were reverted by Windows Update and have been re-applied." `
        -AppLogo $null
}
catch {
    # Fail silently -- toast is non-critical
    exit 0
}
'@

    Set-Content -Path $toastScriptPath -Value $toastScriptContent -Force

    # Register the user-context logon task
    $trigger = New-ScheduledTaskTrigger -AtLogOn
    $action = New-ScheduledTaskAction -Execute "PowerShell.exe" `
        -Argument "-ExecutionPolicy Bypass -NoProfile -WindowStyle Hidden -File `"$toastScriptPath`""
    $principal = New-ScheduledTaskPrincipal -GroupId "BUILTIN\Users" -RunLevel Limited
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

    Register-ScheduledTask -TaskName $taskName -Action $action -Principal $principal `
        -Settings $settings -Trigger $trigger `
        -Description "Show toast notification after remediation re-applies settings" -Force | Out-Null

    Write-Status -Status "DONE" -Message "Register toast task" -Detail "Triggers at user logon"
}

# --- Exported: Invoke-Remediation ---

function Invoke-Remediation {
    <#
    .SYNOPSIS
    Post-update remediation: detect and re-apply settings reverted by Windows Update.
    Registers scheduled tasks on first run (idempotent). Checks 5 categories.
    Uses lockfile debounce to prevent duplicate runs within 30 minutes.
    #>
    [CmdletBinding()]
    param()

    # Register scheduled tasks (idempotent -- registers on first run, skips thereafter)
    Register-RemediationTask
    Register-RemediationToastTask

    # Check lockfile debounce
    if (Test-RemediationDebounce) {
        Write-Status -Status "SKIP" -Message "Post-Update Remediation" -Detail "Last run within 30 minutes"
        return
    }

    # Set lockfile immediately to prevent concurrent runs
    Set-RemediationLockfile

    # Run all 5 repair categories
    $allRemediated = @()
    $allFailed = @()

    try {
        $result = Repair-Bloatware
        if ($result) { $allRemediated += $result }
    }
    catch {
        Write-Status -Status "FAIL" -Message "Repair-Bloatware" -Detail $_.Exception.Message
        $allFailed += "Bloatware"
    }

    try {
        $result = Repair-TelemetryAndServices
        if ($result) { $allRemediated += $result }
    }
    catch {
        Write-Status -Status "FAIL" -Message "Repair-TelemetryAndServices" -Detail $_.Exception.Message
        $allFailed += "TelemetryAndServices"
    }

    try {
        $result = Repair-ContentDelivery
        if ($result) { $allRemediated += $result }
    }
    catch {
        Write-Status -Status "FAIL" -Message "Repair-ContentDelivery" -Detail $_.Exception.Message
        $allFailed += "ContentDelivery"
    }

    try {
        $result = Repair-PrivacyToggles
        if ($result) { $allRemediated += $result }
    }
    catch {
        Write-Status -Status "FAIL" -Message "Repair-PrivacyToggles" -Detail $_.Exception.Message
        $allFailed += "PrivacyToggles"
    }

    try {
        $result = Repair-UISettings
        if ($result) { $allRemediated += $result }
    }
    catch {
        Write-Status -Status "FAIL" -Message "Repair-UISettings" -Detail $_.Exception.Message
        $allFailed += "UISettings"
    }

    # Write signal file for toast notification (only if items were remediated)
    if ($allRemediated.Count -gt 0) {
        Write-RemediationSignal -Items $allRemediated
    }

    # Write log entry (always, even if nothing was remediated)
    Write-RemediationLog -Remediated $allRemediated -Failed $allFailed

    # Output summary
    if ($allRemediated.Count -gt 0 -or $allFailed.Count -gt 0) {
        Write-Status -Status "INFO" -Message "Remediation complete" `
            -Detail "$($allRemediated.Count) items remediated, $($allFailed.Count) failed"
    }
    else {
        Write-Status -Status "INFO" -Message "No reverted settings detected"
    }

    Write-ModuleSummary "Post-Update Remediation"
}

Export-ModuleMember -Function Invoke-Remediation
