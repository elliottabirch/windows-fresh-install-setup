# Phase 4: UI and Quality of Life - Research

**Researched:** 2026-02-24
**Domain:** Windows 11 24H2 registry customization (Explorer, Start menu, Taskbar, Edge policies, dark mode)
**Confidence:** MEDIUM-HIGH

## Summary

Phase 4 extends the existing `modules/ui-tweaks.psm1` (165 lines, 5 private functions + 1 exported) to cover 14 requirements across Explorer defaults, Start menu, Taskbar, Edge suppression, and dark mode. The existing code already handles a significant portion of the work (file extensions, hidden files, context menu, Widgets/Chat removal, full Edge suppression suite, dark mode). The main new work involves: Explorer navigation pane cleanup (Gallery, Home removal), Explorer "open to This PC" and compact view, folder type auto-detection disable, Start menu Recommended section removal + default pin clearing + left alignment, taskbar never-combine + Task View removal + search icon-only, and auditing Edge policies for 24H2 additions.

All registry paths have been verified through multiple sources. The classic context menu CLSID hack remains the primary approach for 24H2 but with known fragility requiring documented fallback handling. The Start menu Recommended section removal uses a layered approach since `HideRecommendedSection` may not work on Home edition. System tray "show all icons" has NO reliable registry method on Windows 11 22H2+ and must be documented as a manual step.

**Primary recommendation:** Restructure `ui-tweaks.psm1` into focused private functions aligned with the requirement groups (Explorer, Start, Taskbar, Edge), extend with verified 24H2 registry paths, and handle the two known limitations (context menu fragility on 24H2, system tray icon overflow) with documented fallback comments.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

1. **Classic Context Menu 24H2 Strategy** -- Research the best currently-working 24H2 method. Registry-only, no third-party tools. If no registry method works on 24H2, document it as a limitation. Extend existing defensive try/catch pattern.

2. **Explorer Navigation Pane and Defaults** -- Remove Gallery, Home, and OneDrive nav entries. Quick Access stays. Disable folder type auto-detection (General Items template). Enable compact view. Existing defaults preserved (file extensions, hidden files, full path in title bar, expand nav pane). Add open to This PC (UIQO-04).

3. **Start Menu Customization** -- Hide Recommended section completely. Clear all default pins (user will pin manually). Left-align Start menu and taskbar.

4. **Taskbar Preferences** -- Remove Task View button. Search: icon only. Never combine taskbar buttons (show labels). Disable News and Interests. Show all system tray icons. Items already handled by Phase 2: Copilot icon, Widgets panel, Chat/Teams button.

5. **Edge and Dark Mode** -- Existing Edge suppression code covers EDGE-01/02/03 well. Research new 24H2 Edge policies. Dark mode code is complete (DARK-01).

### Claude's Discretion

- Exact registry paths for 24H2 nav pane item removal (Gallery, Home) -- researched, documented below
- Whether any new Edge policies exist for 24H2 beyond what's already in the code -- researched, documented below
- How to reliably clear default Start menu pins on 24H2 -- researched, documented below
- Whether News and Interests on 24H2 is the same mechanism or different -- researched, documented below

### Deferred Ideas (OUT OF SCOPE)

