# Phase 2: Debloating - Research

**Researched:** 2026-02-23
**Domain:** Windows 11 24H2 UWP app removal, feature suppression, silent install prevention
**Confidence:** HIGH

## Summary

Windows 11 24H2 debloating is a well-understood domain with mature community tooling (Sophia Script, Win11Debloat, Chris Titus WinUtil) and clear PowerShell/registry patterns. The existing `modules/debloat.psm1` already implements ~80% of what is needed. The key gaps are: (1) the removal list needs updating for 24H2-era apps like MSTeams, Clipchamp, and Todos; (2) Copilot removal has fundamentally changed since the code was written -- the old `TurnOffWindowsCopilot` policy is deprecated and Copilot is now a regular app requiring multi-layered removal; (3) a `config/debloat.json` config file needs to be created to externalize both removal and keep lists.

The deprovisioning pattern used in the existing code (`Remove-AppxProvisionedPackage`) is correct and remains the authoritative method on 24H2. Combined with `ContentDeliveryManager` registry suppression, this provides the most durable protection against reinstallation. The `Deprovisioned` registry key under `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\Deprovisioned` is the official Microsoft mechanism that prevents removed apps from returning during feature updates.

**Primary recommendation:** Refactor debloat.psm1 to read removal/keep lists from `config/debloat.json`, update the app list for 24H2, replace Copilot removal with the layered approach (uninstall app + deprovision + registry policy), and add Widgets full removal (package uninstall + Group Policy + process kill).

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

1. **Bloatware App List Audit** -- Keep list (explicitly preserved): WindowsStore, Store.Purchases licensing component, WindowsCalculator, Windows.Photos, WindowsNotepad, WindowsTerminal, ScreenSketch (Snipping Tool), WindowsCamera, HEIFImageExtension, VP9VideoExtensions, WebpImageExtension. Confirmed removals include GamingServices, MicrosoftStickyNotes, WindowsMaps, WindowsFeedbackHub, YourPhone/Phone Link, all Xbox-related packages. New apps to audit in research. Adobe wildcard safety to be verified.

2. **Widgets and Copilot Depth** -- Widgets: full removal (uninstall UWP package, disable via Group Policy, kill background process). Copilot: research current 24H2 methods (changed from sidebar to regular app). Cortana: package removal + policy + service/task cleanup. Bing search: Claude decides most durable approach.

3. **Silent Reinstall Prevention** -- Research best practices for 24H2 to prevent provisioned packages restoring on feature updates, Store auto-installs, and ContentDeliveryManager re-activation. Microsoft Store auto-updates: disable entirely. Suggestions/tips/ads: Claude decides (eliminate advertising, keep useful notifications).

4. **Keep List and Config Architecture** -- Create `config/debloat.json` with `remove`, `remove_wildcards`, and `keep` arrays. Module reads config at runtime and validates keep list against removal list.

### Claude's Discretion

- Bing search approach: registry keys vs Group Policy -- pick most durable
- Suggestions/tips/ads suppression: eliminate advertising feel, keep useful notifications
- Silent reinstall prevention: determine community consensus on what works for 24H2

### Deferred Ideas (OUT OF SCOPE)

None -- all discussion stayed within Phase 2 scope.

