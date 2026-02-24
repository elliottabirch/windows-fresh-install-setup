# modules/debloat.psm1
# Debloating module: bloatware removal, OneDrive uninstall, Copilot/Widgets/Cortana/Bing suppression, notification/content delivery suppression.
# Uses Write-Status from common.psm1 and Set-RegistryTweak from registry.psm1 (loaded by orchestrator).
# Reads removal/keep lists from config/debloat.json.

# --- Private: Get-DebloatConfig ---

function Get-DebloatConfig {
    $configPath = Join-Path $PSScriptRoot "..\config\debloat.json"
    if (-not (Test-Path $configPath)) {
        Write-Status -Status "FAIL" -Message "Debloat config not found" -Detail $configPath
        return $null
    }
    return (Get-Content -Path $configPath -Raw | ConvertFrom-Json)
}

# --- Private: Remove-BloatwareApps ---

function Remove-BloatwareApps {
    $config = Get-DebloatConfig
    if ($null -eq $config) { return }

    $BloatwareApps = $config.remove
    $BloatwareWildcards = $config.remove_wildcards
    $KeepList = $config.keep

    # Validate: warn and skip any app that appears in both remove and keep
    $conflicts = $BloatwareApps | Where-Object { $_ -in $KeepList }
    foreach ($conflict in $conflicts) {
        Write-Status -Status "WARN" -Message "Keep/remove conflict" -Detail "$conflict is in both lists -- skipping removal"
    }
    $BloatwareApps = $BloatwareApps | Where-Object { $_ -notin $KeepList }

    Write-Status -Status "INFO" -Message "Removing bloatware apps"

    # Deprovisioned registry base path for belt-and-suspenders key creation
    $deprovBase = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\Deprovisioned"

    # Registry base for NonRemovable override (24H2 system-protected apps)
    $inboxBase = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\InboxApplications"

    # Process exact-name apps
    foreach ($appName in $BloatwareApps) {
        $pkg = Get-AppxPackage -Name $appName -AllUsers -ErrorAction SilentlyContinue
        if ($null -eq $pkg) {
            Write-Status -Status "SKIP" -Message "Remove $appName" -Detail "Not installed"
        }
        else {
            # Override NonRemovable flag if set (required for system-protected apps on 24H2)
            if ($pkg.NonRemovable) {
                try {
                    $inboxKeys = Get-ChildItem $inboxBase -ErrorAction SilentlyContinue |
                        Where-Object { $_.Name -match [regex]::Escape($appName) }
                    foreach ($key in $inboxKeys) {
                        Set-ItemProperty -Path $key.PSPath -Name "NonRemovable" -Value 0 -Type DWord -Force
                    }
                }
                catch {
                    Write-Status -Status "FAIL" -Message "Override NonRemovable for $appName" -Detail $_.Exception.Message
                }
            }

            # Remove for all users. Often returns 0x80070002 for apps whose
            # package files are already gone; SilentlyContinue lets deprovision
            # handle the rest (deprovision is the authoritative cleanup step).
            $pkg | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
            $remaining = Get-AppxPackage -Name $appName -AllUsers -ErrorAction SilentlyContinue
            if ($null -eq $remaining) {
                Write-Status -Status "DONE" -Message "Remove $appName"
            } else {
                Write-Status -Status "FAIL" -Message "Remove $appName" -Detail "Package persisted after removal attempt"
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

        # Belt-and-suspenders: ensure Deprovisioned registry key exists.
        # Use actual PackageFamilyName when available (handles system-publisher suffix).
        $familyName = if ($pkg) { $pkg.PackageFamilyName } else { "${appName}_8wekyb3d8bbwe" }
        $deprovKey = "$deprovBase\$familyName"
        if (-not (Test-Path $deprovKey)) {
            New-Item -Path $deprovKey -Force | Out-Null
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

            # Check keep list before removing wildcard-matched packages
            if ($pkgName -in $KeepList) {
                Write-Status -Status "SKIP" -Message "Remove $pkgName" -Detail "Protected by keep list (matched $pattern)"
                continue
            }

            # Override NonRemovable flag if set
            if ($pkg.NonRemovable) {
                try {
                    $inboxKeys = Get-ChildItem $inboxBase -ErrorAction SilentlyContinue |
                        Where-Object { $_.Name -match [regex]::Escape($pkgName) }
                    foreach ($key in $inboxKeys) {
                        Set-ItemProperty -Path $key.PSPath -Name "NonRemovable" -Value 0 -Type DWord -Force
                    }
                }
                catch {
                    Write-Status -Status "FAIL" -Message "Override NonRemovable for $pkgName" -Detail $_.Exception.Message
                }
            }

            $pkg | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
            $remaining = Get-AppxPackage -Name $pkgName -AllUsers -ErrorAction SilentlyContinue
            if ($null -eq $remaining) {
                Write-Status -Status "DONE" -Message "Remove $pkgName" -Detail "Matched $pattern"
            } else {
                Write-Status -Status "FAIL" -Message "Remove $pkgName" -Detail "Matched $pattern; package persisted after removal attempt"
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

            # Belt-and-suspenders: ensure Deprovisioned registry key exists
            $deprovKey = "$deprovBase\$($pkg.PackageFamilyName)"
            if (-not (Test-Path $deprovKey)) {
                New-Item -Path $deprovKey -Force | Out-Null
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

# --- Private: Disable-SystemFeatures ---

function Disable-SystemFeatures {
    # Copilot removal -- layered approach for 24H2 durability
    Write-Status -Status "INFO" -Message "Removing Copilot"
    foreach ($name in @("Microsoft.Copilot", "Microsoft.Windows.Copilot")) {
        $pkg = Get-AppxPackage -AllUsers -Name $name -ErrorAction SilentlyContinue
        if ($pkg) {
            $pkg | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
            Write-Status -Status "DONE" -Message "Uninstall $name"
        }
    }

    # Deprovision Copilot (prevent install on new profiles)
    Get-AppxProvisionedPackage -Online |
        Where-Object { $_.DisplayName -like "*Copilot*" } |
        ForEach-Object {
            Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName -ErrorAction SilentlyContinue | Out-Null
            Write-Status -Status "DONE" -Message "Deprovision Copilot" -Detail $_.DisplayName
        }

    # HKLM policy (more durable than HKCU on 24H2)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot" `
        -Name "TurnOffWindowsCopilot" -Value 1 -Description "Disable Windows Copilot (HKLM policy)"

    # HKCU policy (backward compat layer)
    Set-RegistryTweak -Path "HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot" `
        -Name "TurnOffWindowsCopilot" -Value 1 -Description "Disable Windows Copilot (HKCU policy)"

    # Widgets removal -- full removal for 24H2
    Write-Status -Status "INFO" -Message "Removing Widgets"
    $widgetPkg = Get-AppxPackage -AllUsers -Name "MicrosoftWindows.Client.WebExperience" -ErrorAction SilentlyContinue
    if ($widgetPkg) {
        $widgetPkg | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
        Write-Status -Status "DONE" -Message "Uninstall Widgets package"
    } else {
        Write-Status -Status "SKIP" -Message "Uninstall Widgets package" -Detail "Not installed"
    }

    # Deprovision Widgets
    Get-AppxProvisionedPackage -Online |
        Where-Object { $_.DisplayName -like "*WebExperience*" } |
        ForEach-Object {
            Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName -ErrorAction SilentlyContinue | Out-Null
            Write-Status -Status "DONE" -Message "Deprovision Widgets" -Detail $_.DisplayName
        }

    # Widgets Group Policy (works on all editions including Home)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Dsh" `
        -Name "AllowNewsAndInterests" -Value 0 -Description "Disable Widgets via policy"

    # Hide Widgets taskbar icon
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" `
        -Name "TaskbarDa" -Value 0 -Description "Hide Widgets taskbar icon"

    # Kill Widgets background processes
    Stop-Process -Name "Widgets" -Force -ErrorAction SilentlyContinue
    Stop-Process -Name "WidgetService" -Force -ErrorAction SilentlyContinue

    # Cortana cleanup -- defensive, handles both fresh 24H2 and upgrade scenarios
    Write-Status -Status "INFO" -Message "Cleaning up Cortana"
    $cortanaPkg = Get-AppxPackage -AllUsers -Name "Microsoft.549981C3F5F10" -ErrorAction SilentlyContinue
    if ($cortanaPkg) {
        $cortanaPkg | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
        Write-Status -Status "DONE" -Message "Uninstall Cortana"
    } else {
        Write-Status -Status "SKIP" -Message "Uninstall Cortana" -Detail "Not installed (expected on fresh 24H2)"
    }

    # Cortana policy
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" `
        -Name "AllowCortana" -Value 0 -Description "Disable Cortana"

    # Disable Cortana scheduled tasks if they exist
    $cortanaTasks = Get-ScheduledTask -TaskPath "\Microsoft\Windows\*" -ErrorAction SilentlyContinue |
        Where-Object { $_.TaskName -like "*Cortana*" }
    foreach ($task in $cortanaTasks) {
        Disable-ScheduledTask -TaskName $task.TaskName -TaskPath $task.TaskPath -ErrorAction SilentlyContinue | Out-Null
        Write-Status -Status "DONE" -Message "Disable Cortana task" -Detail $task.TaskName
    }

    # Bing search disable -- HKLM policy primary, HKCU secondary
    Write-Status -Status "INFO" -Message "Disabling Bing web search in Start menu"

    # Primary: HKLM policy (system-wide, survives profile resets)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer" `
        -Name "DisableSearchBoxSuggestions" -Value 1 -Description "Disable search box web suggestions (policy)"

    # Secondary: HKCU (per-user, covers edge cases)
    Set-RegistryTweak -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search" `
        -Name "BingSearchEnabled" -Value 0 -Description "Disable Bing search in Start menu"

    # Tertiary: Disable dynamic search content
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" `
        -Name "EnableDynamicContentInWSB" -Value 0 -Description "Disable dynamic content in search"

    # Microsoft Store auto-update disable (user wants full control)
    Write-Status -Status "INFO" -Message "Disabling Microsoft Store auto-updates"
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore" `
        -Name "AutoDownload" -Value 2 -Description "Disable Microsoft Store auto-updates"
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
    Set-RegistryTweak -Path $cdmPath -Name "FeatureManagementEnabled" -Value 0 `
        -Description "Disable feature management (24H2 content delivery)"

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
    Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-310094Enabled" -Value 0 `
        -Description "Disable tips, tricks and suggestions notifications"
    Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-338387Enabled" -Value 0 `
        -Description "Disable Get Fun Facts, Tips, etc. on lock screen"
    Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-346480Enabled" -Value 0 `
        -Description "Disable Suggested in Settings"
    Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-346481Enabled" -Value 0 `
        -Description "Disable account-related notifications"

    # Start menu recommendations and recent items
    $explorerAdvancedPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
    Set-RegistryTweak -Path $explorerAdvancedPath -Name "Start_IrisRecommendations" -Value 0 `
        -Description "Disable Start menu recommendations"
    Set-RegistryTweak -Path $explorerAdvancedPath -Name "Start_TrackDocs" -Value 0 `
        -Description "Disable recently opened items in Start menu"

    # Disable "Suggest ways I can finish setting up my device" in Settings
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement" `
        -Name "ScoobeSystemSettingEnabled" -Value 0 `
        -Description "Disable 'finish setting up' suggestions"

    # Disable tips and suggestions notifications toast
    Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\Windows.SystemToast.Suggested" `
        -Name "Enabled" -Value 0 `
        -Description "Disable suggested notifications toast"
}

# --- Exported: Invoke-Debloat ---

function Invoke-Debloat {
    [CmdletBinding()]
    param()
    Remove-BloatwareApps
    Remove-OneDrive
    Disable-SystemFeatures
    Suppress-Notifications
}

Export-ModuleMember -Function Invoke-Debloat
