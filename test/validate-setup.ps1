<#
.SYNOPSIS
    Validates that the fresh-install setup scripts achieved their intended outcomes.

.DESCRIPTION
    Data-driven validation of all Phase 1-4 outcomes. Each check reads the current
    system state and reports PASS/FAIL/WARN. Dynamically reads config/debloat.json
    for AppX package checks so validation stays in sync with the debloat config.

    Designed to run INSIDE the test VM after setup.ps1 completes.

.PARAMETER Phase
    Which phase(s) to validate. Default: All

.PARAMETER Detailed
    Show details for passing checks (not just failures).

.PARAMETER IdempotencyCheck
    When set, expects all changes to already be applied (second-run validation).
    Currently informational -- identical checks but clarifies intent in output header.

.EXAMPLE
    .\validate-setup.ps1

.EXAMPLE
    .\validate-setup.ps1 -Phase Debloat -Detailed

.EXAMPLE
    .\validate-setup.ps1 -IdempotencyCheck
#>
[CmdletBinding()]
param(
    [ValidateSet("All", "Framework", "Debloat", "Privacy", "UITweaks")]
    [string]$Phase = "All",

    [switch]$Detailed,

    [switch]$IdempotencyCheck
)

$ErrorActionPreference = "Continue"

# ============================================================================
# Helpers
# ============================================================================

$script:Results = @()
$script:PassCount = 0
$script:FailCount = 0
$script:WarnCount = 0
$script:SkipCount = 0

function Add-CheckResult {
    param(
        [Parameter(Mandatory)][string]$Phase,
        [Parameter(Mandatory)][string]$Check,
        [Parameter(Mandatory)][ValidateSet("PASS","FAIL","WARN","SKIP")][string]$Status,
        [string]$Detail = ""
    )

    $script:Results += [PSCustomObject]@{
        Phase  = $Phase
        Check  = $Check
        Status = $Status
        Detail = $Detail
    }

    switch ($Status) {
        "PASS" { $script:PassCount++ }
        "FAIL" { $script:FailCount++ }
        "WARN" { $script:WarnCount++ }
        "SKIP" { $script:SkipCount++ }
    }

    # Live output
    $colors = @{ PASS = "Green"; FAIL = "Red"; WARN = "Yellow"; SKIP = "DarkGray" }
    $tag = "[{0}]" -f $Status.PadRight(4)
    Write-Host $tag -ForegroundColor $colors[$Status] -NoNewline
    Write-Host " $Check" -NoNewline

    if ($Detail -and ($Detailed -or $Status -in @("FAIL", "WARN"))) {
        Write-Host " -- $Detail" -ForegroundColor DarkGray
    }
    else {
        Write-Host ""
    }
}

function Test-RegistryCheck {
    param(
        [Parameter(Mandatory)][string]$Phase,
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)]$Expected,
        [Parameter(Mandatory)][string]$Description
    )

    if (-not (Test-Path $Path)) {
        Add-CheckResult -Phase $Phase -Check $Description -Status "FAIL" -Detail "Registry key not found: $Path"
        return
    }

    $actual = Get-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue
    if ($null -eq $actual) {
        Add-CheckResult -Phase $Phase -Check $Description -Status "FAIL" -Detail "Value '$Name' not found at $Path"
        return
    }

    $actualValue = $actual.$Name
    if ($actualValue -eq $Expected) {
        Add-CheckResult -Phase $Phase -Check $Description -Status "PASS" -Detail "$Name = $actualValue"
    }
    else {
        Add-CheckResult -Phase $Phase -Check $Description -Status "FAIL" -Detail "Expected $Name = $Expected, got $actualValue"
    }
}

function Test-RegistryKeyExists {
    param(
        [Parameter(Mandatory)][string]$Phase,
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][string]$Description,
        [switch]$ShouldNotExist
    )

    $exists = Test-Path $Path
    if ($ShouldNotExist) {
        if (-not $exists) {
            Add-CheckResult -Phase $Phase -Check $Description -Status "PASS" -Detail "Key absent as expected"
        }
        else {
            Add-CheckResult -Phase $Phase -Check $Description -Status "FAIL" -Detail "Key exists but should not: $Path"
        }
    }
    else {
        if ($exists) {
            Add-CheckResult -Phase $Phase -Check $Description -Status "PASS" -Detail "Key exists"
        }
        else {
            Add-CheckResult -Phase $Phase -Check $Description -Status "FAIL" -Detail "Key not found: $Path"
        }
    }
}

function Test-ServiceDisabled {
    param(
        [Parameter(Mandatory)][string]$Phase,
        [Parameter(Mandatory)][string]$ServiceName,
        [Parameter(Mandatory)][string]$Description
    )

    $svc = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if ($null -eq $svc) {
        Add-CheckResult -Phase $Phase -Check $Description -Status "PASS" -Detail "Service not found (acceptable)"
        return
    }

    if ($svc.StartType -eq "Disabled") {
        Add-CheckResult -Phase $Phase -Check $Description -Status "PASS" -Detail "StartType = Disabled"
    }
    else {
        Add-CheckResult -Phase $Phase -Check $Description -Status "FAIL" -Detail "StartType = $($svc.StartType), expected Disabled"
    }
}

