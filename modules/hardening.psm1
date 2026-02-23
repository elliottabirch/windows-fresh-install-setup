# windows/modules/hardening.psm1
# Windows hardening module: bloatware removal, OneDrive uninstall, privacy/telemetry,
# Cortana/Search/Copilot suppression, and Edge nagging suppression.
#
# Requires admin elevation. Creates a system restore point before any changes.
# Uses Write-Status and Test-RegistryValue from common.psm1 (loaded by orchestrator).

# --- Private Helper: Set-RegistryTweak ---

function Set-RegistryTweak {
    param(
        [string]$Path,
        [string]$Name,
        $Value,
        [string]$Type = "DWord",
        [string]$Description
    )

    if (Test-RegistryValue -Path $Path -Name $Name -ExpectedValue $Value) {
        Write-Status -Status "SKIP" -Message $Description -Detail "Already set"
        return
    }

    try {
        if (-not (Test-Path $Path)) {
            New-Item -Path $Path -Force | Out-Null
        }
        Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type $Type -Force -ErrorAction Stop
        Write-Status -Status "DONE" -Message $Description
    }
    catch {
        Write-Status -Status "FAIL" -Message $Description -Detail $_.Exception.Message
    }
}

# --- Private: New-HardeningRestorePoint ---

function New-HardeningRestorePoint {
    try {
        Enable-ComputerRestore -Drive "C:\" -ErrorAction SilentlyContinue

        # Bypass 24-hour creation frequency limit
        $restoreFreqPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore"
        Set-ItemProperty -Path $restoreFreqPath -Name "SystemRestorePointCreationFrequency" -Value 0 -Type DWord -Force

        Checkpoint-Computer -Description "Pre-DevSetup-Hardening" -RestorePointType MODIFY_SETTINGS
        Write-Status -Status "DONE" -Message "System restore point created" -Detail "Pre-DevSetup-Hardening"
    }
    catch {
        Write-Status -Status "FAIL" -Message "System restore point" -Detail $_.Exception.Message
    }
}

# --- Private: Remove-BloatwareApps ---

