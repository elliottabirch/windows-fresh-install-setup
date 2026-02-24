---
phase: 02-debloating
plan: 02
subsystem: debloat
tags: [powershell, copilot, widgets, cortana, bing, store-updates, content-delivery, 24h2, registry-policy]

# Dependency graph
requires:
  - phase: 02-debloating
    plan: 01
    provides: Config-driven debloat.psm1 with Remove-BloatwareApps, Get-DebloatConfig helper, and config/debloat.json
  - phase: 01-framework-adaptation
    provides: Module structure, orchestrator, lib/common.psm1, lib/registry.psm1
provides:
  - Layered Copilot removal (uninstall + deprovision + HKLM + HKCU policy)
  - Full Widgets removal (package + deprovision + Group Policy + taskbar + process kill)
  - Defensive Cortana cleanup (handles fresh 24H2 and upgrade scenarios)
  - HKLM-primary Bing search disable with HKCU fallback
  - Microsoft Store auto-update disable
  - Complete SubscribedContent suppression with FeatureManagementEnabled for 24H2
affects: [09-post-update-remediation]

# Tech tracking
tech-stack:
  added: []
  patterns: [layered-removal, defensive-cleanup, hklm-primary-policy, feature-management-24h2]

key-files:
  created: []
  modified: [modules/debloat.psm1]

key-decisions:
  - "Copilot removal uses 4-layer approach: app uninstall (both package names) + deprovision + HKLM policy + HKCU policy"
  - "Bing search disable uses HKLM policy as primary (survives profile resets), HKCU BingSearchEnabled as secondary"
  - "Cortana cleanup is defensive: SKIP on fresh 24H2 (package absent), remove on upgrade scenarios"
  - "Microsoft Store auto-updates disabled via HKLM policy (AutoDownload=2) per user locked decision"

patterns-established:
  - "Layered removal: uninstall + deprovision + HKLM policy + HKCU policy for maximum 24H2 durability"
  - "Defensive cleanup: handle both presence and absence of features gracefully with SKIP messaging"
  - "HKLM-primary policy: prefer HKLM over HKCU for system-wide durability, keep HKCU as fallback"
  - "Feature management: FeatureManagementEnabled=0 required for 24H2 content delivery suppression"

requirements-completed: [DBLT-02, DBLT-03, DBLT-04, DBLT-05, NOTF-02]

# Metrics
duration: 2min
completed: 2026-02-24
---

# Phase 2 Plan 02: System Feature Suppression Summary

**Layered 24H2 Copilot/Widgets/Cortana removal with HKLM-primary Bing disable, Store auto-update control, and comprehensive SubscribedContent suppression including FeatureManagementEnabled**

## Performance

- **Duration:** 2 min
- **Started:** 2026-02-24T06:19:32Z
- **Completed:** 2026-02-24T06:22:14Z
- **Tasks:** 2
- **Files modified:** 1

## Accomplishments
- Rewrote Disable-CortanaAndSearch as Disable-SystemFeatures with layered 24H2 removal for Copilot (4-layer), Widgets (5-step), and defensive Cortana cleanup
- Moved Bing search disable from HKCU-only to HKLM policy primary with HKCU fallback for maximum durability
- Added Microsoft Store auto-update disable (AutoDownload=2) per user's locked decision for full control
- Completed notification suppression with FeatureManagementEnabled for 24H2, 4 new SubscribedContent IDs, ScoobeSystemSettingEnabled, and SystemToast.Suggested

## Task Commits

Each task was committed atomically:

1. **Task 1: Rewrite Copilot/Widgets/Cortana/Bing functions with layered 24H2 removal** - `c63e64c` (feat)
2. **Task 2: Complete notification and content delivery suppression for 24H2** - `b5f1958` (feat)

## Files Created/Modified
- `modules/debloat.psm1` - Rewritten Disable-SystemFeatures (Copilot/Widgets/Cortana/Bing/Store) and enhanced Suppress-Notifications (FeatureManagement, all SubscribedContent, Scoobe, Toast)

## Decisions Made
- Copilot removal uses both Microsoft.Copilot and Microsoft.Windows.Copilot package names defensively (handles both naming conventions across 24H2 builds)
- Bing search moved from HKCU-only DisableSearchBoxSuggestions to HKLM policy as primary layer (system-wide, survives profile resets), with HKCU BingSearchEnabled retained as secondary
- Cortana cleanup designed to be defensive: SKIP message on fresh 24H2 where Cortana is absent, full removal on upgrade scenarios where package exists
- FeatureManagementEnabled added to ContentDeliveryManager for 24H2-specific durability of content delivery suppression

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
- PowerShell (pwsh) is not available in WSL2 environment; verification scripts were adapted to Node.js equivalents. This does not affect the PowerShell module code itself, which will run on Windows.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- debloat.psm1 is now complete: config-driven app removal (Plan 01) + layered system feature suppression (Plan 02)
- Module still exports only Invoke-Debloat; no API changes for orchestrator
- Phase 2 (Debloating) is now fully complete; ready to proceed to Phase 3 (Privacy)
- Post-update remediation (Phase 9) can reference the registry policies established here for re-application after Windows Update

## Self-Check: PASSED

- modules/debloat.psm1: FOUND
- 02-02-SUMMARY.md: FOUND
- Commit c63e64c: FOUND
- Commit b5f1958: FOUND

---
*Phase: 02-debloating*
*Completed: 2026-02-24*