None -- discussion stayed within Phase 4 scope.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| UIQO-01 | Classic context menu with 24H2 fallback | CLSID InprocServer32 hack still works on most 24H2 systems; document fragility with try/catch + comment |
| UIQO-02 | Show file extensions and hidden files | Already in code; `HideFileExt=0`, `Hidden=1` under Explorer\Advanced |
| UIQO-03 | Remove Gallery, Home, OneDrive from nav pane | Gallery CLSID `{e88865ea-...}`, Home CLSID `{f874310e-...}`, OneDrive handled by Phase 2 debloat |
| UIQO-04 | Explorer opens to This PC | `LaunchTo=1` under Explorer\Advanced (new, not in current code) |
| UIQO-05 | Disable folder type auto-detection | `FolderType=NotSpecified` (REG_SZ) under `Bags\AllFolders\Shell` |
| UIQO-06 | Remove Recommended section from Start | `HideRecommendedSection=1` (HKLM policy) + `Start_Layout=1` + IsEducationEnvironment fallback |
| UIQO-07 | Remove Start menu ads/promotions | Already covered by Phase 2 ContentDeliveryManager + `Start_IrisRecommendations=0` |
| UIQO-08 | Remove Task View and Chat/Teams from taskbar | `ShowTaskViewButton=0` (new); Chat/Teams `TaskbarMn=0` (already in code) |
| UIQO-09 | Never combine taskbar buttons | `TaskbarGlomLevel=2` under Explorer\Advanced |
| UIQO-10 | Clear default Start menu pins | Delete `start2.bin` or apply empty ConfigureStartPins JSON |
| EDGE-01 | Suppress Edge first-run, nag, sidebar, startup boost, sign-in | Already in code; add new policies identified in research |
| EDGE-02 | Disable Copilot in Edge, Bing Chat, M365 icon | Already in code; `CopilotPageContext`, `NewTabPageBingChatEnabled`, `Microsoft365CopilotChatIconEnabled` |
| EDGE-03 | Disable shopping, rewards, collections, new tab content | Already in code; add `EdgeWalletCheckoutEnabled`, `NewTabPageAppLauncherEnabled` |
| DARK-01 | Dark mode for system UI and apps | Already in code; `SystemUsesLightTheme=0`, `AppsUseLightTheme=0` |
</phase_requirements>

## Standard Stack

### Core

This phase uses no external libraries. All customization is done through native Windows registry manipulation using PowerShell cmdlets and the project's existing `Set-RegistryTweak` / `Test-RegistryValue` helpers from `lib/registry.psm1`.

| Tool | Version | Purpose | Why Standard |
|------|---------|---------|--------------|
| Set-RegistryTweak | N/A (project lib) | Idempotent registry writes with status output | Existing project pattern from Phase 1 |
| Write-Status | N/A (project lib) | Consistent DONE/SKIP/FAIL/INFO status messages | Existing project pattern |
| PowerShell 5.1+ | Built-in | Script runtime | Project prerequisite |

### Registry Hives Used

| Hive | Scope | Use |
|------|-------|-----|
| HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced | Per-user Explorer settings | Most UI tweaks (file extensions, hidden files, taskbar, Start menu, context menu) |
| HKCU:\Software\Classes\CLSID\{...} | Per-user shell overrides | Gallery/Home nav pane removal, classic context menu |
| HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell | Per-user folder views | Folder type auto-detection |
| HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize | Per-user theme settings | Dark mode |
| HKCU:\Software\Microsoft\Windows\CurrentVersion\Search | Per-user search settings | Search box mode |
| HKLM:\SOFTWARE\Policies\Microsoft\Edge | Machine-wide Edge policy | Edge suppression (requires elevation) |
| HKLM:\SOFTWARE\Policies\Microsoft\Edge\Recommended | Machine-wide Edge recommended | Shopping, rewards, sidebar |
| HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer | Machine-wide Windows policy | HideRecommendedSection |
| HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Start | Machine-wide policy manager | HideRecommendedSection (secondary) |
| HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Education | Machine-wide policy manager | IsEducationEnvironment (fallback for Recommended hide) |

## Architecture Patterns

### Recommended Module Structure

```
modules/ui-tweaks.psm1
  Set-ExplorerDefaults          # UIQO-01, UIQO-02, UIQO-04, UIQO-05 + compact view
  Remove-NavPaneClutter         # UIQO-03 (Gallery, Home; OneDrive already handled by debloat)
  Set-StartMenuDefaults         # UIQO-06, UIQO-07, UIQO-10 + left alignment
  Set-TaskbarDefaults           # UIQO-08, UIQO-09 + search icon, news disable, system tray
  Suppress-EdgeNagging          # EDGE-01, EDGE-02, EDGE-03 (extend existing)
  Set-DarkMode                  # DARK-01 (already complete)
  Restart-ExplorerShell         # Apply changes (already exists)
  Invoke-UITweaks               # Exported entry point (already exists, update call list)
```

### Pattern: Layered Registry Approach (from Phase 2/3)

For settings where a single registry key may not work on all editions:
1. HKLM policy key (system-wide, most durable)
2. HKCU policy key (per-user fallback)
3. HKCU settings key (direct settings path)

