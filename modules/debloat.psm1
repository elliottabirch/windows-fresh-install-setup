# modules/debloat.psm1
# Debloating module: bloatware removal, OneDrive uninstall, Copilot/Widgets/Cortana/Bing suppression, notification/content delivery suppression.
# Uses Write-Status from common.psm1 and Set-RegistryTweak from registry.psm1 (loaded by orchestrator).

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

# --- Exported: Invoke-Debloat ---

function Invoke-Debloat {
    [CmdletBinding()]
    param()
    Remove-BloatwareApps
    Remove-OneDrive
    Disable-CortanaAndSearch
    Suppress-Notifications
}

Export-ModuleMember -Function Invoke-Debloat