**Out of scope for Phase 2:**
- Privacy/telemetry settings (Phase 3)
- UI tweaks, Explorer, taskbar, Edge (Phase 4)
- Post-update remediation (Phase 9)
- Dev environment setup (separate repo)
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| DBLT-01 | Remove preinstalled UWP bloatware and prevent reinstall on new profiles | App list audit (fresh 24H2 list), deprovisioning pattern, Deprovisioned registry keys, config/debloat.json architecture |
| DBLT-02 | Remove Copilot and block re-installation via Windows Update | Layered removal: uninstall app + deprovision + registry policy + SilentInstalledAppsEnabled suppression |
| DBLT-03 | Remove Widgets from taskbar and disable background process | Package uninstall (MicrosoftWindows.Client.WebExperience) + Group Policy (AllowWidgets) + TaskbarDa registry |
| DBLT-04 | Disable Cortana and remove background processes | Cortana is removed in 24H2 clean installs; code should be defensive (remove if present, skip if absent) |
| DBLT-05 | Disable Bing search in Start menu while keeping search box | DisableSearchBoxSuggestions (HKLM policy) + BingSearchEnabled (HKCU) + EnableDynamicContentInWSB |
| DBLT-06 | Remove/neuter OneDrive (uninstall + Explorer nav removal) | Existing code is solid; winget-first with exe fallback, folder cleanup, nav pane CLSID removal |
| NOTF-01 | Disable content delivery, silent app installs, OEM apps, soft landing tips | ContentDeliveryManager registry values + FeatureManagementEnabled + Deprovisioned registry keys |
| NOTF-02 | Disable all SubscribedContent types (Welcome Experience, tips, suggestions, Timeline) | Existing SubscribedContent-* registry values cover this; add any missing 24H2 content IDs |
</phase_requirements>

## Standard Stack

### Core

| Tool | Version | Purpose | Why Standard |
|------|---------|---------|--------------|
| PowerShell Appx module | Built-in (5.1+) | `Get-AppxPackage`, `Remove-AppxPackage` for UWP app removal | Microsoft's native API for UWP management |
| PowerShell DISM module | Built-in (5.1+) | `Get-AppxProvisionedPackage`, `Remove-AppxProvisionedPackage` for deprovisioning | Official method to prevent app reinstall on new user profiles |
| WinGet | Built-in (24H2) | Fallback uninstaller for apps not removable via Appx (OneDrive, Copilot) | Microsoft's package manager; handles both Store and traditional apps |
| Set-RegistryTweak | lib/registry.psm1 | Idempotent registry value setting with skip/done/fail status | Project's existing helper; all registry changes MUST use this |
| Write-Status | lib/common.psm1 | Consistent status output (SKIP/DONE/FAIL/INFO) | Project's existing helper; all output MUST use this |

### Supporting

| Tool | Version | Purpose | When to Use |
|------|---------|---------|-------------|
| ConvertFrom-Json | Built-in | Parse config/debloat.json | Config file loading at module entry |
| Stop-Process | Built-in | Kill Widgets.exe and other background processes | After package removal to clean up running instances |
| Get-ScheduledTask / Disable-ScheduledTask | Built-in | Disable Cortana-related scheduled tasks if present | Defensive cleanup on upgrade installs (not needed on 24H2 clean) |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| AppxProvisionedPackage deprovisioning | Deprovisioned registry key only | Registry key is a fallback; deprovisioning via cmdlet is authoritative and auto-creates the registry key |
| winget uninstall for all apps | Appx cmdlets only | winget handles non-Store apps (OneDrive) that Appx cannot; use both |
| Group Policy Editor (gpedit.msc) | Direct registry key writes | gpedit only on Pro/Enterprise; registry writes work on all editions including Home |

## Architecture Patterns

### Recommended Module Structure

```
config/
  debloat.json          # Externalized removal/keep lists and wildcards
modules/
  debloat.psm1          # Main module: Invoke-Debloat entry point
lib/
  common.psm1           # Write-Status
  registry.psm1         # Set-RegistryTweak, Test-RegistryValue
```

### Pattern 1: Config-Driven Removal

**What:** Move hardcoded app lists to `config/debloat.json` and read at runtime.
**When to use:** Always -- this is a locked user decision.
**Example:**