function Test-ScheduledTaskDisabled {
    param(
        [Parameter(Mandatory)][string]$Phase,
        [Parameter(Mandatory)][string]$TaskPath,
        [Parameter(Mandatory)][string]$TaskName,
        [Parameter(Mandatory)][string]$Description
    )

    $task = Get-ScheduledTask -TaskPath $TaskPath -TaskName $TaskName -ErrorAction SilentlyContinue
    if ($null -eq $task) {
        Add-CheckResult -Phase $Phase -Check $Description -Status "PASS" -Detail "Task not found (acceptable)"
        return
    }

    if ($task.State -eq "Disabled") {
        Add-CheckResult -Phase $Phase -Check $Description -Status "PASS" -Detail "State = Disabled"
    }
    else {
        Add-CheckResult -Phase $Phase -Check $Description -Status "FAIL" -Detail "State = $($task.State), expected Disabled"
    }
}

function Test-AppxRemoved {
    param(
        [Parameter(Mandatory)][string]$AppName,
        [string]$Description
    )

    if (-not $Description) { $Description = "AppX removed: $AppName" }

    $pkg = Get-AppxPackage -Name $AppName -AllUsers -ErrorAction SilentlyContinue
    if ($null -eq $pkg) {
        Add-CheckResult -Phase "Debloat" -Check $Description -Status "PASS" -Detail "Not installed"
    }
    else {
        Add-CheckResult -Phase "Debloat" -Check $Description -Status "FAIL" -Detail "Still installed: $($pkg.PackageFullName)"
    }
}

function Test-AppxPresent {
    param(
        [Parameter(Mandatory)][string]$AppName,
        [string]$Description
    )

    if (-not $Description) { $Description = "AppX kept: $AppName" }

    $pkg = Get-AppxPackage -Name $AppName -AllUsers -ErrorAction SilentlyContinue
    if ($null -ne $pkg) {
        Add-CheckResult -Phase "Debloat" -Check $Description -Status "PASS" -Detail "Present"
    }
    else {
        Add-CheckResult -Phase "Debloat" -Check $Description -Status "WARN" -Detail "Not found (may not have been pre-installed)"
    }
}

# ============================================================================
# Header
# ============================================================================

Write-Host ""
Write-Host "================================================================" -ForegroundColor White
Write-Host "  Fresh Install Setup -- Validation Report" -ForegroundColor White
if ($IdempotencyCheck) {
    Write-Host "  Mode: IDEMPOTENCY CHECK (second run)" -ForegroundColor Yellow
}
Write-Host "  Phase: $Phase" -ForegroundColor White
Write-Host "  Date:  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor White
Write-Host "================================================================" -ForegroundColor White
Write-Host ""

# ============================================================================
# Resolve repo root (works whether run from test/ or repo root)
# ============================================================================

$scriptDir = $PSScriptRoot
$repoRoot = if (Test-Path (Join-Path $scriptDir "..\config\debloat.json")) {
    (Resolve-Path (Join-Path $scriptDir "..")).Path
}
elseif (Test-Path (Join-Path $scriptDir "config\debloat.json")) {
    $scriptDir
}
else {
    $null
}

# ============================================================================
# Phase 1: Framework
# ============================================================================

if ($Phase -in @("All", "Framework")) {
    Write-Host "--- Phase 1: Framework ---" -ForegroundColor Cyan
    Write-Host ""

    # Check: restore point exists
    try {
        $restorePoints = Get-ComputerRestorePoint -ErrorAction SilentlyContinue
        if ($restorePoints) {
            Add-CheckResult -Phase "Framework" -Check "System restore point exists" -Status "PASS" `
                -Detail "Found $($restorePoints.Count) restore point(s)"
        }
        else {
            Add-CheckResult -Phase "Framework" -Check "System restore point exists" -Status "WARN" `
                -Detail "No restore points found (System Protection may be disabled)"
        }
    }
    catch {
        Add-CheckResult -Phase "Framework" -Check "System restore point exists" -Status "WARN" `
            -Detail "Could not query restore points: $($_.Exception.Message)"
    }

    # Check: modules.json is valid
    if ($repoRoot) {
        $modulesJson = Join-Path $repoRoot "config\modules.json"
        if (Test-Path $modulesJson) {
            try {
                $config = Get-Content -Path $modulesJson -Raw | ConvertFrom-Json
                if ($config.version -and $config.modules.Count -gt 0) {
                    Add-CheckResult -Phase "Framework" -Check "modules.json is valid" -Status "PASS" `
                        -Detail "v$($config.version), $($config.modules.Count) modules"
                }
                else {
                    Add-CheckResult -Phase "Framework" -Check "modules.json is valid" -Status "FAIL" `
                        -Detail "Missing version or empty modules array"
                }
            }
            catch {
                Add-CheckResult -Phase "Framework" -Check "modules.json is valid" -Status "FAIL" `
                    -Detail "JSON parse error: $($_.Exception.Message)"
            }
        }
        else {
            Add-CheckResult -Phase "Framework" -Check "modules.json is valid" -Status "SKIP" `
                -Detail "File not found (repo root: $repoRoot)"
        }
    }
    else {
        Add-CheckResult -Phase "Framework" -Check "modules.json is valid" -Status "SKIP" `
            -Detail "Could not determine repo root"
    }

    Write-Host ""
}

