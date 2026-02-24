---
phase: 02-debloating
verified: 2026-02-23T00:00:00Z
status: passed
score: 5/5 success criteria verified
re_verification: false
---

# Phase 2: Debloating Verification Report

**Phase Goal:** All preinstalled bloatware, unwanted system features (Copilot, Widgets, Cortana, Bing), and silent app delivery mechanisms are removed from a fresh install
**Verified:** 2026-02-23
**Status:** PASSED
**Re-verification:** No -- initial verification

---

## Goal Achievement

### Observable Truths (from ROADMAP.md Success Criteria)

| #  | Truth                                                                                                              | Status     | Evidence                                                                                                                 |
|----|-------------------------------------------------------------------------------------------------------------------|------------|--------------------------------------------------------------------------------------------------------------------------|
| 1  | Candy Crush, TikTok, Spotify, Clipchamp, and other preinstalled UWP apps are gone from Start and Apps list       | VERIFIED   | All 42 exact-name apps + 15 wildcard patterns in `config/debloat.json`; `Remove-BloatwareApps` reads and removes them at runtime with deprovisioning |
| 2  | Copilot icon removed from taskbar and does not return after creating a new user profile                           | VERIFIED   | 4-layer removal: both package names uninstalled (AllUsers), deprovisioned, HKLM policy `TurnOffWindowsCopilot=1`, HKCU policy fallback |
| 3  | Widgets panel inaccessible from taskbar and background process not running                                        | VERIFIED   | 5-step removal: package uninstall, deprovision, `AllowNewsAndInterests=0` GP, `TaskbarDa=0`, `Stop-Process Widgets/WidgetService` |
| 4  | Searching from Start menu returns local results only (no Bing web results)                                        | VERIFIED   | HKLM primary `DisableSearchBoxSuggestions=1` at `Policies\Microsoft\Windows\Explorer`, HKCU `BingSearchEnabled=0` secondary, `EnableDynamicContentInWSB=0` tertiary |
| 5  | OneDrive is uninstalled and its Explorer navigation entry is removed                                              | VERIFIED   | winget-first uninstall, `OneDriveSetup.exe /uninstall` fallback, folder cleanup, `IsPinnedToNameSpaceTree=0` nav pane removal |

**Score:** 5/5 truths verified

---

### Required Artifacts

| Artifact              | Expected                                             | Status     | Details                                                                                                                                         |
|-----------------------|-----------------------------------------------------|------------|-------------------------------------------------------------------------------------------------------------------------------------------------|
| `config/debloat.json` | Externalized remove/wildcard/keep lists             | VERIFIED   | EXISTS, SUBSTANTIVE: 42 remove, 15 wildcard, 14 keep; 0 overlaps; ScreenSketch + WindowsCamera in keep only; valid JSON. Commit `a4a78c6`.      |
| `modules/debloat.psm1` | Complete debloat module, exports `Invoke-Debloat` | VERIFIED   | EXISTS, SUBSTANTIVE (364 lines), WIRED: loaded via `config/modules.json` -> `setup.ps1`. Exports only `Invoke-Debloat`. Commits `c4587ec`, `c63e64c`, `b5f1958`. |

---

### Key Link Verification

| From                          | To                       | Via                                          | Status   | Details                                                                                                  |
|-------------------------------|--------------------------|----------------------------------------------|----------|----------------------------------------------------------------------------------------------------------|
| `modules/debloat.psm1`        | `config/debloat.json`    | `Get-DebloatConfig` with `ConvertFrom-Json`  | WIRED    | `Get-DebloatConfig` at line 8 uses `Get-Content ... ConvertFrom-Json`; called at entry of `Remove-BloatwareApps` |
| `modules/debloat.psm1`        | `lib/registry.psm1`      | `Set-RegistryTweak` calls                    | WIRED    | 35 `Set-RegistryTweak` calls across `Disable-SystemFeatures` and `Suppress-Notifications`; registry.psm1 loaded by orchestrator before module import |
| `modules/debloat.psm1`        | HKLM policy keys         | `HKLM:\SOFTWARE\Policies\Microsoft\Windows\*` | WIRED   | Copilot (`WindowsCopilot`), Cortana (`Windows Search`), Bing (`Windows\Explorer`), Widgets (`Dsh`), Store (`WindowsStore`) |
| `modules/debloat.psm1`        | `setup.ps1`              | `config/modules.json` registry entry         | WIRED    | `modules.json` entry: `id=debloat`, `script=modules/debloat.psm1`, `function=Invoke-Debloat`. Orchestrator imports and invokes at runtime. |

---

### Requirements Coverage