```json
{
  "remove": [
    "Clipchamp.Clipchamp",
    "Microsoft.549981C3F5F10",
    "Microsoft.BingNews",
    "Microsoft.BingSearch",
    "Microsoft.BingWeather",
    "Microsoft.Copilot",
    "Microsoft.GamingApp",
    "Microsoft.GetHelp",
    "Microsoft.Getstarted",
    "Microsoft.Microsoft3DViewer",
    "Microsoft.MicrosoftOfficeHub",
    "Microsoft.MicrosoftSolitaireCollection",
    "Microsoft.MicrosoftStickyNotes",
    "Microsoft.MixedReality.Portal",
    "Microsoft.MSPaint",
    "Microsoft.Office.OneNote",
    "Microsoft.OutlookForWindows",
    "Microsoft.People",
    "Microsoft.SkypeApp",
    "Microsoft.Todos",
    "Microsoft.Wallet",
    "Microsoft.Windows.DevHome",
    "Microsoft.WindowsAlarms",
    "microsoft.windowscommunicationsapps",
    "Microsoft.WindowsFeedbackHub",
    "Microsoft.WindowsMaps",
    "Microsoft.WindowsSoundRecorder",
    "Microsoft.Xbox.TCUI",
    "Microsoft.XboxApp",
    "Microsoft.XboxGameOverlay",
    "Microsoft.XboxGamingOverlay",
    "Microsoft.XboxIdentityProvider",
    "Microsoft.XboxSpeechToTextOverlay",
    "Microsoft.YourPhone",
    "Microsoft.ZuneMusic",
    "Microsoft.ZuneVideo",
    "MicrosoftCorporationII.QuickAssist",
    "MicrosoftWindows.Client.WebExperience",
    "MicrosoftWindows.CrossDevice",
    "MSTeams",
    "SpotifyAB.SpotifyMusic"
  ],
  "remove_wildcards": [
    "*CandyCrush*",
    "*BubbleWitch*",
    "*Disney*",
    "*Dolby*",
    "*EclipseManager*",
    "*Facebook*",
    "*Twitter*",
    "*Minecraft*",
    "*Royal Revolt*",
    "*Sway*",
    "*king.com*",
    "*AdobeSystemsIncorporated*",
    "*TikTok*",
    "*LinkedIn*"
  ],
  "keep": [
    "Microsoft.WindowsStore",
    "Microsoft.StorePurchaseApp",
    "Microsoft.WindowsCalculator",
    "Microsoft.Windows.Photos",
    "Microsoft.WindowsNotepad",
    "Microsoft.WindowsTerminal",
    "Microsoft.ScreenSketch",
    "Microsoft.WindowsCamera",
    "Microsoft.HEIFImageExtension",
    "Microsoft.VP9VideoExtensions",
    "Microsoft.WebpImageExtension",
    "Microsoft.DesktopAppInstaller",
    "Microsoft.VCLibs.140.00",
    "Microsoft.UI.Xaml.2.8"
  ]
}
```

Source: Cross-referenced from Win11Debloat, Sophia Script, Tom4tot/Windows-11-Personal-Setup, and Microsoft official provisioned apps documentation.

### Pattern 2: Layered Feature Removal (Copilot/Widgets)

**What:** Multi-step removal: (1) uninstall package, (2) deprovision, (3) registry policy disable, (4) kill background process.
**When to use:** For features that have multiple reinstallation vectors (Copilot, Widgets).
**Example:**

```powershell
# Step 1: Uninstall app for all users
Get-AppxPackage -AllUsers -Name "Microsoft.Copilot" | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue

# Step 2: Deprovision (prevent install for new users)
Get-AppxProvisionedPackage -Online |
    Where-Object { $_.DisplayName -like "*Copilot*" } |
    Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue

# Step 3: Registry policy to disable
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot" `
    -Name "TurnOffWindowsCopilot" -Value 1 -Description "Disable Windows Copilot (policy)"

# Step 4: Prevent silent reinstall
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager" `
    -Name "SilentInstalledAppsEnabled" -Value 0 -Description "Prevent silent app reinstall"