# ============================================================================
# Phase 2: Debloat
# ============================================================================

if ($Phase -in @("All", "Debloat")) {
    Write-Host "--- Phase 2: Debloat ---" -ForegroundColor Cyan
    Write-Host ""

    # --- AppX removal (dynamic from config) ---

    if ($repoRoot) {
        $debloatJsonPath = Join-Path $repoRoot "config\debloat.json"
        if (Test-Path $debloatJsonPath) {
            $debloatConfig = Get-Content -Path $debloatJsonPath -Raw | ConvertFrom-Json

            # Check removed apps
            foreach ($app in $debloatConfig.remove) {
                Test-AppxRemoved -AppName $app
            }

            # Check keep-list apps are still present
            foreach ($app in $debloatConfig.keep) {
                Test-AppxPresent -AppName $app
            }
        }
        else {
            Add-CheckResult -Phase "Debloat" -Check "Load debloat.json" -Status "SKIP" `
                -Detail "config/debloat.json not found at $debloatJsonPath"
        }
    }
    else {
        Add-CheckResult -Phase "Debloat" -Check "Load debloat.json" -Status "SKIP" `
            -Detail "Could not determine repo root for config"
    }

    # --- OneDrive removed ---

    $oneDriveExe = "$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe"
    if (-not (Test-Path $oneDriveExe)) {
        Add-CheckResult -Phase "Debloat" -Check "OneDrive uninstalled" -Status "PASS" -Detail "OneDrive.exe not found"
    }
    else {
        Add-CheckResult -Phase "Debloat" -Check "OneDrive uninstalled" -Status "FAIL" -Detail "OneDrive.exe still present"
    }

    # OneDrive nav pane entry
    Test-RegistryCheck -Phase "Debloat" `
        -Path "HKCU:\Software\Classes\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}" `
        -Name "System.IsPinnedToNameSpaceTree" -Expected 0 `
        -Description "OneDrive removed from Explorer nav pane"

    # --- Copilot policies ---

    Test-RegistryCheck -Phase "Debloat" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot" `
        -Name "TurnOffWindowsCopilot" -Expected 1 `
        -Description "Copilot disabled (HKLM policy)"

    Test-RegistryCheck -Phase "Debloat" `
        -Path "HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot" `
        -Name "TurnOffWindowsCopilot" -Expected 1 `
        -Description "Copilot disabled (HKCU policy)"

    # --- Widgets policies ---

    Test-RegistryCheck -Phase "Debloat" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\Dsh" `
        -Name "AllowNewsAndInterests" -Expected 0 `
        -Description "Widgets disabled via policy"

    # TaskbarDa may not exist on 24H2 when Widgets app is uninstalled -- Explorer
    # doesn't create/retain the value without the component. Check value OR app removal.
    $taskbarDaVal = (Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" -ErrorAction SilentlyContinue).TaskbarDa
    $widgetsGone = $null -eq (Get-AppxPackage -Name "MicrosoftWindows.Client.WebExperience" -AllUsers -ErrorAction SilentlyContinue)
    if ($taskbarDaVal -eq 0) {
        Add-CheckResult -Phase "Debloat" -Check "Widgets taskbar icon hidden" -Status "PASS" -Detail "TaskbarDa = 0"
    } elseif ($widgetsGone) {
        Add-CheckResult -Phase "Debloat" -Check "Widgets taskbar icon hidden" -Status "PASS" -Detail "Widgets app uninstalled (TaskbarDa unnecessary on 24H2)"
    } else {
        Add-CheckResult -Phase "Debloat" -Check "Widgets taskbar icon hidden" -Status "FAIL" -Detail "TaskbarDa not set and Widgets app still installed"
    }

    # --- Cortana ---

    Test-RegistryCheck -Phase "Debloat" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" `
        -Name "AllowCortana" -Expected 0 `
        -Description "Cortana disabled via policy"

    # --- Bing search ---

    Test-RegistryCheck -Phase "Debloat" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer" `
        -Name "DisableSearchBoxSuggestions" -Expected 1 `
        -Description "Search box web suggestions disabled (HKLM)"

    Test-RegistryCheck -Phase "Debloat" `
        -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search" `
        -Name "BingSearchEnabled" -Expected 0 `
        -Description "Bing search disabled (HKCU)"

    Test-RegistryCheck -Phase "Debloat" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" `
        -Name "EnableDynamicContentInWSB" -Expected 0 `
        -Description "Dynamic content in search disabled"

    # --- Store auto-updates ---

    Test-RegistryCheck -Phase "Debloat" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore" `
        -Name "AutoDownload" -Expected 2 `
        -Description "Store auto-updates disabled"

    # --- Content Delivery Manager (CDM) ---

    $cdmPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"
    $cdmChecks = @(
        @{ Name = "ContentDeliveryAllowed";            Expected = 0; Desc = "Content delivery disabled" }
        @{ Name = "OemPreInstalledAppsEnabled";        Expected = 0; Desc = "OEM pre-installed apps disabled" }
        @{ Name = "PreInstalledAppsEnabled";           Expected = 0; Desc = "Pre-installed apps disabled" }
        @{ Name = "PreInstalledAppsEverEnabled";       Expected = 0; Desc = "Pre-installed apps ever enabled disabled" }
        @{ Name = "SilentInstalledAppsEnabled";        Expected = 0; Desc = "Silent app installs disabled" }
        @{ Name = "SoftLandingEnabled";                Expected = 0; Desc = "Soft landing tips disabled" }
        @{ Name = "SystemPaneSuggestionsEnabled";      Expected = 0; Desc = "System pane suggestions disabled" }
        @{ Name = "FeatureManagementEnabled";          Expected = 0; Desc = "Feature management disabled (24H2)" }
        @{ Name = "SubscribedContent-310093Enabled";   Expected = 0; Desc = "Welcome Experience disabled" }
        @{ Name = "SubscribedContent-314563Enabled";   Expected = 0; Desc = "My People suggestions disabled" }
        @{ Name = "SubscribedContent-338388Enabled";   Expected = 0; Desc = "Tips and tricks disabled (338388)" }
        @{ Name = "SubscribedContent-338389Enabled";   Expected = 0; Desc = "Tips and tricks disabled (338389)" }
        @{ Name = "SubscribedContent-338393Enabled";   Expected = 0; Desc = "Suggested content in Settings (338393)" }
        @{ Name = "SubscribedContent-353694Enabled";   Expected = 0; Desc = "Suggested content in Settings (353694)" }
        @{ Name = "SubscribedContent-353696Enabled";   Expected = 0; Desc = "Suggested content in Settings (353696)" }
        @{ Name = "SubscribedContent-353698Enabled";   Expected = 0; Desc = "Timeline suggestions disabled" }
        @{ Name = "SubscribedContent-310094Enabled";   Expected = 0; Desc = "Tips/suggestions notifications disabled" }
        @{ Name = "SubscribedContent-338387Enabled";   Expected = 0; Desc = "Lock screen fun facts disabled" }
        @{ Name = "SubscribedContent-346480Enabled";   Expected = 0; Desc = "Suggested in Settings (346480)" }
        @{ Name = "SubscribedContent-346481Enabled";   Expected = 0; Desc = "Account-related notifications disabled" }
    )

    foreach ($check in $cdmChecks) {
        Test-RegistryCheck -Phase "Debloat" -Path $cdmPath `
            -Name $check.Name -Expected $check.Expected -Description "CDM: $($check.Desc)"
    }

    # --- Start menu recommendations (set by debloat Suppress-Notifications) ---

    $explorerAdvanced = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"

    Test-RegistryCheck -Phase "Debloat" -Path $explorerAdvanced `
        -Name "Start_IrisRecommendations" -Expected 0 `
        -Description "Start menu Iris recommendations disabled"

    Test-RegistryCheck -Phase "Debloat" -Path $explorerAdvanced `
        -Name "Start_TrackDocs" -Expected 0 `
        -Description "Recent items in Start menu disabled"

    # --- Setup suggestions ---

    Test-RegistryCheck -Phase "Debloat" `
        -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement" `
        -Name "ScoobeSystemSettingEnabled" -Expected 0 `
        -Description "Finish setup suggestions disabled"

    Test-RegistryCheck -Phase "Debloat" `
        -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested" `
        -Name "Enabled" -Expected 0 `
        -Description "Suggested notifications toast disabled"

    Write-Host ""
}

# ============================================================================
# Phase 3: Privacy
# ============================================================================

if ($Phase -in @("All", "Privacy")) {
    Write-Host "--- Phase 3: Privacy ---" -ForegroundColor Cyan
    Write-Host ""

    # --- Telemetry settings ---

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" `
        -Name "AllowTelemetry" -Expected 1 `
        -Description "Telemetry set to Required (minimum)"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" `
        -Name "MaxTelemetryAllowed" -Expected 1 `
        -Description "Max telemetry capped to Required"

    # --- Services ---

    Test-ServiceDisabled -Phase "Privacy" -ServiceName "DiagTrack" `
        -Description "DiagTrack service disabled"

    Test-ServiceDisabled -Phase "Privacy" -ServiceName "dmwappushservice" `
        -Description "dmwappushservice disabled"

    Test-ServiceDisabled -Phase "Privacy" -ServiceName "WerSvc" `
        -Description "Windows Error Reporting service disabled"

    # --- Privacy toggles ---

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\AdvertisingInfo" `
        -Name "DisabledByGroupPolicy" -Expected 1 `
        -Description "Advertising ID disabled"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" `
        -Name "EnableActivityFeed" -Expected 0 `
        -Description "Activity feed disabled"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" `
        -Name "PublishUserActivities" -Expected 0 `
        -Description "Publish user activities disabled"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\System" `
        -Name "UploadUserActivities" -Expected 0 `
        -Description "Upload user activities disabled"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy" `
        -Name "TailoredExperiencesWithDiagnosticDataEnabled" -Expected 0 `
        -Description "Tailored experiences disabled (direct)"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKCU:\Software\Policies\Microsoft\Windows\CloudContent" `
        -Name "DisableTailoredExperiencesWithDiagnosticData" -Expected 1 `
        -Description "Tailored experiences disabled (policy)"

    # Location default deny (string value)
    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location" `
        -Name "Value" -Expected "Deny" `
        -Description "Location default deny"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy" `
        -Name "HasAccepted" -Expected 0 `
        -Description "Online speech recognition disabled"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\FindMyDevice" `
        -Name "AllowFindMyDevice" -Expected 0 `
        -Description "Find My Device disabled"

    # Inking & typing
    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKCU:\Software\Microsoft\InputPersonalization" `
        -Name "RestrictImplicitInkCollection" -Expected 1 `
        -Description "Implicit ink collection restricted"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKCU:\Software\Microsoft\InputPersonalization" `
        -Name "RestrictImplicitTextCollection" -Expected 1 `
        -Description "Implicit text collection restricted"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKCU:\Software\Microsoft\InputPersonalization\TrainedDataStore" `
        -Name "HarvestContacts" -Expected 0 `
        -Description "Contact harvesting disabled"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKCU:\Software\Microsoft\Personalization\Settings" `
        -Name "AcceptedPrivacyPolicy" -Expected 0 `
        -Description "Personalization privacy policy rejected"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKCU:\SOFTWARE\Microsoft\Siuf\Rules" `
        -Name "NumberOfSIUFInPeriod" -Expected 0 `
        -Description "Feedback prompts disabled"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" `
        -Name "Start_TrackProgs" -Expected 0 `
        -Description "App launch tracking disabled"

    # --- Spotlight ---

    $cdmPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"

    Test-RegistryCheck -Phase "Privacy" -Path $cdmPath `
        -Name "RotatingLockScreenEnabled" -Expected 0 `
        -Description "Windows Spotlight on lock screen disabled"

    Test-RegistryCheck -Phase "Privacy" -Path $cdmPath `
        -Name "RotatingLockScreenOverlayEnabled" -Expected 0 `
        -Description "Lock screen tips overlay disabled"

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKCU:\Software\Policies\Microsoft\Windows\CloudContent" `
        -Name "DisableSpotlightCollectionOnDesktop" -Expected 1 `
        -Description "Spotlight collection on desktop disabled"

    # --- Delivery Optimization ---

    Test-RegistryCheck -Phase "Privacy" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization" `
        -Name "DODownloadMode" -Expected 0 `
        -Description "Delivery Optimization set to HTTP only (no P2P)"

    # --- Scheduled tasks ---

    $telemetryTasks = @(
        @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "Consolidator";     Desc = "CEIP Consolidator task disabled" }
        @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "UsbCeip";          Desc = "CEIP UsbCeip task disabled" }
        @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "KernelCeipTask";   Desc = "CEIP KernelCeipTask disabled" }
        @{ Path = "\Microsoft\Windows\Feedback\Siuf\";                           Name = "DmClient";         Desc = "Feedback DmClient task disabled" }
        @{ Path = "\Microsoft\Windows\Feedback\Siuf\";                           Name = "DmClientOnScenarioDownload"; Desc = "Feedback DmClientOnScenarioDownload disabled" }
        @{ Path = "\Microsoft\XblGameSave\";                                     Name = "XblGameSaveTask";  Desc = "Xbox XblGameSaveTask disabled" }
        @{ Path = "\Microsoft\Windows\DiskDiagnostic\";                          Name = "Microsoft-Windows-DiskDiagnosticDataCollector"; Desc = "Disk diagnostic data collector disabled" }
        @{ Path = "\Microsoft\Windows\Windows Error Reporting\";                 Name = "QueueReporting";   Desc = "WER QueueReporting task disabled" }
        @{ Path = "\Microsoft\Windows\Maps\";                                    Name = "MapsToastTask";    Desc = "Maps toast task disabled" }
        @{ Path = "\Microsoft\Windows\Maps\";                                    Name = "MapsUpdateTask";   Desc = "Maps update task disabled" }
    )

    foreach ($taskDef in $telemetryTasks) {
        Test-ScheduledTaskDisabled -Phase "Privacy" `
            -TaskPath $taskDef.Path -TaskName $taskDef.Name -Description $taskDef.Desc
    }

    Write-Host ""
}