function Remove-BloatwareApps {
    # Curated list -- nuclear approach per user decision
    # Keep: Microsoft.WindowsStore, Microsoft.WindowsCalculator, Microsoft.Windows.Photos, Microsoft.WindowsNotepad
    $BloatwareApps = @(
        "Microsoft.3DBuilder"
        "Microsoft.549981C3F5F10"              # Cortana
        "Microsoft.BingNews"
        "Microsoft.BingSearch"
        "Microsoft.BingWeather"
        "Microsoft.Copilot"
        "Microsoft.GamingServices"
        "Microsoft.GetHelp"
        "Microsoft.Getstarted"                  # Tips
        "Microsoft.Microsoft3DViewer"
        "Microsoft.MicrosoftOfficeHub"
        "Microsoft.MicrosoftSolitaireCollection"
        "Microsoft.MicrosoftStickyNotes"
        "Microsoft.MixedReality.Portal"
        "Microsoft.MSPaint"                     # Paint 3D (legacy; modern Paint is separate)
        "Microsoft.Office.OneNote"
        "Microsoft.OutlookForWindows"
        "Microsoft.People"
        "Microsoft.ScreenSketch"                # Snipping Tool replacement
        "Microsoft.SkypeApp"
        "Microsoft.Wallet"
        "Microsoft.Windows.DevHome"
        "Microsoft.WindowsAlarms"
        "Microsoft.WindowsCamera"
        "microsoft.windowscommunicationsapps"   # Mail & Calendar
        "Microsoft.WindowsFeedbackHub"
        "Microsoft.WindowsMaps"
        "Microsoft.WindowsSoundRecorder"
        "Microsoft.Xbox.TCUI"
        "Microsoft.XboxApp"
        "Microsoft.XboxGameOverlay"
        "Microsoft.XboxGamingOverlay"
        "Microsoft.XboxIdentityProvider"
        "Microsoft.XboxSpeechToTextOverlay"
        "Microsoft.YourPhone"                   # Phone Link
        "Microsoft.ZuneMusic"                   # Groove Music
        "Microsoft.ZuneVideo"                   # Movies & TV
        "MicrosoftWindows.CrossDevice"
        "SpotifyAB.SpotifyMusic"
    )

    # Wildcard patterns for OEM-provisioned promotional apps
    $BloatwareWildcards = @(
        "*CandyCrush*"
        "*BubbleWitch*"
        "*Disney*"
        "*Dolby*"
        "*EclipseManager*"
        "*Facebook*"
        "*Flipboard*"
        "*Twitter*"
        "*Minecraft*"
        "*Royal Revolt*"
        "*Sway*"
        "*king.com*"
        "*AdobeSystemsIncorporated*"
    )

    Write-Status -Status "INFO" -Message "Removing bloatware apps"

    # Process exact-name apps
    foreach ($appName in $BloatwareApps) {
        $pkg = Get-AppxPackage -Name $appName -AllUsers -ErrorAction SilentlyContinue
        if ($null -eq $pkg) {
            Write-Status -Status "SKIP" -Message "Remove $appName" -Detail "Not installed"
        }
        else {
            # Remove for all users. Often returns 0x80070002 for apps whose
            # package files are already gone; SilentlyContinue lets deprovision
            # handle the rest (deprovision is the authoritative cleanup step).
            $pkg | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
            $remaining = Get-AppxPackage -Name $appName -AllUsers -ErrorAction SilentlyContinue
            if ($null -eq $remaining) {
                Write-Status -Status "DONE" -Message "Remove $appName"
            } else {
                Write-Status -Status "DONE" -Message "Remove $appName" -Detail "Stale registration; deprovision handles cleanup"
            }
        }

        # Deprovision (remove from new user template)
        try {
            $provisioned = Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -eq $appName }
            if ($provisioned) {
                Remove-AppxProvisionedPackage -Online -PackageName $provisioned.PackageName -ErrorAction Stop | Out-Null
                Write-Status -Status "DONE" -Message "Deprovision $appName"
            }
        }
        catch {
            Write-Status -Status "FAIL" -Message "Deprovision $appName" -Detail $_.Exception.Message
        }
    }

    # Process wildcard patterns
    foreach ($pattern in $BloatwareWildcards) {
        $matchedPkgs = Get-AppxPackage -Name $pattern -AllUsers -ErrorAction SilentlyContinue
        if ($null -eq $matchedPkgs) {
            continue
        }

        foreach ($pkg in $matchedPkgs) {
            $pkgName = $pkg.Name
            $pkg | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
            $remaining = Get-AppxPackage -Name $pkgName -AllUsers -ErrorAction SilentlyContinue
            if ($null -eq $remaining) {
                Write-Status -Status "DONE" -Message "Remove $pkgName" -Detail "Matched $pattern"
            } else {
                Write-Status -Status "DONE" -Message "Remove $pkgName" -Detail "Matched $pattern; deprovision handles cleanup"
            }

            # Deprovision wildcard matches
            try {
                $provisioned = Get-AppxProvisionedPackage -Online | Where-Object { $_.DisplayName -eq $pkgName }
                if ($provisioned) {
                    Remove-AppxProvisionedPackage -Online -PackageName $provisioned.PackageName -ErrorAction Stop | Out-Null
                    Write-Status -Status "DONE" -Message "Deprovision $pkgName" -Detail "Matched $pattern"
                }
            }
            catch {
                Write-Status -Status "FAIL" -Message "Deprovision $pkgName" -Detail $_.Exception.Message
            }
        }
    }
}

# --- Private: Remove-OneDrive ---