```

### Pattern 3: Defensive Removal (Check Before Acting)

**What:** Always check if a package/feature exists before attempting removal. The existing code already does this well.
**When to use:** For every removal operation -- makes the script idempotent and safe to re-run.
**Example:**

```powershell
$pkg = Get-AppxPackage -Name $appName -AllUsers -ErrorAction SilentlyContinue
if ($null -eq $pkg) {
    Write-Status -Status "SKIP" -Message "Remove $appName" -Detail "Not installed"
} else {
    $pkg | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
    Write-Status -Status "DONE" -Message "Remove $appName"
}
```

### Anti-Patterns to Avoid

- **Removing system apps by wildcard without a keep-list check:** Wildcard patterns like `*Microsoft*` can destroy critical system components. Always validate against the keep list before removal.
- **Using only `Remove-AppxPackage` without deprovisioning:** The app will return when a new user profile is created. Always pair with `Remove-AppxProvisionedPackage`.
- **Relying solely on the old `TurnOffWindowsCopilot` HKCU policy:** This is deprecated on 24H2 and insufficient. Must use the layered approach (uninstall + deprovision + HKLM policy).
- **Killing processes without removing the package:** Process will respawn on next login. Remove the source package first.
- **Hardcoding app lists in the PowerShell module:** Violates the config-driven architecture decision. All lists must live in `config/debloat.json`.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| UWP app removal | Custom WMI/COM interop | `Get-AppxPackage` + `Remove-AppxPackage` | Microsoft's native cmdlets handle all edge cases (staged vs installed, per-user vs all-users) |
| Preventing app reinstall on new profiles | Custom file deletion | `Remove-AppxProvisionedPackage` | The cmdlet creates the `Deprovisioned` registry key automatically |
| OneDrive uninstall | Manual file deletion only | `winget uninstall --id "Microsoft.OneDrive"` with setup.exe fallback | winget handles the uninstaller registration cleanup automatically |
| App presence detection | Checking file paths | `Get-AppxPackage -Name $name -AllUsers` | Package may be registered but files moved; the cmdlet checks actual registration |

**Key insight:** The PowerShell Appx and DISM modules already handle all the complexity of UWP lifecycle management. Attempting to bypass them (e.g., deleting WindowsApps directories directly) causes orphaned registrations, broken updates, and sometimes BSODs.

## Common Pitfalls

### Pitfall 1: Removing Microsoft.GamingServices Breaks Game Pass

**What goes wrong:** GamingServices is required for Xbox Game Pass. Removing it prevents games from launching.
**Why it happens:** GamingServices sounds like bloat but is a dependency for Game Pass titles.
**How to avoid:** This is intentionally in the removal list per user decision (user uses Steam/Battle.net/Epic only, not Game Pass). Document this clearly in the config file with comments.
**Warning signs:** If user later installs Game Pass games, GamingServices must be reinstalled via Store.

### Pitfall 2: Widgets Package Removal Alone Does Not Stop Background Process

**What goes wrong:** Even after `Remove-AppxPackage`, Widgets.exe may continue running until next reboot.
**Why it happens:** The running process is not terminated by package removal.
**How to avoid:** After removing the package, explicitly `Stop-Process -Name "Widgets" -Force -ErrorAction SilentlyContinue`. Also set the TaskbarDa registry value and AllowWidgets Group Policy.
**Warning signs:** Widgets.exe visible in Task Manager after running the script.

### Pitfall 3: ContentDeliveryManager Values Reset After Feature Updates

**What goes wrong:** Major Windows updates (e.g., 24H2 to 25H2) can reset ContentDeliveryManager HKCU values to defaults.
**Why it happens:** Feature updates sometimes recreate user profile registry hives.
**How to avoid:** This is inherently a re-run scenario. The script must be idempotent (already is with Set-RegistryTweak). Phase 9 remediation will handle re-application.
**Warning signs:** Suggested apps reappearing in Start menu after a major update.

### Pitfall 4: Copilot Reinstalls via Windows Update

**What goes wrong:** After removing Copilot as an app, Windows Update may silently reinstall it.
**Why it happens:** Copilot is delivered as a Store app that can be pushed via content delivery.
**How to avoid:** Use the full layered approach: uninstall + deprovision + HKLM policy + SilentInstalledAppsEnabled=0 + ContentDeliveryAllowed=0.
**Warning signs:** Copilot icon reappearing on taskbar after Windows Update.

### Pitfall 5: Adobe Wildcard Removing Creative Cloud Components

**What goes wrong:** The `*AdobeSystemsIncorporated*` wildcard could remove UWP components used by Adobe CC.
**Why it happens:** Adobe uses UWP sidecar components (AdobeNotificationClient) alongside their traditional Win32 installers.
**How to avoid:** Research finding: Adobe CC does use UWP components (AdobeNotificationClient, Adobe XD historically). However, these are installed by the CC installer, not preprovisioned by Windows. The wildcard targets OEM-preinstalled Adobe trial offers (Acrobat Reader, Creative Cloud free trial). **Recommendation: Keep the wildcard** -- it only matches OEM-provisioned promotional apps. If the user later installs Adobe CC, those UWP components are installed by the CC desktop app installer and use the publisher name `CN=Adobe Inc.` (post-rebrand) which does not match the old `AdobeSystemsIncorporated` pattern. **Confidence: MEDIUM** -- this should be validated on the actual machine after Adobe CC install.
**Warning signs:** Adobe CC installer failing with UWP-related errors after debloat runs.

### Pitfall 6: ScreenSketch and WindowsCamera Are in Both Keep and Remove Lists

**What goes wrong:** The existing code removes ScreenSketch and WindowsCamera, but the CONTEXT.md keep list explicitly preserves them.
**Why it happens:** The original hardening script was more aggressive; the user has now decided to keep these apps.
**How to avoid:** Move these to the `keep` list in `config/debloat.json`. The module must check the keep list before any removal.
**Warning signs:** Snipping Tool or Camera missing after running debloat.

## Code Examples

Verified patterns from official Microsoft documentation and community tools:

### Config File Loading

```powershell
# Source: Project pattern -- read JSON config at module entry
function Get-DebloatConfig {
    $configPath = Join-Path $PSScriptRoot "..\config\debloat.json"
    if (-not (Test-Path $configPath)) {
        Write-Status -Status "FAIL" -Message "Config not found" -Detail $configPath
        return $null
    }
    $config = Get-Content -Path $configPath -Raw | ConvertFrom-Json
    return $config
}
```

### Keep-List Validation

```powershell
# Validate removal list against keep list before any removals
function Test-KeepListConflict {
    param(
        [string[]]$RemoveList,
        [string[]]$KeepList
    )
    $conflicts = $RemoveList | Where-Object { $_ -in $KeepList }
    foreach ($conflict in $conflicts) {
        Write-Status -Status "WARN" -Message "Keep/remove conflict" -Detail "$conflict is in both lists -- skipping removal"
    }
    return $conflicts
}
```

### Deprovisioned Registry Key (Belt-and-Suspenders)

```powershell
# Source: Microsoft Learn -- "Keep removed apps from returning during an update"
# https://learn.microsoft.com/en-us/windows/application-management/remove-provisioned-apps-during-update
# The Deprovisioned key tells Windows not to reinstall the app during feature updates.
# Remove-AppxProvisionedPackage creates this automatically, but we add it defensively.
$deprovisionedBase = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Appx\AppxAllUserStore\Deprovisioned"
$keyPath = "$deprovisionedBase\${appName}_8wekyb3d8bbwe"
if (-not (Test-Path $keyPath)) {
    New-Item -Path $keyPath -Force | Out-Null
}
```

### Widgets Full Removal

```powershell
# Source: Multiple community guides + Microsoft docs
# Step 1: Remove package
Get-AppxPackage -AllUsers -Name "MicrosoftWindows.Client.WebExperience" |
    Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue

# Step 2: Deprovision
Get-AppxProvisionedPackage -Online |
    Where-Object { $_.DisplayName -like "*WebExperience*" } |
    Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue

# Step 3: Group Policy registry equivalent (works on all editions)
# Computer Configuration > Administrative Templates > Windows Components > Widgets > Allow Widgets = Disabled
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Dsh" `
    -Name "AllowNewsAndInterests" -Value 0 -Description "Disable Widgets via policy"

# Step 4: Hide taskbar icon
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" `
    -Name "TaskbarDa" -Value 0 -Description "Hide Widgets taskbar icon"

# Step 5: Kill background process
Stop-Process -Name "Widgets" -Force -ErrorAction SilentlyContinue
Stop-Process -Name "WidgetService" -Force -ErrorAction SilentlyContinue
```

### Copilot Full Removal (24H2)

```powershell
# Source: Microsoft Q&A, HowToGeek, community guides
# Note: On 24H2, Copilot is a regular app (Microsoft.Copilot), not integrated sidebar

# Step 1: Uninstall app
Get-AppxPackage -AllUsers -Name "Microsoft.Copilot" |
    Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
# Also try the Windows.Copilot variant
Get-AppxPackage -AllUsers -Name "Microsoft.Windows.Copilot" |
    Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue

# Step 2: Deprovision
Get-AppxProvisionedPackage -Online |
    Where-Object { $_.DisplayName -like "*Copilot*" } |
    Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue

