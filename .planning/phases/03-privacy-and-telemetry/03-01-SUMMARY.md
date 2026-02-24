---
phase: 03-privacy-and-telemetry
plan: 01
subsystem: privacy
tags: [powershell, registry, telemetry, privacy, windows-services]

# Dependency graph
requires:
  - phase: 01-framework-adaptation
    provides: "Set-RegistryTweak, Write-Status, module structure patterns"
provides:
  - "Set-TelemetrySettings private function (AllowTelemetry=1, MaxTelemetryAllowed=1)"
  - "Disable-TelemetryServices private function (DiagTrack, dmwappushservice, WerSvc)"
  - "Set-PrivacyToggles private function (advertising, activity, tailored, location, speech, inking, feedback, tracking)"
  - "Invoke-Privacy wired to call all three functions"
affects: [03-02-PLAN, phase-9-remediation]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Multi-function private function module structure (mirrors debloat.psm1)"
    - "HKCU ConsentStore per-app location control instead of HKLM global disable"
    - "Belt-and-suspenders dual-layer registry settings (Tailored Experiences)"

key-files:
  created: []
  modified:
    - "modules/privacy.psm1"

key-decisions:
  - "AllowTelemetry=1 not 0: Home/Pro ignores 0, set honest minimum with MaxTelemetryAllowed=1 cap"
  - "Location uses HKCU ConsentStore Deny (REG_SZ) instead of HKLM global disable, preserving per-app override"
  - "WerSvc added to service disables: stops crash data to Microsoft, local Event Viewer unaffected"

patterns-established:
  - "Privacy module private function pattern: Set-TelemetrySettings, Disable-TelemetryServices, Set-PrivacyToggles"
  - "REG_SZ values via Set-RegistryTweak -Type String for CapabilityAccessManager"

requirements-completed: [PRIV-01, PRIV-02, PRIV-03, PRIV-04]

# Metrics
duration: 3min
completed: 2026-02-24
---

# Phase 3 Plan 01: Privacy Module Restructure Summary

**Restructured privacy.psm1 into three private functions covering telemetry (AllowTelemetry=1 + cap), service disables (DiagTrack/dmwappush/WerSvc), and privacy toggles (advertising, activity, tailored experiences, per-app location, speech, inking, Find My Device)**

## Performance

- **Duration:** 3 min
- **Started:** 2026-02-24T07:04:36Z
- **Completed:** 2026-02-24T07:07:55Z
- **Tasks:** 2
- **Files modified:** 1

## Accomplishments
- Restructured monolithic Set-PrivacySettings into Set-TelemetrySettings, Disable-TelemetryServices, and Set-PrivacyToggles
- Fixed AllowTelemetry from 0 to 1 (honest minimum for Home/Pro) with MaxTelemetryAllowed=1 cap
- Added WerSvc to service disable loop for Windows Error Reporting suppression
- Changed location from global HKLM disable to per-app HKCU ConsentStore Deny, preserving user override
- Added Tailored Experiences (two layers), Online Speech Recognition, Find My Device, and App Launch Tracking

## Task Commits

Each task was committed atomically:

1. **Task 1: Restructure privacy.psm1 and fix telemetry + service settings** - `a52493d` (feat)
2. **Task 2: Add Set-PrivacyToggles with all privacy settings** - `04329f7` (feat)

## Files Created/Modified
- `modules/privacy.psm1` - Restructured from monolithic to 3 private functions + 1 exported Invoke-Privacy

## Decisions Made
- AllowTelemetry=1 not 0: Microsoft forces minimum=1 on Home/Pro anyway; setting 0 is misleading. Real enforcement via DiagTrack service disable + scheduled tasks.
- Location approach changed from HKLM global disable (grays out Settings toggle) to HKCU ConsentStore Deny (preserves per-app override in Settings).
- WerSvc (Windows Error Reporting) added to service disables: stops crash data to Microsoft, local Event Viewer/minidumps/logs unaffected.
- Tailored Experiences uses belt-and-suspenders: both HKCU Privacy direct setting and HKCU CloudContent policy.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
None

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- Module structure ready for Plan 02 to add Disable-WindowsSpotlight, Set-DeliveryOptimization, and Disable-TelemetryTasks
- Invoke-Privacy will be extended in Plan 02 to call the three additional functions
- All existing privacy settings preserved and working in new structure

## Self-Check: PASSED

- FOUND: modules/privacy.psm1
- FOUND: .planning/phases/03-privacy-and-telemetry/03-01-SUMMARY.md
- FOUND: a52493d (Task 1 commit)
- FOUND: 04329f7 (Task 2 commit)

---
*Phase: 03-privacy-and-telemetry*
*Completed: 2026-02-24*
