# modules/ui-tweaks.psm1
# UI and quality of life module: Explorer defaults, classic context menu, taskbar cleanup, Edge suppression, dark mode.
# Uses Write-Status from common.psm1 and Set-RegistryTweak from registry.psm1 (loaded by orchestrator).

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

    # Open Explorer to This PC instead of Home
    Set-RegistryTweak -Path $explorerAdvancedPath -Name "LaunchTo" -Value 1 `
        -Description "Open Explorer to This PC"

    # Enable compact view (tighter Windows 10-style spacing)
    Set-RegistryTweak -Path $explorerAdvancedPath -Name "UseCompactMode" -Value 1 `
        -Description "Enable compact view in Explorer"

    # Disable folder type auto-detection (force General Items for all folders)
    $bagsFolderPath = "HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell"
    try {
        if (-not (Test-Path $bagsFolderPath)) {
            New-Item -Path $bagsFolderPath -Force | Out-Null
        }
        Set-RegistryTweak -Path $bagsFolderPath -Name "FolderType" -Value "NotSpecified" `
            -Type String -Description "Disable folder type auto-detection (General Items for all)"
    }
    catch {
        Write-Status -Status "FAIL" -Message "Disable folder type auto-detection" -Detail $_.Exception.Message
    }

    # Classic right-click context menu via CLSID InprocServer32 hack.
    # Status (2026-02): Works on 24H2 but Microsoft has signaled deprecation.
    # No alternative registry-only method exists. If this breaks in a future
    # cumulative update, right-clicking will show the truncated Win11 menu.
    # The user constraint is: registry-only, no third-party tools.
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

# --- Private: Remove-NavPaneClutter ---

function Remove-NavPaneClutter {
    Write-Status -Status "INFO" -Message "Removing Explorer nav pane clutter"

    # Gallery: Added in Win 11 22H2. CLSID from elevenforum.com/winaero.com.
    $galleryClsid = "{e88865ea-0e1c-4e20-9aa6-edcd0212c87c}"
    $galleryPath = "HKCU:\Software\Classes\CLSID\$galleryClsid"
    try {
        if (-not (Test-Path $galleryPath)) {
            New-Item -Path $galleryPath -Force | Out-Null
        }
        Set-ItemProperty -Path $galleryPath -Name "System.IsPinnedToNameSpaceTree" -Value 0 -Type DWord -Force
        Write-Status -Status "DONE" -Message "Remove Gallery from Explorer nav pane"
    }
    catch {
        Write-Status -Status "FAIL" -Message "Remove Gallery from Explorer nav pane" -Detail $_.Exception.Message
    }

    # Home: Added in Win 11 22H2. CLSID from elevenforum.com/winaero.com.
    $homeClsid = "{f874310e-b6b7-47dc-bc84-b9e6b38f5903}"
    $homePath = "HKCU:\Software\Classes\CLSID\$homeClsid"
    try {
        if (-not (Test-Path $homePath)) {
            New-Item -Path $homePath -Force | Out-Null
        }
        Set-ItemProperty -Path $homePath -Name "System.IsPinnedToNameSpaceTree" -Value 0 -Type DWord -Force
        Write-Status -Status "DONE" -Message "Remove Home from Explorer nav pane"
    }
    catch {
        Write-Status -Status "FAIL" -Message "Remove Home from Explorer nav pane" -Detail $_.Exception.Message
    }

    # OneDrive nav pane: Already removed by Phase 2 debloat (OneDrive uninstall cleans nav entry).
    # No action needed here -- defensive skip only.
    Write-Status -Status "SKIP" -Message "OneDrive nav pane entry" -Detail "Handled by debloat module"
}

# --- Private: Set-StartMenuDefaults ---

function Set-StartMenuDefaults {
    Write-Status -Status "INFO" -Message "Configuring Start menu"

    $explorerAdvancedPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"

    # --- Hide Recommended section (UIQO-06) ---
    # Layered approach: multiple paths for maximum edition coverage.
    # Works confirmed on Pro/Enterprise. Home edition support uncertain --
    # worst case: section remains visible but empty (content delivery suppressed by debloat module).

    # Layer 1: HKLM Explorer policy (works on Pro+, may work on Home)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer" `
        -Name "HideRecommendedSection" -Value 1 -Description "Hide Start Recommended section (policy)"

    # Layer 2: PolicyManager path (reinforcement)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Start" `
        -Name "HideRecommendedSection" -Value 1 -Description "Hide Start Recommended section (PolicyManager)"

    # Layer 3: Education environment trick (broader edition support including Home)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Education" `
        -Name "IsEducationEnvironment" -Value 1 -Description "Education environment flag (hides Recommended)"

    # Layer 4: Start layout preference -- prioritize pinned apps over recommendations
    Set-RegistryTweak -Path $explorerAdvancedPath `
        -Name "Start_Layout" -Value 1 -Description "Start menu: more pins layout"

    # --- Suppress Start menu ads and suggestions (UIQO-07) ---
    # Start_IrisRecommendations controls the "Recommended" AI-powered suggestions.
    # ContentDeliveryManager SubscribedContent is already suppressed by Phase 2 debloat.
    Set-RegistryTweak -Path $explorerAdvancedPath `
        -Name "Start_IrisRecommendations" -Value 0 -Description "Disable Start menu Iris recommendations"

    # --- Clear default Start menu pins (UIQO-10) ---
    # ConfigureStartPins JSON policy with empty pinnedList clears bloatware pins.
    # Uses HKLM policy path. The user will pin their own apps manually after setup.
    $startPinsPath = "HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Start"
    $emptyPinsJson = '{"pinnedList":[]}'
    try {
        if (-not (Test-Path $startPinsPath)) {
            New-Item -Path $startPinsPath -Force | Out-Null
        }
        Set-ItemProperty -Path $startPinsPath -Name "ConfigureStartPins" -Value $emptyPinsJson -Type String -Force
        # Also set ConfigureStartPins_ProviderSet to mark it as applied
        Set-ItemProperty -Path $startPinsPath -Name "ConfigureStartPins_ProviderSet" -Value 1 -Type DWord -Force
        Write-Status -Status "DONE" -Message "Clear default Start menu pins"
    }
    catch {
        Write-Status -Status "FAIL" -Message "Clear default Start menu pins" -Detail $_.Exception.Message
    }

    # --- Left-align Start menu and taskbar ---
    # TaskbarAl: 0=Left, 1=Center (Win11 default)
    Set-RegistryTweak -Path $explorerAdvancedPath `
        -Name "TaskbarAl" -Value 0 -Description "Left-align Start menu and taskbar"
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

    # Remove Task View button (user doesn't use virtual desktops; Win+Tab still available)
    Set-RegistryTweak -Path $explorerAdvancedPath -Name "ShowTaskViewButton" -Value 0 `
        -Description "Remove Task View button from taskbar"

    # Search: icon only (0=Hidden, 1=Icon only, 2=Search box, 3=Icon with label)
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" `
        -Name "SearchboxTaskbarMode" -Value 1 -Description "Show search as icon only on taskbar"

    # Never combine taskbar buttons (show labels). Natively restored in 23H2/24H2.
    # TaskbarGlomLevel: 0=Always combine, 1=When full, 2=Never combine
    Set-RegistryTweak -Path $explorerAdvancedPath -Name "TaskbarGlomLevel" -Value 2 `
        -Description "Never combine taskbar buttons (show labels)"

    # Disable News and Interests / weather widget on taskbar
    # ShellFeedsTaskbarViewMode: 0=Icon+text, 1=Icon only, 2=Off
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Feeds" `
        -Name "ShellFeedsTaskbarViewMode" -Value 2 -Description "Disable News and Interests on taskbar"

    # System tray: show all icons
    # NOTE: EnableAutoTray is IGNORED on Windows 11 22H2+. Microsoft moved tray icon
    # visibility to per-app binary-encoded values under NotifyIconSettings.
    # There is no script-compatible master toggle. User must configure manually:
    # Settings > Personalization > Taskbar > Other system tray icons > toggle each ON
    Write-Status -Status "INFO" -Message "System tray icons: manual config required" `
        -Detail "Settings > Personalization > Taskbar > Other system tray icons"
}

# --- Private: Unpin-DefaultTaskbarApps ---

function Unpin-DefaultTaskbarApps {
    Write-Status -Status "INFO" -Message "Unpinning default taskbar apps"

    # COM Shell.Application taskbar namespace does not work from elevated sessions.
    # Detect elevation and skip gracefully rather than hanging or throwing Access Denied.
    $isElevated = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
        [Security.Principal.WindowsBuiltInRole]::Administrator)
    if ($isElevated) {
        Write-Status -Status "SKIP" -Message "Unpin default taskbar apps" `
            -Detail "COM Shell verbs unavailable in elevated session; run from standard user context"
        return
    }

    try {
        $shell = New-Object -ComObject Shell.Application
        $taskbar = $shell.NameSpace('shell:::{4234d49b-0245-4df3-b780-3893943456e1}')

        if ($null -eq $taskbar) {
            Write-Status -Status "SKIP" -Message "Unpin default taskbar apps" -Detail "Taskbar namespace unavailable"
            return
        }

        foreach ($appName in @("Microsoft Edge", "Microsoft Store")) {
            $app = $taskbar.Items() | Where-Object { $_.Name -eq $appName }
            if ($null -eq $app) {
                Write-Status -Status "SKIP" -Message "Unpin $appName" -Detail "Not pinned"
                continue
            }
            $verb = $app.Verbs() | Where-Object { $_.Name -replace '&','' -match 'Unpin from taskbar' }
            if ($null -eq $verb) {
                Write-Status -Status "SKIP" -Message "Unpin $appName" -Detail "No unpin verb available"
                continue
            }
            $verb.DoIt()
            Write-Status -Status "DONE" -Message "Unpin $appName from taskbar"
        }
    }
    catch {
        Write-Status -Status "FAIL" -Message "Unpin default taskbar apps" -Detail $_.Exception.Message
    }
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

    # --- 24H2 additions (researched 2026-02) ---

    # Acrobat subscription upsell
    Set-RegistryTweak -Path $edgePolicyPath -Name "ShowAcrobatSubscriptionButton" -Value 0 `
        -Description "Disable Acrobat subscription button in Edge"

    # App launcher on new tab page
    Set-RegistryTweak -Path $edgePolicyPath -Name "NewTabPageAppLauncherEnabled" -Value 0 `
        -Description "Disable app launcher on Edge new tab"

    # Browser switch / migration prompts
    Set-RegistryTweak -Path $edgePolicyPath -Name "GuidedSwitchEnabled" -Value 0 `
        -Description "Disable Edge browser switch prompts"

    # Feedback and personalization
    Set-RegistryTweak -Path $edgePolicyPath -Name "UserFeedbackAllowed" -Value 0 `
        -Description "Disable Edge feedback prompts"
    Set-RegistryTweak -Path $edgePolicyPath -Name "PersonalizationReportingEnabled" -Value 0 `
        -Description "Disable Edge personalization reporting"

    # Forced sync and sign-in
    Set-RegistryTweak -Path $edgePolicyPath -Name "ForceSync" -Value 0 `
        -Description "Disable Edge forced sync"
    Set-RegistryTweak -Path $edgePolicyPath -Name "WebToBrowserSignInEnabled" -Value 0 `
        -Description "Disable Edge web-to-browser sign-in"
    Set-RegistryTweak -Path $edgePolicyPath -Name "ImplicitSignInEnabled" -Value 0 `
        -Description "Disable Edge implicit sign-in"
    Set-RegistryTweak -Path $edgePolicyPath -Name "NonRemovableProfileEnabled" -Value 0 `
        -Description "Prevent Edge non-removable profiles"

    # IE redirect prompts
    Set-RegistryTweak -Path $edgePolicyPath -Name "HideInternetExplorerRedirectUXForIncompatibleSitesEnabled" -Value 1 `
        -Description "Hide IE redirect prompts in Edge"

    # Local AI model features
    Set-RegistryTweak -Path $edgePolicyPath -Name "GenAILocalFoundationalModelSettings" -Value 0 `
        -Description "Disable Edge local AI models"

    # Recommended policies (shopping, rewards, sidebar)
    $edgeRecommendedPath = "$edgePolicyPath\Recommended"
    Set-RegistryTweak -Path $edgeRecommendedPath -Name "EdgeShoppingAssistantEnabled" -Value 0 `
        -Description "Disable Edge shopping assistant"
    Set-RegistryTweak -Path $edgeRecommendedPath -Name "ShowMicrosoftRewards" -Value 0 `
        -Description "Disable Microsoft Rewards in Edge"
    Set-RegistryTweak -Path $edgeRecommendedPath -Name "HubsSidebarEnabled" -Value 0 `
        -Description "Disable Edge hubs sidebar"

    # Wallet checkout
    Set-RegistryTweak -Path $edgeRecommendedPath -Name "EdgeWalletCheckoutEnabled" -Value 0 `
        -Description "Disable Edge Wallet checkout"

    # Quick search mini menu
    Set-RegistryTweak -Path $edgeRecommendedPath -Name "QuickSearchShowMiniMenu" -Value 0 `
        -Description "Disable Edge quick search mini menu"

    # Browser essentials toolbar pin
    Set-RegistryTweak -Path $edgeRecommendedPath -Name "PinBrowserEssentialsToolbarButton" -Value 0 `
        -Description "Disable Browser Essentials toolbar pin"

    # Visual search
    Set-RegistryTweak -Path $edgeRecommendedPath -Name "VisualSearchEnabled" -Value 0 `
        -Description "Disable Edge visual search"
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

# --- Exported: Invoke-UITweaks ---

function Invoke-UITweaks {
    [CmdletBinding()]
    param()
    Set-ExplorerDefaults
    Remove-NavPaneClutter
    Set-StartMenuDefaults
    Set-TaskbarDefaults
    Unpin-DefaultTaskbarApps
    Suppress-EdgeNagging
    Set-DarkMode
    Restart-ExplorerShell
}

Export-ModuleMember -Function Invoke-UITweaks