# Step 3: HKLM policy (more durable than HKCU on 24H2)
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsCopilot" `
    -Name "TurnOffWindowsCopilot" -Value 1 -Description "Disable Windows Copilot (HKLM policy)"
# Keep HKCU policy for backward compat
Set-RegistryTweak -Path "HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot" `
    -Name "TurnOffWindowsCopilot" -Value 1 -Description "Disable Windows Copilot (HKCU policy)"
```

### Bing Search Disable (Recommended Approach)

```powershell
# Recommendation: Use BOTH registry methods for maximum durability
# The HKLM policy key (DisableSearchBoxSuggestions) is the most resilient
# The HKCU key (BingSearchEnabled) is a secondary layer

# Primary: HKLM policy (system-wide, survives profile resets)
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer" `
    -Name "DisableSearchBoxSuggestions" -Value 1 -Description "Disable search box web suggestions (policy)"

# Secondary: HKCU (per-user, covers edge cases)
Set-RegistryTweak -Path "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Search" `
    -Name "BingSearchEnabled" -Value 0 -Description "Disable Bing search in Start menu"

# Tertiary: Disable dynamic search content
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Windows Search" `
    -Name "EnableDynamicContentInWSB" -Value 0 -Description "Disable dynamic content in search"
```

### Microsoft Store Auto-Update Disable

```powershell
# Source: Eleven Forum tutorial + Microsoft documentation
# Use HKLM policy path (works on all editions, cannot be overridden by GUI)
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore" `
    -Name "AutoDownload" -Value 2 -Description "Disable Microsoft Store auto-updates"
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Copilot as integrated sidebar (`TurnOffWindowsCopilot` HKCU) | Copilot as standalone app (uninstall + deprovision + HKLM policy) | Windows 11 24H2 (Oct 2024) | Old HKCU policy alone is insufficient; must use layered removal |
| Cortana removal required (package + policy + tasks) | Cortana removed from 24H2 clean installs by Microsoft | Windows 11 24H2 | Cortana removal code should be defensive (remove if present, no-op if absent) |
| Manual Deprovisioned registry keys needed | `Remove-AppxProvisionedPackage` auto-creates Deprovisioned keys (fixed in 1803+) | Windows 10 1803 | No need to manually create keys if deprovisioning online; defensive creation is still good practice |
| Per-app Content Delivery Manager suppression | Comprehensive CDM + FeatureManagementEnabled suppression | 2024-2025 | Add `FeatureManagementEnabled=0` to CDM suppressions for 24H2 |
| Policy-based app removal (GPO/CSP for 25H2 Enterprise) | New in 25H2, not available in 24H2 | Oct 2025 (25H2) | Not applicable to this project's 24H2 target; PowerShell approach remains correct |

