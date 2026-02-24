# Phase 2: Debloating — Context

## Phase Goal (from ROADMAP.md)

All preinstalled bloatware, unwanted system features (Copilot, Widgets, Cortana, Bing), and silent app delivery mechanisms are removed from a fresh install.

## Starting Point

`modules/debloat.psm1` already exists from the Phase 1 hardening split with 276 lines of working code. It contains:
- `Remove-BloatwareApps` — ~40 exact-name removals + wildcard patterns, with deprovisioning
- `Remove-OneDrive` — winget uninstall with exe fallback, folder cleanup, Explorer nav pane removal
- `Disable-CortanaAndSearch` — registry policies for Cortana, Bing, Copilot
- `Suppress-Notifications` — ContentDeliveryManager tweaks, Start menu recommendations

This phase extends and hardens that code to fully meet the 8 requirements (DBLT-01 through DBLT-06, NOTF-01, NOTF-02).

## Decisions

### 1. Bloatware App List Audit

**Keep list (explicitly preserved):**
- Microsoft.WindowsStore (and Store.Purchases licensing component)
- Microsoft.WindowsCalculator
- Microsoft.Windows.Photos
- Microsoft.WindowsNotepad
- Microsoft.WindowsTerminal — essential for PowerShell/WSL
- Microsoft.ScreenSketch (Snipping Tool) — useful for screenshots
- Microsoft.WindowsCamera — occasionally useful
- Microsoft.HEIFImageExtension, VP9VideoExtensions, WebpImageExtension — media codecs needed for photography workflow

**Confirmed removals (already in list):**
- Microsoft.GamingServices — user doesn't use Game Pass or MS Store games (Steam/Battle.net/Epic only)
- Microsoft.MicrosoftStickyNotes — never used
- Microsoft.WindowsMaps — uses Google Maps in browser
- Microsoft.WindowsFeedbackHub — never reports bugs to Microsoft
- Microsoft.YourPhone (Phone Link) — pure bloat
- All Xbox-related packages (user uses ShadowPlay/RTSS, not Xbox Game Bar)

**New apps to audit:** Research phase should audit a fresh 24H2 install's provisioned app list for newer bloat (Teams free, Clipchamp, Todos, Dev Home, LinkedIn, etc.) and recommend additions. User will review the research output before planning locks the final list.

**Adobe wildcard (*AdobeSystemsIncorporated*):** Research should determine whether Adobe CC uses any UWP components. If not, keep the wildcard. If it does, narrow it.

### 2. Widgets and Copilot Depth

**Widgets: Full removal.**
- Uninstall the Widgets UWP package (MicrosoftWindows.Client.WebExperience)
- Disable via Group Policy
- Kill the background process (Widgets.exe / WidgetService)
- Must meet success criteria: "Widgets panel is inaccessible from the taskbar and its background process is not running"

**Copilot: Research current 24H2 methods.**
- Windows 11 24H2 changed Copilot from system-integrated sidebar to regular app (Microsoft.Copilot)
- Current code uses old `TurnOffWindowsCopilot` policy key which may not be sufficient
- Research must determine the correct 24H2 approach for: removing, blocking taskbar icon, preventing reinstall via Windows Update
- User will review research before planning

**Cortana: Package removal + policy + service/task cleanup.**
- Cortana is dead on 24H2 but leftover scheduled tasks and services may exist
- Remove Cortana UWP package, disable AllowCortana policy, AND clean up any leftover scheduled tasks/services

**Bing search: Claude decides.**
- Current 3 registry keys work, but research should determine if Group Policy approach is more resilient on 24H2
- Claude picks the most durable approach

### 3. Silent Reinstall Prevention

**Approach: Research best practices.**
- Research should determine current community consensus on what actually works on 24H2 to prevent:
  - Provisioned packages restoring on feature updates
  - Store auto-installs of suggested apps
  - ContentDeliveryManager re-activating after major updates
- User will review research output

**Suggestions/tips/ads: Claude decides.**
- Eliminate anything that feels like advertising
- Keep genuinely useful notifications
- Disable Windows "Suggested" section in Settings, tips in Action Center, "Get even more out of Windows" prompts

**Microsoft Store auto-updates: Disable entirely.**
- User wants full control — nothing updates without manually triggering it in the Store
- This is a deliberate choice for a power user who wants to control what changes on the system

### 4. Keep List and Config Architecture

**Config file approach for both lists.**
- Create `config/debloat.json` with:
  - `remove` array — apps to remove (exact names)
  - `remove_wildcards` array — wildcard patterns for OEM bloat
  - `keep` array — apps to explicitly protect (safety check before removal)
- Both the removal list AND keep list live in config, not hardcoded in the .psm1
- Easy to edit per-machine without modifying PowerShell code
- Module reads config at runtime and validates keep list against removal list (warn if overlap)

## Research Directives

The following must be investigated during the research phase:

1. **Fresh 24H2 provisioned app audit** — What UWP apps ship on a clean Windows 11 24H2 install? Which are new since the windows-dev-setup list was written? Recommend additions to the removal list.
2. **Copilot removal on 24H2** — How has Copilot delivery changed? What registry keys, policies, and package removals are needed? Does the old `TurnOffWindowsCopilot` policy still work?
3. **Widgets full removal** — What is the correct package name on 24H2? Does uninstalling break anything? What Group Policy path disables it?
4. **Silent reinstall prevention** — What is the current community consensus (Chris Titus WinUtil, O&O ShutUp10, Sophia Script, etc.) on preventing app re-bloating on 24H2? What actually works?
5. **Adobe UWP components** — Does Adobe Creative Cloud use any UWP packages? Is the `*AdobeSystemsIncorporated*` wildcard safe?
6. **Bing search resilience** — Registry keys vs Group Policy for disabling Bing web results. Which is more durable on 24H2?

## Deferred Ideas

None — all discussion stayed within Phase 2 scope.

## Out of Scope for Phase 2

- Privacy/telemetry settings (Phase 3)
- UI tweaks, Explorer, taskbar, Edge (Phase 4)
- Post-update remediation (Phase 9 — handles anything that comes back)
- Dev environment setup (separate repo)