| Requirement | Source Plan | Description                                                                    | Status    | Evidence                                                                                        |
|-------------|-------------|--------------------------------------------------------------------------------|-----------|-------------------------------------------------------------------------------------------------|
| DBLT-01     | 02-01       | Removes preinstalled UWP bloatware, prevents reinstall on new profiles         | SATISFIED | 42-entry remove list + 15 wildcards in `config/debloat.json`; deprovisioning + Deprovisioned registry keys in `Remove-BloatwareApps` |
| DBLT-02     | 02-02       | Removes Copilot and blocks re-installation via Windows Update                  | SATISFIED | 4-layer removal: both Copilot package names, deprovision, HKLM `TurnOffWindowsCopilot=1`, HKCU fallback |
| DBLT-03     | 02-02       | Removes Widgets from taskbar and disables background process                   | SATISFIED | 5-step: package removal, deprovision, `AllowNewsAndInterests=0` GP, `TaskbarDa=0`, process kill |
| DBLT-04     | 02-02       | Disables Cortana and removes background processes                              | SATISFIED | Defensive removal (SKIP on fresh 24H2), `AllowCortana=0` HKLM policy, scheduled task disablement |
| DBLT-05     | 02-02       | Disables Bing search in Start menu, keeps search box visible                   | SATISFIED | HKLM `DisableSearchBoxSuggestions=1` (system-wide, durable), HKCU `BingSearchEnabled=0`, `EnableDynamicContentInWSB=0` |
| DBLT-06     | 02-01       | Removes/neuters OneDrive (uninstall + remove Explorer nav entry)               | SATISFIED | winget-first + exe fallback uninstall, folder cleanup, `IsPinnedToNameSpaceTree=0` on OneDrive CLSID |
| NOTF-01     | 02-01       | Disables content delivery, silent app installs, OEM pre-installed apps, tips   | SATISFIED | `ContentDeliveryAllowed=0`, `SilentInstalledAppsEnabled=0`, `OemPreInstalledAppsEnabled=0`, `SoftLandingEnabled=0` in `Suppress-Notifications` |
| NOTF-02     | 02-02       | Disables all SubscribedContent types                                           | SATISFIED | 12 SubscribedContent IDs disabled (310093, 310094, 314563, 338387, 338388, 338389, 338393, 346480, 346481, 353694, 353696, 353698) + `FeatureManagementEnabled=0` |

All 8 requirement IDs from PLAN frontmatter are accounted for. No orphaned requirements detected -- REQUIREMENTS.md traceability table maps DBLT-01 through DBLT-06 and NOTF-01, NOTF-02 to Phase 2 with status "Complete".

---

### Anti-Patterns Found

None. No TODO/FIXME/placeholder comments, no empty return stubs, no stub handlers found in either `config/debloat.json` or `modules/debloat.psm1`.

---

### Human Verification Required

These items require running the module on a live Windows 11 24H2 machine to confirm:

#### 1. UWP Removal End-to-End

**Test:** Run `Invoke-Debloat` on a fresh 24H2 install, then check Start > All Apps and Settings > Apps
**Expected:** Candy Crush, TikTok, Spotify, Clipchamp, Solitaire, News, Teams are absent; Calculator, Photos, Notepad, Terminal, ScreenSketch, Camera are present
**Why human:** AppX removal and deprovisioning require a live Windows environment; new-profile reinstall prevention requires creating a new local account after running

#### 2. Copilot Non-Return on New Profile

**Test:** After `Invoke-Debloat`, create a new local user account, log in, check taskbar and Start
**Expected:** Copilot icon absent from taskbar; no Copilot in Start; does not reinstall via Windows Update
**Why human:** New-profile deprovisioning behavior requires a live environment with admin rights to test the provisioned package state

#### 3. Widgets Background Process

**Test:** After `Invoke-Debloat`, open Task Manager > Details, search for Widgets/WidgetService
**Expected:** No Widgets or WidgetService process running; Widgets button absent from taskbar
**Why human:** Process kill (`Stop-Process`) is a point-in-time action; requires live verification that the package is gone so it doesn't restart on next login

#### 4. Bing Search Local-Only

**Test:** After `Invoke-Debloat`, open Start, type a search query that would normally show web suggestions (e.g., "best pizza")
**Expected:** Only local results (files, apps, settings) -- no web/Bing results panel
**Why human:** Start menu search behavior is UI-driven and depends on registry policy taking effect (may require a sign-out/sign-in to apply HKCU changes)

#### 5. OneDrive Explorer Nav Pane

**Test:** After `Invoke-Debloat`, open File Explorer, check the left navigation pane
**Expected:** OneDrive entry absent from nav pane; no OneDrive process in Task Manager
**Why human:** Navigation pane changes require Explorer restart or re-login to render; `IsPinnedToNameSpaceTree=0` takes effect after shell refresh

---

## Gaps Summary

No gaps. All automated checks passed. The phase goal is fully implemented in code:

- `config/debloat.json` contains the complete 24H2-audited app lists (42 exact, 15 wildcard, 14 keep) with no overlaps and correct keep-list membership for ScreenSketch and WindowsCamera.
- `modules/debloat.psm1` is config-driven (reads from `config/debloat.json` at runtime), implements keep-list safety validation before every removal loop, and creates defensive Deprovisioned registry keys.
- All 8 requirement IDs (DBLT-01 through DBLT-06, NOTF-01, NOTF-02) are implemented with substantive code, not stubs.
- The module is properly wired into the orchestrator via `config/modules.json` and exports only `Invoke-Debloat`.
- 4 git commits exist and match the expected files (a4a78c6, c4587ec, c63e64c, b5f1958).
- No anti-patterns, TODOs, placeholders, or stub return patterns found.

Human verification is recommended for 5 live-machine behavioral tests listed above, but these are confirmation tests -- the implementation evidence is complete.

---

_Verified: 2026-02-23_
_Verifier: Claude (gsd-verifier)_