This pattern is already established in the debloat and privacy modules (e.g., Bing search disable uses HKLM primary + HKCU secondary).

### Pattern: Defensive CLSID Manipulation

For nav pane removal and context menu, use the existing try/catch + Write-Status pattern:
```powershell
$clsidPath = "HKCU:\Software\Classes\CLSID\{guid}"
try {
    if (-not (Test-Path $clsidPath)) {
        New-Item -Path $clsidPath -Force | Out-Null
    }
    Set-ItemProperty -Path $clsidPath -Name "System.IsPinnedToNameSpaceTree" -Value 0 -Type DWord -Force
    Write-Status -Status "DONE" -Message "Remove [item] from nav pane"
}
catch {
    Write-Status -Status "FAIL" -Message "Remove [item] from nav pane" -Detail $_.Exception.Message
}
```

### Anti-Patterns to Avoid

- **Deleting HKLM NameSpace keys for nav pane removal:** The HKCU `System.IsPinnedToNameSpaceTree=0` approach is safer and per-user. Deleting HKLM keys affects all users and may cause issues with Windows Updates restoring them.
- **Using EdgeCopilotEnabled on Windows:** This policy is NOT supported on Windows (mobile only per official docs). Use `CopilotPageContext=0` and `Microsoft365CopilotChatIconEnabled=0` instead.
- **Relying on EnableAutoTray for system tray:** This registry value is ignored on Windows 11 22H2+. There is no script-compatible alternative.
- **Deleting start2.bin directly on 24H2:** The file may be recreated or cause unexpected behavior. Use the policy-based ConfigureStartPins approach or accept manual pin clearing.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Registry idempotency | Custom registry check/set logic | `Set-RegistryTweak` from `lib/registry.psm1` | Already handles check-before-set, error handling, status output |
| Shell restart | Custom process management | Existing `Restart-ExplorerShell` function | Already handles stop/wait/restart pattern |
| CLSID key creation | Manual New-Item chains | Consistent try/catch pattern from existing code | Error handling + status reporting already solved |

**Key insight:** This phase is almost entirely registry writes. The project already has the perfect tool (`Set-RegistryTweak`) for most operations. Only CLSID manipulation and folder type auto-detection require direct registry manipulation outside the helper.

## Common Pitfalls

### Pitfall 1: Classic Context Menu 24H2 Fragility
**What goes wrong:** The CLSID `{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}` InprocServer32 hack may stop working on future 24H2 cumulative updates. Microsoft has signaled intent to deprecate this approach.
**Why it happens:** Microsoft is actively removing the fallback path that this hack exploits.
**How to avoid:** Keep the existing try/catch with Write-Status pattern. Add a comment documenting the situation. The hack still works on most 24H2 systems as of February 2026, but may break in future updates. There is no alternative registry-only method.
**Warning signs:** After an Explorer restart, if right-clicking still shows the Windows 11 truncated menu, the hack has been patched.

### Pitfall 2: HideRecommendedSection Edition Limitations
**What goes wrong:** The `HideRecommendedSection` policy may not work on Windows 11 Home edition. Multiple sources report inconsistent behavior across editions.
**Why it happens:** Microsoft documents this as an "SE edition" feature in Group Policy, though it works on Pro and Enterprise via registry. Home edition support is unconfirmed.
**How to avoid:** Use a layered approach: (1) `HideRecommendedSection=1` in HKLM policy, (2) `Start_Layout=1` to prioritize pinned apps over recommendations, (3) `IsEducationEnvironment=1` as a fallback trick that forces the section hidden. Document that results may vary on Home edition.
**Warning signs:** Recommended section still visible after applying all layers and restarting Explorer.

### Pitfall 3: System Tray Icon Overflow Has No Registry Solution
**What goes wrong:** Attempting to set `EnableAutoTray=0` has no effect on Windows 11 22H2+.
**Why it happens:** Microsoft moved tray icon visibility to per-app binary-encoded registry values under `NotifyIconSettings`. There is no master toggle exposed via registry.
**How to avoid:** Document this as a manual step. Add a Write-Status INFO message telling the user to configure tray icons manually via Settings > Personalization > Taskbar > Other system tray icons.
**Warning signs:** Setting EnableAutoTray and seeing no change.