**Deprecated/outdated:**
- `TurnOffWindowsCopilot` as HKCU-only policy: Deprecated by Microsoft for 24H2; keep as secondary layer but not primary
- Cortana package `Microsoft.549981C3F5F10`: No longer present on 24H2 clean installs; keep in removal list for upgrade scenarios
- `Microsoft.Windows.DevHome`: Deprecated by Microsoft starting May 2025; still appears on some 24H2 installs

## Open Questions

1. **Copilot package name: `Microsoft.Copilot` vs `Microsoft.Windows.Copilot`**
   - What we know: Both names appear in community guides. The 24H2 app is typically `Microsoft.Copilot` from Store, but `Microsoft.Windows.Copilot` has also been referenced.
   - What's unclear: Which exact name is provisioned on a fresh 24H2 install.
   - Recommendation: Try both names defensively (the code already handles "not found" gracefully with `-ErrorAction SilentlyContinue`). LOW risk -- worst case is a harmless SKIP status.

2. **Adobe wildcard safety with Creative Cloud**
   - What we know: The `*AdobeSystemsIncorporated*` wildcard targets OEM-preinstalled promotional apps. Adobe rebranded their publisher to `CN=Adobe Inc.` Post-2020 CC apps use this new publisher.
   - What's unclear: Whether any current Adobe CC UWP sidecar components still use the old `AdobeSystemsIncorporated` publisher string.
   - Recommendation: Keep the wildcard for now. Add a note in config/debloat.json that this should be validated if Adobe CC install fails. MEDIUM confidence.

3. **Widgets Group Policy registry path**
   - What we know: Multiple sources reference different policy paths: `HKLM\SOFTWARE\Policies\Microsoft\Dsh` (AllowNewsAndInterests) and `HKLM\SOFTWARE\Policies\Microsoft\Windows\Windows Feed` (EnableFeeds).
   - What's unclear: Which is the canonical path for 24H2.
   - Recommendation: Use `HKLM\SOFTWARE\Policies\Microsoft\Dsh\AllowNewsAndInterests=0` as the primary (most commonly cited in 24H2 guides), and add `TaskbarDa=0` as a secondary layer. HIGH confidence this combination works.

## Sources

