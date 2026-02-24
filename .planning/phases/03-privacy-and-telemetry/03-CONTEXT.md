# Phase 3: Privacy and Telemetry — Context

## Phase Goal (from ROADMAP.md)

Windows telemetry, tracking, and advertising features are disabled to the minimum functional level.

## Starting Point

`modules/privacy.psm1` already exists from the Phase 1 hardening split with 73 lines covering:
- `Set-PrivacySettings` — AllowTelemetry=0, DiagTrack/dmwappush service disable, Advertising ID, Activity History, Location, Inking/Typing telemetry, Feedback frequency

This phase extends that code to cover PRIV-05 (Spotlight/lock screen), PRIV-06 (Delivery Optimization), and PRIV-07 (telemetry scheduled tasks), plus validates existing code for 24H2 and adds additional privacy settings discussed below.

## Decisions

### 1. Telemetry Aggressiveness Level

**Accept minimum required level on Home/Pro.**
- Set AllowTelemetry=1 (Required Diagnostic Data), not 0 — Microsoft forces minimum required on non-Enterprise SKUs anyway. Setting 0 is misleading.
- Real enforcement comes from disabling the DiagTrack service and telemetry scheduled tasks, which actually stops data transmission regardless of the registry setting.

**Disable Tailored Experiences and Inking/Typing telemetry.**
- Tailored Experiences is ad targeting — disable.
- Inking/typing sends keystrokes to Microsoft — disable. Current code already handles inking/typing; add Tailored Experiences.

**Disable Online Speech Recognition.**
- User doesn't use voice recognition (uses ShadowPlay/RTSS). Disable cloud speech processing.

**Disable Find My Device.**
- Both machines are stationary desktops. Find My Device is for laptops.

**Location: per-app control, not global disable.**
- Change from current HKLM global disable to per-app permission model. This way apps like Weather can request location if needed, but the default is off. Use the HKCU-level setting that sets the default to deny while allowing per-app override.

### 2. Lock Screen and Spotlight Handling

**Full Spotlight disable.**
- Disable Windows Spotlight entirely — lock screen shows user's chosen wallpaper, no rotating images, no tips, no "Like what you see?" prompts, no fun facts.
- Also disable "Get fun facts, tips, and more on your lock screen" setting separately (it's a distinct registry key from Spotlight itself).
- Clean lock screen: wallpaper only, no ads, no suggestions.

### 3. Scheduled Task Disable Scope

**Disable the 4 listed tasks + research-recommended extras.**
- Required: Consolidator, UsbCeip, DmClient, XblGameSaveTask (from PRIV-07)
- Research should identify which additional telemetry tasks the community (Sophia Script, O&O ShutUp10, Win11Debloat) agrees are safe to disable on 24H2 gaming rigs.
- **Method: Disable only (not delete).** Reversible if something breaks. Phase 9 remediation can re-disable if Windows Update re-enables them.

### 4. Service Disable Boundaries

**Core three + research-recommended extras.**
- DiagTrack (Connected User Experiences and Telemetry) — already in code
- dmwappushservice (WAP Push Message Routing) — already in code
- WerSvc (Windows Error Reporting) — disable. Stops sending crash data to Microsoft. Local Event Viewer, minidumps, and application logs are unaffected.
- Research should identify additional telemetry services the community agrees are safe to disable on gaming/power user desktops.

**Delivery Optimization: Claude decides.**
- Success criteria says "This PC only" — Claude picks whether to set the registry mode or also disable the DoSvc service, based on what meets the criteria without slowing down Windows Update.

### 5. Config Architecture

**Hardcoded — no config file.**
- Privacy settings are the same on both desktops. No need for per-machine config indirection like debloat has. Keep it simple — hardcode service names, task paths, and registry keys directly in privacy.psm1.

## Research Directives

1. **24H2 telemetry registry keys** — Validate that AllowTelemetry=1 is the correct minimum on Home/Pro. Are there new 24H2-specific telemetry keys?
2. **Tailored Experiences registry path** — Exact HKLM/HKCU path for disabling Tailored Experiences on 24H2
3. **Windows Spotlight disable** — Exact registry keys for full Spotlight disable + lock screen tips disable on 24H2
4. **Safe telemetry tasks to disable** — Community consensus on which scheduled tasks beyond the 4 listed are safe to disable
5. **Safe telemetry services to disable** — Community consensus on which services beyond DiagTrack/dmwappush/WerSvc are safe to disable on gaming rigs
6. **Delivery Optimization "This PC only"** — Exact registry key and value for DODownloadMode on 24H2
7. **Location per-app control** — Correct registry approach for denying location by default while allowing per-app override
8. **Online Speech Recognition disable** — Registry path for disabling cloud speech on 24H2
9. **Find My Device disable** — Registry path on 24H2

## Deferred Ideas

None — discussion stayed within Phase 3 scope.

## Out of Scope for Phase 3

- UI tweaks, Explorer, taskbar, Edge (Phase 4)
- ContentDeliveryManager and notification suppression (already handled in Phase 2 debloat module)
- Post-update remediation for re-enabled telemetry (Phase 9)
