---
phase: 03-privacy-and-telemetry
verified: 2026-02-23T00:00:00Z
status: passed
score: 5/5 must-haves verified
re_verification: false
---

# Phase 3: Privacy and Telemetry Verification Report

**Phase Goal:** Windows telemetry, tracking, and advertising features are disabled to the minimum functional level
**Verified:** 2026-02-23
**Status:** PASSED
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| #  | Truth                                                                                                                   | Status     | Evidence                                                                                       |
|----|-------------------------------------------------------------------------------------------------------------------------|------------|-----------------------------------------------------------------------------------------------|
| 1  | Windows diagnostic data is set to the minimum level and the DiagTrack service is stopped and disabled                  | VERIFIED   | AllowTelemetry=1, MaxTelemetryAllowed=1 at HKLM DataCollection. DiagTrack, dmwappushservice, WerSvc all in service disable loop with Stop-Service + Set-Service Disabled |
| 2  | Settings > Privacy shows Advertising ID, Activity History, and Tailored Experiences all toggled off                    | VERIFIED   | DisabledByGroupPolicy=1, EnableActivityFeed/PublishUserActivities/UploadUserActivities=0, TailoredExperiencesWithDiagnosticDataEnabled=0 + DisableTailoredExperiencesWithDiagnosticData=1 |
| 3  | Lock screen shows a plain wallpaper with no Spotlight images, tips, or suggestions                                     | VERIFIED   | RotatingLockScreenEnabled=0, RotatingLockScreenOverlayEnabled=0, SubscribedContent-338387Enabled=0, DisableSpotlightCollectionOnDesktop=1 via ContentDeliveryManager (Home/Pro compatible, not Enterprise-only policy) |
| 4  | Telemetry scheduled tasks (Consolidator, UsbCeip, DmClient, XblGameSaveTask) are disabled in Task Scheduler           | VERIFIED   | All 10 tasks in Disable-TelemetryTasks: Consolidator, UsbCeip, KernelCeipTask, DmClient, DmClientOnScenarioDownload, XblGameSaveTask, DiskDiagnosticDataCollector, QueueReporting, MapsToastTask, MapsUpdateTask. Uses Disable-ScheduledTask only — Unregister-ScheduledTask absent. Defensive Get-ScheduledTask existence check per task. |
| 5  | Delivery Optimization is set to "This PC only" (no P2P sharing with internet peers)                                   | VERIFIED   | DODownloadMode=0 at HKLM DeliveryOptimization policy path. DoSvc service not disabled (comment in code: "Do NOT disable DoSvc"). |

**Score:** 5/5 truths verified

### Required Artifacts

| Artifact                   | Expected                                                                                       | Status     | Details                                                                                                                   |
|----------------------------|-----------------------------------------------------------------------------------------------|------------|--------------------------------------------------------------------------------------------------------------------------|
| `modules/privacy.psm1`     | Complete privacy module with 6 private functions + 1 exported Invoke-Privacy (Plans 01+02)     | VERIFIED   | 204 lines. All 6 private functions present: Set-TelemetrySettings, Disable-TelemetryServices, Set-PrivacyToggles, Disable-WindowsSpotlight, Set-DeliveryOptimization, Disable-TelemetryTasks. Exports only Invoke-Privacy. |

**Artifact level checks:**

| Level       | Check                        | Result                                                                             |
|-------------|------------------------------|------------------------------------------------------------------------------------|
| 1 — Exists  | File present on disk          | PASS — modules/privacy.psm1 exists (204 lines)                                    |
| 2 — Substantive | Contains required functions | PASS — all 6 private functions found; no stubs, no TODOs, no placeholder returns  |
| 3 — Wired   | Invoked by orchestrator       | PASS — config/modules.json registers script=modules/privacy.psm1, function=Invoke-Privacy; setup.ps1 dynamically Import-Module + Invoke-ModuleWithErrorHandling via modules.json at lines 197-199/236-238 |

### Key Link Verification