# ============================================================================
# Phase 4: UI Tweaks
# ============================================================================

if ($Phase -in @("All", "UITweaks")) {
    Write-Host "--- Phase 4: UI Tweaks ---" -ForegroundColor Cyan
    Write-Host ""

    $explorerAdvanced = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"

    # --- Explorer defaults ---

    Test-RegistryCheck -Phase "UITweaks" -Path $explorerAdvanced `
        -Name "HideFileExt" -Expected 0 -Description "File extensions visible"

    Test-RegistryCheck -Phase "UITweaks" -Path $explorerAdvanced `
        -Name "Hidden" -Expected 1 -Description "Hidden files visible"

    Test-RegistryCheck -Phase "UITweaks" -Path $explorerAdvanced `
        -Name "NavPaneExpandToCurrentFolder" -Expected 1 -Description "Nav pane expands to current folder"

    Test-RegistryCheck -Phase "UITweaks" `
        -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\CabinetState" `
        -Name "FullPath" -Expected 1 -Description "Full path in title bar"

    Test-RegistryCheck -Phase "UITweaks" -Path $explorerAdvanced `
        -Name "LaunchTo" -Expected 1 -Description "Explorer opens to This PC"

    Test-RegistryCheck -Phase "UITweaks" -Path $explorerAdvanced `
        -Name "UseCompactMode" -Expected 1 -Description "Compact view enabled"

    Test-RegistryCheck -Phase "UITweaks" `
        -Path "HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell" `
        -Name "FolderType" -Expected "NotSpecified" `
        -Description "Folder type auto-detection disabled"

    # Classic context menu
    $contextMenuPath = "HKCU:\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32"
    if (Test-Path $contextMenuPath) {
        $defaultVal = (Get-ItemProperty -Path $contextMenuPath -Name "(Default)" -ErrorAction SilentlyContinue)."(Default)"
        if ($defaultVal -eq "") {
            Add-CheckResult -Phase "UITweaks" -Check "Classic right-click context menu" -Status "PASS" -Detail "InprocServer32 default = empty string"
        }
        else {
            Add-CheckResult -Phase "UITweaks" -Check "Classic right-click context menu" -Status "FAIL" -Detail "Default value = '$defaultVal', expected empty string"
        }
    }
    else {
        Add-CheckResult -Phase "UITweaks" -Check "Classic right-click context menu" -Status "FAIL" -Detail "CLSID key not found"
    }

    # --- Nav pane clutter ---

    Test-RegistryCheck -Phase "UITweaks" `
        -Path "HKCU:\Software\Classes\CLSID\{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}" `
        -Name "System.IsPinnedToNameSpaceTree" -Expected 0 `
        -Description "Gallery removed from nav pane"

    Test-RegistryCheck -Phase "UITweaks" `
        -Path "HKCU:\Software\Classes\CLSID\{f874310e-b6b7-47dc-bc84-b9e6b38f5903}" `
        -Name "System.IsPinnedToNameSpaceTree" -Expected 0 `
        -Description "Home removed from nav pane"

    # --- Start menu ---

    Test-RegistryCheck -Phase "UITweaks" `
        -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer" `
        -Name "HideRecommendedSection" -Expected 1 `
        -Description "Start Recommended section hidden (policy)"

    Test-RegistryCheck -Phase "UITweaks" `
        -Path "HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Start" `
        -Name "HideRecommendedSection" -Expected 1 `
        -Description "Start Recommended section hidden (PolicyManager)"

    Test-RegistryCheck -Phase "UITweaks" `
        -Path "HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Education" `
        -Name "IsEducationEnvironment" -Expected 1 `
        -Description "Education environment flag set"

    Test-RegistryCheck -Phase "UITweaks" -Path $explorerAdvanced `
        -Name "Start_Layout" -Expected 1 -Description "Start menu: more pins layout"

    # ConfigureStartPins (string value)
    Test-RegistryCheck -Phase "UITweaks" `
        -Path "HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Start" `
        -Name "ConfigureStartPins" -Expected '{"pinnedList":[]}' `
        -Description "Default Start menu pins cleared"

    Test-RegistryCheck -Phase "UITweaks" -Path $explorerAdvanced `
        -Name "TaskbarAl" -Expected 0 -Description "Taskbar left-aligned"

    # --- Taskbar ---

    # TaskbarDa may not exist on 24H2 when Widgets app is uninstalled
    $taskbarDaVal = (Get-ItemProperty $explorerAdvanced -ErrorAction SilentlyContinue).TaskbarDa
    $widgetsGone = $null -eq (Get-AppxPackage -Name "MicrosoftWindows.Client.WebExperience" -AllUsers -ErrorAction SilentlyContinue)
    if ($taskbarDaVal -eq 0) {
        Add-CheckResult -Phase "UITweaks" -Check "Widgets button removed from taskbar" -Status "PASS" -Detail "TaskbarDa = 0"
    } elseif ($widgetsGone) {
        Add-CheckResult -Phase "UITweaks" -Check "Widgets button removed from taskbar" -Status "PASS" -Detail "Widgets app uninstalled (TaskbarDa unnecessary on 24H2)"
    } else {
        Add-CheckResult -Phase "UITweaks" -Check "Widgets button removed from taskbar" -Status "FAIL" -Detail "TaskbarDa not set and Widgets app still installed"
    }

    Test-RegistryCheck -Phase "UITweaks" -Path $explorerAdvanced `
        -Name "TaskbarMn" -Expected 0 -Description "Chat/Teams button removed"

    Test-RegistryCheck -Phase "UITweaks" -Path $explorerAdvanced `
        -Name "ShowTaskViewButton" -Expected 0 -Description "Task View button removed"

    Test-RegistryCheck -Phase "UITweaks" `
        -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" `
        -Name "SearchboxTaskbarMode" -Expected 1 `
        -Description "Search shown as icon only"

    Test-RegistryCheck -Phase "UITweaks" -Path $explorerAdvanced `
        -Name "TaskbarGlomLevel" -Expected 2 -Description "Taskbar buttons never combined"

    # ShellFeedsTaskbarViewMode / Feeds key doesn't exist on 24H2 -- News and Interests
    # was removed from the OS. The feature can't appear without the Feeds component.
    $feedsKey = Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Feeds" -ErrorAction SilentlyContinue
    if ($feedsKey -and $feedsKey.ShellFeedsTaskbarViewMode -eq 2) {
        Add-CheckResult -Phase "UITweaks" -Check "News and Interests disabled on taskbar" -Status "PASS" -Detail "ShellFeedsTaskbarViewMode = 2"
    } elseif ($null -eq $feedsKey) {
        Add-CheckResult -Phase "UITweaks" -Check "News and Interests disabled on taskbar" -Status "PASS" -Detail "Feeds key absent (feature not present on 24H2)"
    } else {
        Add-CheckResult -Phase "UITweaks" -Check "News and Interests disabled on taskbar" -Status "FAIL" -Detail "Feeds key exists but ShellFeedsTaskbarViewMode != 2"
    }

    # --- Taskbar app pins (Edge, Store) ---
    # COM Shell.Application taskbar namespace requires a non-elevated Explorer session.
    # Validation script may run elevated, so handle gracefully.

    try {
        $shell = New-Object -ComObject Shell.Application
        $taskbar = $shell.NameSpace('shell:::{4234d49b-0245-4df3-b780-3893943456e1}')
        if ($null -eq $taskbar) {
            foreach ($appName in @("Microsoft Edge", "Microsoft Store")) {
                Add-CheckResult -Phase "UITweaks" -Check "$appName unpinned from taskbar" -Status "SKIP" -Detail "Taskbar namespace unavailable (elevated session?)"
            }
        }
        else {
            foreach ($appName in @("Microsoft Edge", "Microsoft Store")) {
                $app = $taskbar.Items() | Where-Object { $_.Name -eq $appName }
                if ($null -eq $app) {
                    Add-CheckResult -Phase "UITweaks" -Check "$appName unpinned from taskbar" -Status "PASS" -Detail "Not found in taskbar namespace"
                }
                else {
                    Add-CheckResult -Phase "UITweaks" -Check "$appName unpinned from taskbar" -Status "FAIL" -Detail "Still pinned to taskbar"
                }
            }
        }
    }
    catch {
        foreach ($appName in @("Microsoft Edge", "Microsoft Store")) {
            Add-CheckResult -Phase "UITweaks" -Check "$appName unpinned from taskbar" -Status "SKIP" -Detail "COM taskbar check failed: $($_.Exception.Message)"
        }
    }

    # --- Edge policies ---

    $edgePath = "HKLM:\SOFTWARE\Policies\Microsoft\Edge"
    $edgeChecks = @(
        @{ Name = "HideFirstRunExperience";                              Expected = 1; Desc = "Edge first run hidden" }
        @{ Name = "DefaultBrowserSettingsCampaignEnabled";               Expected = 0; Desc = "Edge default browser campaign disabled" }
        @{ Name = "StandaloneHubsSidebarEnabled";                        Expected = 0; Desc = "Edge sidebar disabled" }
        @{ Name = "StartupBoostEnabled";                                 Expected = 0; Desc = "Edge startup boost disabled" }
        @{ Name = "BrowserSignin";                                       Expected = 0; Desc = "Edge sign-in prompts disabled" }
        @{ Name = "CopilotPageContext";                                  Expected = 0; Desc = "Edge Copilot page context disabled" }
        @{ Name = "NewTabPageBingChatEnabled";                           Expected = 0; Desc = "Bing Chat on new tab disabled" }
        @{ Name = "Microsoft365CopilotChatIconEnabled";                  Expected = 0; Desc = "M365 Copilot icon disabled" }
        @{ Name = "EdgeCollectionsEnabled";                              Expected = 0; Desc = "Edge Collections disabled" }
        @{ Name = "NewTabPageContentEnabled";                            Expected = 0; Desc = "Edge new tab content disabled" }
        @{ Name = "NewTabPageHideDefaultTopSites";                       Expected = 1; Desc = "Edge default top sites hidden" }
        @{ Name = "ShowRecommendationsEnabled";                          Expected = 0; Desc = "Edge recommendations disabled" }
        @{ Name = "ShowAcrobatSubscriptionButton";                       Expected = 0; Desc = "Acrobat subscription button disabled" }
        @{ Name = "NewTabPageAppLauncherEnabled";                        Expected = 0; Desc = "Edge app launcher on new tab disabled" }
        @{ Name = "GuidedSwitchEnabled";                                 Expected = 0; Desc = "Edge browser switch prompts disabled" }
        @{ Name = "UserFeedbackAllowed";                                 Expected = 0; Desc = "Edge feedback disabled" }
        @{ Name = "PersonalizationReportingEnabled";                     Expected = 0; Desc = "Edge personalization reporting disabled" }
        @{ Name = "ForceSync";                                           Expected = 0; Desc = "Edge forced sync disabled" }
        @{ Name = "WebToBrowserSignInEnabled";                           Expected = 0; Desc = "Edge web-to-browser sign-in disabled" }
        @{ Name = "ImplicitSignInEnabled";                               Expected = 0; Desc = "Edge implicit sign-in disabled" }
        @{ Name = "NonRemovableProfileEnabled";                          Expected = 0; Desc = "Edge non-removable profiles prevented" }
        @{ Name = "HideInternetExplorerRedirectUXForIncompatibleSitesEnabled"; Expected = 1; Desc = "IE redirect prompts hidden" }
        @{ Name = "GenAILocalFoundationalModelSettings";                 Expected = 0; Desc = "Edge local AI models disabled" }
    )

    foreach ($check in $edgeChecks) {
        Test-RegistryCheck -Phase "UITweaks" -Path $edgePath `
            -Name $check.Name -Expected $check.Expected -Description "Edge: $($check.Desc)"
    }

    # Edge Recommended policies
    $edgeRecommended = "$edgePath\Recommended"
    $edgeRecommendedChecks = @(
        @{ Name = "EdgeShoppingAssistantEnabled";      Expected = 0; Desc = "Shopping assistant disabled" }
        @{ Name = "ShowMicrosoftRewards";              Expected = 0; Desc = "Microsoft Rewards disabled" }
        @{ Name = "HubsSidebarEnabled";                Expected = 0; Desc = "Hubs sidebar disabled" }
        @{ Name = "EdgeWalletCheckoutEnabled";         Expected = 0; Desc = "Wallet checkout disabled" }
        @{ Name = "QuickSearchShowMiniMenu";           Expected = 0; Desc = "Quick search mini menu disabled" }
        @{ Name = "PinBrowserEssentialsToolbarButton"; Expected = 0; Desc = "Browser Essentials pin disabled" }
        @{ Name = "VisualSearchEnabled";               Expected = 0; Desc = "Visual search disabled" }
    )

    foreach ($check in $edgeRecommendedChecks) {
        Test-RegistryCheck -Phase "UITweaks" -Path $edgeRecommended `
            -Name $check.Name -Expected $check.Expected -Description "Edge Recommended: $($check.Desc)"
    }

    # --- Dark mode ---

    $themePath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"

    Test-RegistryCheck -Phase "UITweaks" -Path $themePath `
        -Name "SystemUsesLightTheme" -Expected 0 -Description "Dark mode for system UI"

    Test-RegistryCheck -Phase "UITweaks" -Path $themePath `
        -Name "AppsUseLightTheme" -Expected 0 -Description "Dark mode for apps"

    Write-Host ""
}