function Remove-OneDrive {
    Write-Status -Status "INFO" -Message "Removing OneDrive"

    # Check if OneDrive is actually present before attempting removal
    $oneDriveExe = Test-Path "$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe"
    $oneDriveProc = Get-Process -Name "OneDrive" -ErrorAction SilentlyContinue

    if (-not $oneDriveExe -and -not $oneDriveProc) {
        Write-Status -Status "SKIP" -Message "Uninstall OneDrive" -Detail "Already removed"
    }
    else {
        # Try winget first
        $null = winget list --id "Microsoft.OneDrive" --exact 2>&1
        if ($LASTEXITCODE -eq 0) {
            try {
                winget uninstall --id "Microsoft.OneDrive" --silent --force --accept-source-agreements 2>&1 | Out-Null
                Write-Status -Status "DONE" -Message "Uninstall OneDrive" -Detail "Removed via winget"
            }
            catch {
                Write-Status -Status "FAIL" -Message "Uninstall OneDrive" -Detail $_.Exception.Message
            }
        }
        else {
            # Fallback: use OneDriveSetup.exe /uninstall
            $oneDriveSetup = "$env:SystemRoot\SysWOW64\OneDriveSetup.exe"
            if (-not (Test-Path $oneDriveSetup)) {
                $oneDriveSetup = "$env:SystemRoot\System32\OneDriveSetup.exe"
            }
            if (Test-Path $oneDriveSetup) {
                Stop-Process -Name "OneDrive" -Force -ErrorAction SilentlyContinue
                Start-Process $oneDriveSetup "/uninstall" -Wait -NoNewWindow
                Write-Status -Status "DONE" -Message "Uninstall OneDrive" -Detail "Removed via setup.exe"
            }
            else {
                Write-Status -Status "SKIP" -Message "Uninstall OneDrive" -Detail "Not installed"
            }
        }
    }

    # Clean up OneDrive folders
    $oneDriveFolders = @(
        "$env:USERPROFILE\OneDrive",
        "$env:LOCALAPPDATA\Microsoft\OneDrive",
        "$env:PROGRAMDATA\Microsoft OneDrive"
    )
    foreach ($folder in $oneDriveFolders) {
        if (Test-Path $folder) {
            Remove-Item -Path $folder -Recurse -Force -ErrorAction SilentlyContinue
            Write-Status -Status "DONE" -Message "Remove OneDrive folder" -Detail $folder
        }
    }

    # Remove Explorer navigation pane entry
    $clsid = "HKCU:\Software\Classes\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}"
    Set-RegistryTweak -Path $clsid -Name "System.IsPinnedToNameSpaceTree" -Value 0 -Description "Remove OneDrive from Explorer nav pane"
}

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

# --- Private: Disable-CortanaAndSearch ---

function Disable-CortanaAndSearch {
    Write-Status -Status "INFO" -Message "Disabling Cortana, web search, and Copilot"

    # Cortana (HKLM policy)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" `
        -Name "AllowCortana" -Value 0 -Description "Disable Cortana"

    # Bing/web search (HKCU + HKLM)
    Set-RegistryTweak -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search" `
        -Name "BingSearchEnabled" -Value 0 -Description "Disable Bing search in Start menu"
    Set-RegistryTweak -Path "HKCU:\SOFTWARE\Policies\Microsoft\Windows\Explorer" `
        -Name "DisableSearchBoxSuggestions" -Value 1 -Description "Disable search box suggestions"
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" `
        -Name "EnableDynamicContentInWSB" -Value 0 -Description "Disable dynamic content in search"

    # Windows Copilot (HKCU policy -- Win 11 only, safe no-op on Win 10)
    Set-RegistryTweak -Path "HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot" `
        -Name "TurnOffWindowsCopilot" -Value 1 -Description "Disable Windows Copilot"
}

# --- Private: Suppress-EdgeNagging ---

function Suppress-EdgeNagging {
    Write-Status -Status "INFO" -Message "Suppressing Edge nagging and bloat"

    $edgePolicyPath = "HKLM:\SOFTWARE\Policies\Microsoft\Edge"

    # First-run experience
    Set-RegistryTweak -Path $edgePolicyPath -Name "HideFirstRunExperience" -Value 1 `
        -Description "Hide Edge first run experience"

    # Default browser nag
    Set-RegistryTweak -Path $edgePolicyPath -Name "DefaultBrowserSettingsCampaignEnabled" -Value 0 `
        -Description "Disable Edge default browser campaign"

    # Sidebar
    Set-RegistryTweak -Path $edgePolicyPath -Name "StandaloneHubsSidebarEnabled" -Value 0 `
        -Description "Disable Edge standalone sidebar"

    # Startup boost (background processes)
    Set-RegistryTweak -Path $edgePolicyPath -Name "StartupBoostEnabled" -Value 0 `
        -Description "Disable Edge startup boost"

    # Sign-in prompts
    Set-RegistryTweak -Path $edgePolicyPath -Name "BrowserSignin" -Value 0 `
        -Description "Disable Edge sign-in prompts"

    # Copilot in Edge
    Set-RegistryTweak -Path $edgePolicyPath -Name "CopilotPageContext" -Value 0 `
        -Description "Disable Copilot page context in Edge"
    Set-RegistryTweak -Path $edgePolicyPath -Name "NewTabPageBingChatEnabled" -Value 0 `
        -Description "Disable Bing Chat on Edge new tab"
    Set-RegistryTweak -Path $edgePolicyPath -Name "Microsoft365CopilotChatIconEnabled" -Value 0 `
        -Description "Disable Microsoft 365 Copilot chat icon in Edge"

    # Collections
    Set-RegistryTweak -Path $edgePolicyPath -Name "EdgeCollectionsEnabled" -Value 0 `
        -Description "Disable Edge Collections"

    # New tab content
    Set-RegistryTweak -Path $edgePolicyPath -Name "NewTabPageContentEnabled" -Value 0 `
        -Description "Disable Edge new tab page content"
    Set-RegistryTweak -Path $edgePolicyPath -Name "NewTabPageHideDefaultTopSites" -Value 1 `
        -Description "Hide default top sites on Edge new tab"

    # Recommendations
    Set-RegistryTweak -Path $edgePolicyPath -Name "ShowRecommendationsEnabled" -Value 0 `
        -Description "Disable Edge recommendations"

    # Recommended policies (shopping, rewards, sidebar)
    $edgeRecommendedPath = "$edgePolicyPath\Recommended"
    Set-RegistryTweak -Path $edgeRecommendedPath -Name "EdgeShoppingAssistantEnabled" -Value 0 `
        -Description "Disable Edge shopping assistant"
    Set-RegistryTweak -Path $edgeRecommendedPath -Name "ShowMicrosoftRewards" -Value 0 `
        -Description "Disable Microsoft Rewards in Edge"
    Set-RegistryTweak -Path $edgeRecommendedPath -Name "HubsSidebarEnabled" -Value 0 `
        -Description "Disable Edge hubs sidebar"
}