| From                                  | To                          | Via                                | Status   | Details                                                                                                        |
|---------------------------------------|-----------------------------|------------------------------------|----------|----------------------------------------------------------------------------------------------------------------|
| modules/privacy.psm1                  | lib/registry.psm1           | Set-RegistryTweak calls            | WIRED    | 22 calls to Set-RegistryTweak across all 5 registry-writing functions. Library loaded by orchestrator before module import. |
| modules/privacy.psm1                  | lib/common.psm1             | Write-Status calls                 | WIRED    | 15 Write-Status calls across all 6 private functions. Library loaded by orchestrator.                         |
| modules/privacy.psm1 Disable-TelemetryTasks | Task Scheduler        | Get-ScheduledTask + Disable-ScheduledTask | WIRED | Disable-ScheduledTask used on line 186. Get-ScheduledTask check on line 177. Unregister-ScheduledTask absent. |
| modules/privacy.psm1 Invoke-Privacy   | All 6 private functions     | Function call chain                | WIRED    | Invoke-Privacy calls all 6 in order: Set-TelemetrySettings, Disable-TelemetryServices, Set-PrivacyToggles, Disable-WindowsSpotlight, Set-DeliveryOptimization, Disable-TelemetryTasks (lines 196-201). |
| config/modules.json                   | modules/privacy.psm1        | Orchestrator dynamic Import-Module | WIRED    | Entry at modules.json lines 16-25: id=privacy, script=modules/privacy.psm1, function=Invoke-Privacy, requiresAdmin=true. setup.ps1 loads modules.json and dynamically calls the registered function. |

### Requirements Coverage

| Requirement | Source Plan | Description                                                                 | Status    | Evidence                                                                                                               |
|-------------|-------------|-----------------------------------------------------------------------------|-----------|-----------------------------------------------------------------------------------------------------------------------|
| PRIV-01     | 03-01       | Script disables Windows diagnostic data / telemetry to minimum level        | SATISFIED | AllowTelemetry=1 (Home/Pro minimum), MaxTelemetryAllowed=1 cap, both at HKLM DataCollection policy path. Comment in code explains why 1 not 0. |
| PRIV-02     | 03-01       | Script disables DiagTrack (Connected User Experiences) service              | SATISFIED | DiagTrack, dmwappushservice, WerSvc all in Disable-TelemetryServices loop with defensive Get-Service check, Stop-Service, Set-Service Disabled. |
| PRIV-03     | 03-01       | Script disables Advertising ID, Activity History, and Tailored Experiences  | SATISFIED | DisabledByGroupPolicy=1 (Advertising ID); EnableActivityFeed/PublishUserActivities/UploadUserActivities=0 (Activity History); two-layer Tailored Experiences disable (direct HKCU + HKCU policy). |
| PRIV-04     | 03-01       | Script disables location tracking, speech/inking telemetry                  | SATISFIED | Location: HKCU ConsentStore Value=Deny (REG_SZ, per-app, not global HKLM). Online speech: HasAccepted=0. Inking/typing: 4 keys. Find My Device: AllowFindMyDevice=0. HKLM DisableLocation removal if present. |
| PRIV-05     | 03-02       | Script disables Windows Spotlight / lock screen suggestions and ads         | SATISFIED | Disable-WindowsSpotlight uses ContentDeliveryManager HKCU keys (RotatingLockScreenEnabled, RotatingLockScreenOverlayEnabled, SubscribedContent-338387Enabled) + DisableSpotlightCollectionOnDesktop. Enterprise-only DisableWindowsSpotlightFeatures policy explicitly avoided. |
| PRIV-06     | 03-02       | Script disables Delivery Optimization P2P sharing                           | SATISFIED | DODownloadMode=0 at HKLM DeliveryOptimization policy path. DoSvc service deliberately not disabled. Comment in code explains rationale. |
| PRIV-07     | 03-02       | Script disables telemetry scheduled tasks (Consolidator, UsbCeip, DmClient, XblGameSaveTask) | SATISFIED | 10 tasks disabled (not deleted): Consolidator, UsbCeip, KernelCeipTask, DmClient, DmClientOnScenarioDownload, XblGameSaveTask, DiskDiagnosticDataCollector, QueueReporting, MapsToastTask, MapsUpdateTask. Defensive existence check. Disable-ScheduledTask only. |