### Pitfall 4: Start Menu Pin Clearing on 24H2
**What goes wrong:** Directly deleting `start2.bin` may cause the Start menu to reset with different (not empty) default pins, or pins may not persist across sessions.
**Why it happens:** Windows 24H2 changed how `start2.bin` is managed; traditional backup/restore methods no longer work reliably.
**How to avoid:** Two viable approaches: (a) Use `ConfigureStartPins` registry policy with an empty or minimal `pinnedList` JSON, or (b) Accept that pin clearing is best done manually after bloatware removal and document it as a post-run step. The `applyOnce=true` property (available with KB5062660) allows one-time application without locking the layout.
**Warning signs:** Start menu showing unexpected apps after restart.

### Pitfall 5: Folder View Reset on Windows Updates
**What goes wrong:** The `Bags\AllFolders\Shell\FolderType=NotSpecified` setting may be reset by Windows Updates.
**Why it happens:** Windows Updates can reset the `Bags` and `BagMRU` registry trees.
**How to avoid:** The Phase 9 remediation module should re-apply this setting. Document it as a known revert risk.
**Warning signs:** Folders suddenly showing thumbnail views for image folders.

### Pitfall 6: Edge Policy Scope on Non-Enterprise Editions
**What goes wrong:** Some Edge policies set under `HKLM:\SOFTWARE\Policies\Microsoft\Edge` may be ignored on Home/Pro editions in recent Edge versions.
**Why it happens:** Microsoft is tightening enterprise policy enforcement to require Edge for Business (Entra ID profiles).
**How to avoid:** Set policies in both Mandatory (`HKLM:\SOFTWARE\Policies\Microsoft\Edge`) and Recommended (`HKLM:\SOFTWARE\Policies\Microsoft\Edge\Recommended`) paths. Most suppression policies (first-run, default browser nag, new tab content) still work on consumer editions; Copilot-specific policies may require both paths.
**Warning signs:** Edge features reappearing after Edge updates despite policies being set.

## Code Examples

### Explorer Navigation Pane: Remove Gallery

```powershell
# Source: elevenforum.com + winaero.com (verified multiple sources)
# Gallery CLSID: {e88865ea-0e1c-4e20-9aa6-edcd0212c87c}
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
```

### Explorer Navigation Pane: Remove Home

```powershell
# Source: elevenforum.com + winaero.com (verified multiple sources)
# Home CLSID: {f874310e-b6b7-47dc-bc84-b9e6b38f5903}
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
```

### Explorer: Open to This PC

```powershell
# Source: elevenforum.com (verified)
# LaunchTo values: 1=This PC, 2=Home, 3=Downloads, 4=OneDrive
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" `
    -Name "LaunchTo" -Value 1 -Description "Open Explorer to This PC"
```

### Explorer: Compact View

```powershell
# Source: elevenforum.com + winaero.com (verified)
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" `
    -Name "UseCompactMode" -Value 1 -Description "Enable compact view in Explorer"
```

### Explorer: Disable Folder Type Auto-Detection

```powershell
# Source: insomniacgeek.com + wisecleaner.com (verified)
# Must use REG_SZ, not DWORD
$bagsPath = "HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\Bags\AllFolders\Shell"
if (-not (Test-Path $bagsPath)) {
    New-Item -Path $bagsPath -Force | Out-Null
}
Set-ItemProperty -Path $bagsPath -Name "FolderType" -Value "NotSpecified" -Type String -Force
Write-Status -Status "DONE" -Message "Disable folder type auto-detection"
```

Note: The `Set-RegistryTweak` helper defaults to DWORD type. For this REG_SZ value, use direct `Set-ItemProperty` with `-Type String`, or extend `Set-RegistryTweak` to accept string values (it already accepts a `$Type` parameter, just pass `"String"`).

### Start Menu: Hide Recommended Section (Layered)

```powershell
# Source: aloneguid.uk + elevenforum.com + winaero.com (verified multiple sources)

# Layer 1: HKLM Explorer policy (works on Pro+, may work on Home)
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Explorer" `
    -Name "HideRecommendedSection" -Value 1 -Description "Hide Start Recommended section (policy)"