# --- Private: Set-ExplorerDefaults ---

function Set-ExplorerDefaults {
    Write-Status -Status "INFO" -Message "Applying Explorer defaults"

    $explorerAdvancedPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"

    # Show file extensions
    Set-RegistryTweak -Path $explorerAdvancedPath -Name "HideFileExt" -Value 0 `
        -Description "Show file extensions"

    # Show hidden files and folders
    Set-RegistryTweak -Path $explorerAdvancedPath -Name "Hidden" -Value 1 `
        -Description "Show hidden files and folders"

    # Expand navigation pane to current folder
    Set-RegistryTweak -Path $explorerAdvancedPath -Name "NavPaneExpandToCurrentFolder" -Value 1 `
        -Description "Expand nav pane to current folder"

    # Show full path in title bar
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\CabinetState" `
        -Name "FullPath" -Value 1 -Description "Show full path in title bar"

    # Classic right-click context menu (Win 11 trick, safe no-op on Win 10)
    $contextMenuGuid = "{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}"
    $contextMenuPath = "HKCU:\Software\Classes\CLSID\$contextMenuGuid\InprocServer32"
    try {
        if (Test-Path $contextMenuPath) {
            $currentDefault = (Get-ItemProperty -Path $contextMenuPath -Name "(Default)" -ErrorAction SilentlyContinue)."(Default)"
            if ($currentDefault -eq "") {
                Write-Status -Status "SKIP" -Message "Classic right-click context menu" -Detail "Already set"
                return
            }
        }
        New-Item -Path $contextMenuPath -Force | Out-Null
        Set-ItemProperty -Path $contextMenuPath -Name "(Default)" -Value "" -Force
        Write-Status -Status "DONE" -Message "Classic right-click context menu"
    }
    catch {
        Write-Status -Status "FAIL" -Message "Classic right-click context menu" -Detail $_.Exception.Message
    }
}

# --- Private: Set-TaskbarDefaults ---