### Primary (HIGH confidence)
- [Microsoft Learn: Keep removed apps from returning during an update](https://learn.microsoft.com/en-us/windows/application-management/remove-provisioned-apps-during-update) -- Deprovisioned registry key mechanism
- [Microsoft Learn: Overview of apps on Windows client devices](https://learn.microsoft.com/en-us/windows/application-management/overview-windows-apps) -- Provisioned app architecture
- [Microsoft TechCommunity: Policy-based removal of pre-installed Microsoft Store apps](https://techcommunity.microsoft.com/blog/windows-itpro-blog/policy-based-removal-of-pre-installed-microsoft-store-apps/4463835) -- 25H2 enterprise policy (reference only)
- [Microsoft Learn: Deprecated features in the Windows client](https://learn.microsoft.com/en-us/windows/whats-new/deprecated-features) -- Cortana deprecation
- [BleepingComputer: Windows 24H2 will remove Cortana and WordPad apps](https://www.bleepingcomputer.com/news/microsoft/microsoft-windows-24h2-will-remove-cortana-and-wordpad-apps/) -- Cortana removal confirmation

### Secondary (MEDIUM confidence)
- [HowToGeek: How to rip out Copilot from Windows 11](https://www.howtogeek.com/how-to-rip-out-copilot-from-windows-11/) -- Copilot removal methods verified against MS Q&A
- [AllThings.how: Uninstall Copilot and disable AI features on 24H2](https://allthings.how/uninstall-copilot-and-disable-ai-features-windows-11-24h2-2/) -- Copilot layered removal approach
- [WOSHub: Disable/Remove Taskbar Widgets](https://woshub.com/disable-remove-taskbat-widgets-windows/) -- Widgets removal methods
- [WOSHub: Disable Web Search in Start Menu](https://woshub.com/disable-web-search-windows-start-menu/) -- Bing search registry methods
- [Tom4tot/Windows-11-Personal-Setup](https://github.com/Tom4tot/Windows-11-Personal-Setup) -- 24H2/25H2 provisioned app list cross-reference
- [ElevenForum: Enable or Disable Auto Update Apps in Store](https://www.elevenforum.com/t/enable-or-disable-automatically-update-apps-in-microsoft-store-in-windows-11.16757/) -- Store auto-update disable methods
- [Microsoft TechCommunity: Windows 11 24H2 Copilot Removal discussion](https://techcommunity.microsoft.com/discussions/windows11/windows-11-24h2---copilot-removal/4275592) -- AppLocker + PowerShell combined approach

### Tertiary (LOW confidence)
- Adobe UWP component analysis: Based on community discussions and publisher name inference. Should be validated on actual machine.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH -- PowerShell Appx/DISM cmdlets are the only correct approach; well-documented by Microsoft
- Architecture: HIGH -- Config-driven removal is a straightforward JSON + PowerShell pattern; the existing module structure is sound
- Pitfalls: HIGH -- Well-documented by community tools (Sophia Script, Win11Debloat) and Microsoft Q&A
- Copilot removal: MEDIUM -- 24H2 changed the approach significantly; layered removal is community consensus but Microsoft has not published official guidance for consumer editions
- Adobe wildcard safety: MEDIUM -- Based on publisher name analysis, not direct testing
- Widgets policy path: MEDIUM -- Multiple paths cited across sources; `Dsh\AllowNewsAndInterests` is most commonly referenced for 24H2

**Research date:** 2026-02-23
**Valid until:** 2026-03-23 (30 days -- stable domain, Windows 11 24H2 is a released OS version)

## Appendix: Fresh 24H2 App List Audit

### Apps NEW to 24H2 (not in existing debloat.psm1 removal list)

These apps ship on fresh 24H2 installs and should be **added to the removal list**:

| Package Name | Display Name | Recommendation |
|-------------|--------------|----------------|
| `Clipchamp.Clipchamp` | Clipchamp Video Editor | REMOVE -- bloatware video editor |
| `Microsoft.Todos` | Microsoft To Do | REMOVE -- user doesn't use it |
| `MSTeams` | Microsoft Teams (free) | REMOVE -- user uses Teams via work/browser |
| `MicrosoftCorporationII.QuickAssist` | Quick Assist | REMOVE -- remote assistance tool, not needed |

### Apps in existing list that need adjustment

| Package Name | Current Status | Recommended Change |
|-------------|----------------|-------------------|
| `Microsoft.ScreenSketch` | In removal list | MOVE TO KEEP LIST -- user decided to keep Snipping Tool |
| `Microsoft.WindowsCamera` | In removal list | MOVE TO KEEP LIST -- user decided to keep Camera |
| `Microsoft.MSPaint` | In removal list | REVIEW -- this is Paint 3D (legacy), not modern Paint. Modern Paint is `Microsoft.Paint`. Safe to keep in removal list. |
| `Microsoft.GamingServices` | In removal list | KEEP IN REMOVAL -- confirmed by user (Steam/Battle.net only) |
| `Microsoft.WindowsSoundRecorder` | In removal list | KEEP IN REMOVAL -- user didn't mention keeping it |

### Wildcard additions recommended

| Pattern | Reason |
|---------|--------|
| `*TikTok*` | TikTok sometimes appears as OEM-provisioned on retail hardware |
| `*LinkedIn*` | LinkedIn app sometimes bundled via content delivery |

### Cortana status on 24H2

`Microsoft.549981C3F5F10` (Cortana) is **removed by Microsoft from 24H2 clean installs**. The removal code should remain in the list for defensive purposes (upgrade installs from 23H2 may still have it), but it will be a no-op SKIP on fresh 24H2.