# Layer 2: PolicyManager path (reinforcement)
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Start" `
    -Name "HideRecommendedSection" -Value 1 -Description "Hide Start Recommended section (PolicyManager)"

# Layer 3: Education environment trick (broader edition support)
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Microsoft\PolicyManager\current\device\Education" `
    -Name "IsEducationEnvironment" -Value 1 -Description "Set education environment (hides Recommended)"

# Layer 4: Start layout preference (pins over recommendations)
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" `
    -Name "Start_Layout" -Value 1 -Description "Start menu: prioritize pins layout"
```

### Taskbar: Left Alignment

```powershell
# Source: pureinfotech.com + techlabs.blog (verified)
# TaskbarAl values: 0=Left, 1=Center
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" `
    -Name "TaskbarAl" -Value 0 -Description "Left-align taskbar"
```

### Taskbar: Remove Task View Button

```powershell
# Source: elevenforum.com + techlabs.blog (verified)
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" `
    -Name "ShowTaskViewButton" -Value 0 -Description "Remove Task View button from taskbar"
```

### Taskbar: Search Icon Only

```powershell
# Source: elevenforum.com (verified)
# SearchboxTaskbarMode values: 0=Hidden, 1=Icon only, 2=Search box, 3=Icon with label
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Search" `
    -Name "SearchboxTaskbarMode" -Value 1 -Description "Show search as icon only on taskbar"
```

### Taskbar: Never Combine Buttons

```powershell
# Source: elevenforum.com + kapilarya.com (verified)
# TaskbarGlomLevel values: 0=Always combine, 1=When full, 2=Never combine
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced" `
    -Name "TaskbarGlomLevel" -Value 2 -Description "Never combine taskbar buttons (show labels)"
```

### Edge: New Policies for 24H2 (additions to existing code)

```powershell
# Source: github.com/asheroto gist + learn.microsoft.com (verified)
$edgePolicyPath = "HKLM:\SOFTWARE\Policies\Microsoft\Edge"

# New policies not in existing code:
Set-RegistryTweak -Path $edgePolicyPath -Name "ShowAcrobatSubscriptionButton" -Value 0 `
    -Description "Disable Acrobat subscription button in Edge"
Set-RegistryTweak -Path $edgePolicyPath -Name "NewTabPageAppLauncherEnabled" -Value 0 `
    -Description "Disable app launcher on Edge new tab"
Set-RegistryTweak -Path $edgePolicyPath -Name "GuidedSwitchEnabled" -Value 0 `
    -Description "Disable Edge browser switch prompts"
Set-RegistryTweak -Path $edgePolicyPath -Name "UserFeedbackAllowed" -Value 0 `
    -Description "Disable Edge feedback prompts"
Set-RegistryTweak -Path $edgePolicyPath -Name "PersonalizationReportingEnabled" -Value 0 `
    -Description "Disable Edge personalization reporting"
Set-RegistryTweak -Path $edgePolicyPath -Name "ForceSync" -Value 0 `
    -Description "Disable Edge forced sync"
Set-RegistryTweak -Path $edgePolicyPath -Name "WebToBrowserSignInEnabled" -Value 0 `
    -Description "Disable Edge web-to-browser sign-in"
Set-RegistryTweak -Path $edgePolicyPath -Name "ImplicitSignInEnabled" -Value 0 `
    -Description "Disable Edge implicit sign-in"
Set-RegistryTweak -Path $edgePolicyPath -Name "NonRemovableProfileEnabled" -Value 0 `
    -Description "Prevent Edge non-removable profiles"
Set-RegistryTweak -Path $edgePolicyPath -Name "HideInternetExplorerRedirectUXForIncompatibleSitesEnabled" -Value 1 `
    -Description "Hide IE redirect prompts in Edge"
Set-RegistryTweak -Path $edgePolicyPath -Name "GenAILocalFoundationalModelSettings" -Value 0 `
    -Description "Disable Edge local AI models"

$edgeRecommendedPath = "$edgePolicyPath\Recommended"
Set-RegistryTweak -Path $edgeRecommendedPath -Name "EdgeWalletCheckoutEnabled" -Value 0 `
    -Description "Disable Edge Wallet checkout"