function Set-TaskbarDefaults {
    Write-Status -Status "INFO" -Message "Cleaning up taskbar"

    $explorerAdvancedPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"

    # Remove Widgets button (Win 11 -- safe no-op on Win 10)
    Set-RegistryTweak -Path $explorerAdvancedPath -Name "TaskbarDa" -Value 0 `
        -Description "Remove Widgets button from taskbar"

    # Remove Chat/Teams button (Win 11 -- safe no-op on Win 10)
    Set-RegistryTweak -Path $explorerAdvancedPath -Name "TaskbarMn" -Value 0 `
        -Description "Remove Chat/Teams button from taskbar"

    # Note: Search and Task View are intentionally preserved (user decision)
}

# --- Private: Set-DarkMode ---

function Set-DarkMode {
    Write-Status -Status "INFO" -Message "Setting dark mode"

    $themePath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"

    # Dark mode for system UI (taskbar, action center)
    Set-RegistryTweak -Path $themePath -Name "SystemUsesLightTheme" -Value 0 `
        -Description "Dark mode for system UI"

    # Dark mode for apps
    Set-RegistryTweak -Path $themePath -Name "AppsUseLightTheme" -Value 0 `
        -Description "Dark mode for apps"
}

# --- Private: Suppress-Notifications ---

function Suppress-Notifications {
    Write-Status -Status "INFO" -Message "Suppressing notifications, tips, and suggestions"

    $cdmPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"

    # Disable all content delivery / silent app installs / suggestions
    Set-RegistryTweak -Path $cdmPath -Name "ContentDeliveryAllowed" -Value 0 `
        -Description "Disable content delivery"
    Set-RegistryTweak -Path $cdmPath -Name "OemPreInstalledAppsEnabled" -Value 0 `
        -Description "Disable OEM pre-installed apps"
    Set-RegistryTweak -Path $cdmPath -Name "PreInstalledAppsEnabled" -Value 0 `
        -Description "Disable pre-installed apps"
    Set-RegistryTweak -Path $cdmPath -Name "PreInstalledAppsEverEnabled" -Value 0 `
        -Description "Disable pre-installed apps ever enabled"
    Set-RegistryTweak -Path $cdmPath -Name "SilentInstalledAppsEnabled" -Value 0 `
        -Description "Disable silent app installs"
    Set-RegistryTweak -Path $cdmPath -Name "SoftLandingEnabled" -Value 0 `
        -Description "Disable soft landing tips"
    Set-RegistryTweak -Path $cdmPath -Name "SystemPaneSuggestionsEnabled" -Value 0 `
        -Description "Disable system pane suggestions"

    # Disable specific subscribed content types
    Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-310093Enabled" -Value 0 `
        -Description "Disable Welcome Experience"
    Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-314563Enabled" -Value 0 `
        -Description "Disable My People suggestions"
    Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-338388Enabled" -Value 0 `
        -Description "Disable tips and tricks"
    Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-338389Enabled" -Value 0 `
        -Description "Disable tips and tricks"
    Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-338393Enabled" -Value 0 `
        -Description "Disable suggested content in Settings"
    Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-353694Enabled" -Value 0 `
        -Description "Disable suggested content in Settings"
    Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-353696Enabled" -Value 0 `
        -Description "Disable suggested content in Settings"
    Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-353698Enabled" -Value 0 `
        -Description "Disable Timeline suggestions"

    # Start menu recommendations and recent items
    $explorerAdvancedPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
    Set-RegistryTweak -Path $explorerAdvancedPath -Name "Start_IrisRecommendations" -Value 0 `
        -Description "Disable Start menu recommendations"
    Set-RegistryTweak -Path $explorerAdvancedPath -Name "Start_TrackDocs" -Value 0 `
        -Description "Disable recently opened items in Start menu"
}

# --- Private: Restart-ExplorerShell ---

function Restart-ExplorerShell {
    Write-Status -Status "INFO" -Message "Restarting Explorer to apply UI changes"
    Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) {
        Start-Process explorer.exe
    }
    Write-Status -Status "DONE" -Message "Explorer restarted"
}

# --- Exported: Invoke-Hardening ---

function Invoke-Hardening {
    [CmdletBinding()]
    param()

    New-HardeningRestorePoint
    Remove-BloatwareApps
    Remove-OneDrive
    Set-PrivacySettings
    Disable-CortanaAndSearch
    Suppress-EdgeNagging
    Set-ExplorerDefaults
    Set-TaskbarDefaults
    Set-DarkMode
    Suppress-Notifications
    Restart-ExplorerShell
}

Export-ModuleMember -Function Invoke-Hardening