No orphaned requirements — all 7 PRIV IDs appear in plan frontmatter and are implemented.

### Anti-Patterns Found

No anti-patterns detected.

| Check                                | Result                             |
|--------------------------------------|------------------------------------|
| TODO/FIXME/HACK/PLACEHOLDER comments | None found                         |
| Empty implementations (return null, return {}) | None found                |
| Stubs / console-only handlers        | None found                         |
| Unregister-ScheduledTask (forbidden) | None found                         |
| Enterprise-only DisableWindowsSpotlightFeatures | None found            |
| DisableLocation=1 at HKLM (old pattern) | None found                      |

### Human Verification Required

The following behaviors require running the script on a live Windows system to confirm the OS visually reflects the changes. They cannot be verified by static code analysis.

#### 1. Settings > Privacy toggles are reflected in UI

**Test:** After running setup.ps1 and selecting Privacy & Telemetry, open Settings > Privacy & Security. Check Advertising ID, Activity History (under Activity history), and Tailored Experiences.
**Expected:** All three show as toggled off and grayed out (policy-enforced, not just user-toggled).
**Why human:** Registry writes to HKLM policy paths should enforce the toggle state, but UI rendering of policy enforcement requires a live system.

#### 2. Lock screen shows no Spotlight content after reboot

**Test:** Reboot after running setup. Lock the machine (Win+L). Observe the lock screen.
**Expected:** Lock screen shows a static image (the user's chosen wallpaper or a solid color), with no rotating Spotlight images, no tips/fun facts overlay text, and no "Like what you see?" prompts.
**Why human:** ContentDeliveryManager registry keys control Spotlight, but Windows caches Spotlight content and the effect may only be visible after a full reboot and cache expiry.

#### 3. Delivery Optimization does not share with internet peers

**Test:** After running setup, open Settings > Windows Update > Advanced options > Delivery Optimization. Check the "Allow downloads from other PCs" toggle and source selector.
**Expected:** Set to "This PC only" — the internet peers option is not selected.
**Why human:** DODownloadMode=0 registry value should be reflected in the UI, but confirmation requires a live system to verify the settings page renders the correct mode.

#### 4. DiagTrack service is stopped and disabled

**Test:** After running setup, open services.msc (or run `Get-Service DiagTrack`). Check Connected User Experiences and Telemetry service.
**Expected:** Status: Stopped, Startup type: Disabled.
**Why human:** Service state depends on execution against a live Windows instance. Code is correct but live confirmation is the final check.

---

## Verification Summary

Phase 3 goal is fully achieved. All 7 requirements (PRIV-01 through PRIV-07) are implemented in `modules/privacy.psm1` with substantive, non-stub implementations. The module is correctly wired into the orchestrator via `config/modules.json` and `setup.ps1`. No anti-patterns, forbidden patterns, or missing items were found.

Notable implementation quality decisions verified in code:
- AllowTelemetry set to 1 (not 0) with explanatory comment — correct for Home/Pro where Microsoft ignores 0
- Location uses HKCU ConsentStore per-app Deny (REG_SZ) — not the global HKLM disable that grays out the Settings toggle
- Spotlight disable uses Home/Pro-compatible ContentDeliveryManager keys — explicitly avoids Enterprise-only policy
- Scheduled tasks disabled with Disable-ScheduledTask only (never Unregister-ScheduledTask) — reversible
- DoSvc service preserved — Delivery Optimization uses registry-only DODownloadMode=0

Four items require human verification on a live Windows system (visual/service state confirmation), but these are confirmation checks, not gaps.

---

_Verified: 2026-02-23_
_Verifier: Claude (gsd-verifier)_