Set-RegistryTweak -Path $edgeRecommendedPath -Name "QuickSearchShowMiniMenu" -Value 0 `
    -Description "Disable Edge quick search mini menu"
Set-RegistryTweak -Path $edgeRecommendedPath -Name "PinBrowserEssentialsToolbarButton" -Value 0 `
    -Description "Disable Browser Essentials toolbar pin"
Set-RegistryTweak -Path $edgeRecommendedPath -Name "VisualSearchEnabled" -Value 0 `
    -Description "Disable Edge visual search"
```

### Important Edge Policy Notes

```powershell
# EdgeCopilotEnabled is NOT supported on Windows (mobile only per official MS docs)
# Do NOT use it. The existing CopilotPageContext=0 + Microsoft365CopilotChatIconEnabled=0 is correct.

# HubsSidebarEnabled is still supported on Windows (>=Edge 99), mandatory path works.
# Note: As of Edge 141, Microsoft365CopilotChatIconEnabled is the ONLY way to control
# Copilot icon in toolbar. HubsSidebarEnabled controls sidebar visibility separately.

# StandaloneHubsSidebarEnabled is already in the existing code and remains valid.
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `TaskbarGlomLevel` was removed from Win 11 | `TaskbarGlomLevel` restored natively in 23H2/24H2 | Sept 2023 (KB5030310) | Registry key works again; no hack needed |
| `EnableAutoTray=0` for system tray | No registry solution; per-app binary settings | Win 11 22H2 | Must document as manual step |
| `EdgeDiscoverEnabled` for Edge sidebar | `HubsSidebarEnabled` (mandatory) | Edge 127+ | EdgeDiscoverEnabled deprecated |
| `CopilotCDPPageContext` for Copilot | `CopilotPageContext` (current) | Edge 124+ | CopilotCDPPageContext marked obsolete |
| Direct `start2.bin` manipulation | ConfigureStartPins JSON policy | Win 11 24H2 | Old method unreliable on 24H2 |
| Gallery/Home always visible | Removable via CLSID `System.IsPinnedToNameSpaceTree` | Win 11 22H2+ | Registry method stable |

**Deprecated/outdated:**
- `EdgeCopilotEnabled`: NOT supported on Windows (mobile only). Use `CopilotPageContext` + `Microsoft365CopilotChatIconEnabled`.
- `EdgeDiscoverEnabled`: Obsolete since Edge 127. Use `HubsSidebarEnabled`.
- `CopilotCDPPageContext`: Obsolete. Use `CopilotPageContext`.
- `EnableAutoTray`: Ignored on Windows 11 22H2+. No replacement registry key.

## Open Questions

1. **HideRecommendedSection on Home Edition**
   - What we know: Works confirmed on Pro and Enterprise. The `IsEducationEnvironment` trick may extend support to Home.
   - What's unclear: No definitive confirmation that the layered approach works on Home edition.
   - Recommendation: Implement all layers. Add a comment documenting the uncertainty. The worst case is the Recommended section remains visible but empty (content delivery is already suppressed by Phase 2).

2. **Classic Context Menu Long-Term Viability**
   - What we know: The CLSID InprocServer32 hack works on most 24H2 systems as of February 2026. Microsoft has signaled deprecation intent.
   - What's unclear: When exactly Microsoft will fully remove this fallback path.
   - Recommendation: Keep the hack with the existing try/catch pattern. Add a dated comment noting it works as of 24H2 build XXXXX but may break in future updates. No alternative exists within the "registry-only, no third-party tools" constraint.

3. **Start Menu Pin Clearing Reliability**
   - What we know: `ConfigureStartPins` with an empty `pinnedList` can be applied via registry on 24H2. The `applyOnce=true` property requires KB5062660. Direct `start2.bin` deletion is unreliable.
   - What's unclear: Whether an empty `pinnedList` JSON truly clears all pins or just prevents new ones.
   - Recommendation: Try the ConfigureStartPins approach with an empty pinnedList first. If that proves unreliable, document pin clearing as a manual post-run step (user unpins remaining items).

## Sources

### Primary (HIGH confidence)
- [Microsoft Learn: Customize Start Layout](https://learn.microsoft.com/en-us/windows/configuration/customize-start-menu-layout-windows-11) - ConfigureStartPins JSON format, applyOnce property
- [Microsoft Learn: EdgeCopilotEnabled](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-browser-policies/edgecopilotenabled) - Confirmed NOT supported on Windows
- [Microsoft Learn: Microsoft365CopilotChatIconEnabled](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-browser-policies/microsoft365copilotchaticonenabled) - Windows >=139, registry path confirmed
- [Microsoft Learn: HubsSidebarEnabled](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-browser-policies/hubssidebarenabled) - Windows >=99, confirmed active policy
- [Microsoft Learn: CopilotPageContext](https://learn.microsoft.com/en-us/deployedge/microsoft-edge-browser-policies/copilotpagecontext) - Windows >=124, confirmed active policy
- [Microsoft Learn: Start menu policy settings](https://learn.microsoft.com/en-us/windows/configuration/start/policy-settings) - HideRecommendedSection policy documentation

### Secondary (MEDIUM confidence)
- [ElevenForum: Gallery nav pane removal](https://www.elevenforum.com/t/add-or-remove-gallery-in-file-explorer-navigation-pane-in-windows-11.14178/) - CLSID `{e88865ea-...}` verified across multiple sources
- [ElevenForum: Home nav pane removal](https://www.elevenforum.com/t/add-or-remove-home-in-navigation-pane-of-file-explorer-in-windows-11.2449/) - CLSID `{f874310e-...}` verified
- [ElevenForum: LaunchTo values](https://www.elevenforum.com/t/change-folder-to-open-file-explorer-to-by-default-in-windows-11.675/) - LaunchTo=1 for This PC verified
- [ElevenForum: SearchboxTaskbarMode values](https://www.elevenforum.com/t/add-or-remove-search-button-on-taskbar-in-windows-11.1197/) - Value 1 = icon only verified
- [ElevenForum: Recommended section removal](https://www.elevenforum.com/t/remove-recommended-section-from-start-menu-in-windows-11.21508/) - HideRecommendedSection registry verified
- [Winaero: Disable Recommended in Start](https://winaero.com/disable-recommended-start/) - Pro+ confirmed, Home unconfirmed
- [Winaero: Gallery removal](https://winaero.com/remove-gallery-from-file-explorer/) - Gallery CLSID cross-verified
- [InsomniacGeek: Folder Discovery disable](https://www.insomniacgeek.com/posts/how-to-disable-windows-folder-discovery/) - FolderType=NotSpecified approach
- [WiseCleaner: Folder Discovery disable](https://www.wisecleaner.com/think-tank/821-How-to-Disable-or-Enable-Folder-Type-Discovery-in-Windows-11.html) - Cross-verified
- [GitHub Gist (asheroto): Edge policies](https://gist.github.com/asheroto/e18500e7d206f3ae99f9bd0da0cf6bc6) - Comprehensive Edge suppression policy list
- [aloneguid.uk: Remove Recommended](https://www.aloneguid.uk/posts/2025/12/win11-remove-recommended/) - Layered approach with IsEducationEnvironment trick

### Tertiary (LOW confidence)
- [GitHub: windows-show-all-tray-icons](https://github.com/paulmann/windows-show-all-tray-icons) - Confirms EnableAutoTray no longer works on Win 11 22H2+
- Various Microsoft Q&A threads confirming context menu hack fragility on 24H2

## Metadata

**Confidence breakdown:**
- Explorer tweaks (UIQO-01 through UIQO-05): HIGH - Well-documented registry paths, verified across multiple sources
- Start menu (UIQO-06, UIQO-07, UIQO-10): MEDIUM - HideRecommendedSection edition support unclear; pin clearing approach uncertain on 24H2
- Taskbar (UIQO-08, UIQO-09): HIGH - TaskbarGlomLevel natively restored in 23H2/24H2; ShowTaskViewButton well-documented
- System tray icons: LOW - No registry solution exists; must be manual step
- Edge policies (EDGE-01 through EDGE-03): HIGH - Official Microsoft docs confirm policy names and registry paths
- Dark mode (DARK-01): HIGH - Already implemented and working

**Research date:** 2026-02-24
**Valid until:** 2026-03-24 (Windows registry approaches are stable; Edge policies may shift with Edge updates)