# ============================================================================
# Summary
# ============================================================================

$total = $script:PassCount + $script:FailCount + $script:WarnCount + $script:SkipCount

Write-Host "================================================================" -ForegroundColor White
Write-Host "  Summary" -ForegroundColor White
Write-Host "================================================================" -ForegroundColor White
Write-Host ""
Write-Host "  Total checks: $total" -ForegroundColor White
Write-Host "  PASS:  $($script:PassCount)" -ForegroundColor Green
Write-Host "  FAIL:  $($script:FailCount)" -ForegroundColor $(if ($script:FailCount -gt 0) { "Red" } else { "Green" })
Write-Host "  WARN:  $($script:WarnCount)" -ForegroundColor $(if ($script:WarnCount -gt 0) { "Yellow" } else { "Green" })
Write-Host "  SKIP:  $($script:SkipCount)" -ForegroundColor DarkGray
Write-Host ""

if ($script:FailCount -eq 0) {
    Write-Host "  Result: ALL CHECKS PASSED" -ForegroundColor Green
}
else {
    Write-Host "  Result: $($script:FailCount) FAILURE(S) DETECTED" -ForegroundColor Red
    Write-Host ""
    Write-Host "  Failed checks:" -ForegroundColor Red
    $script:Results | Where-Object { $_.Status -eq "FAIL" } | ForEach-Object {
        Write-Host "    - [$($_.Phase)] $($_.Check)" -ForegroundColor Red
        if ($_.Detail) {
            Write-Host "      $($_.Detail)" -ForegroundColor DarkGray
        }
    }
}

Write-Host ""
Write-Host "================================================================" -ForegroundColor White

# Return results object for programmatic use
[PSCustomObject]@{
    TotalChecks = $total
    Pass        = $script:PassCount
    Fail        = $script:FailCount
    Warn        = $script:WarnCount
    Skip        = $script:SkipCount
    Results     = $script:Results
}
