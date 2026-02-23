---
phase: 01-framework-adaptation
plan: 02
subsystem: infra
tags: [powershell, orchestrator, module-split, restore-point, dependency-enforcement]

# Dependency graph
requires:
  - phase: 01-framework-adaptation
    provides: "Flat repo layout, lib/registry.psm1, modules.json v2 with 8 modules"
provides:
  - "Working orchestrator with restore point, run-all with phase banners, dependency enforcement"
  - "3 split modules (debloat, privacy, ui-tweaks) with exact code from hardening.psm1"
  - "5 stub modules (install, edrive, gaming, config-backup, remediation) ready for future phases"
  - "Updated menu.psm1 without platform filtering, with 'Windows Fresh Install Setup' branding"
  - "Updated checkpoint.psm1 with correct paths and 'FreshInstallSetup-Resume' task name"
affects: [02-debloating, 03-privacy-telemetry, 04-ui-quality-of-life, 05-program-installation, 06-edrive, 07-gaming, 08-config-backup, 09-remediation]

# Tech tracking
tech-stack:
  added: []
  patterns: [module-split-by-concern, orchestrator-restore-point, phase-banners-in-run-all, dependency-enforcement]

key-files:
  created:
    - modules/debloat.psm1
    - modules/privacy.psm1
    - modules/ui-tweaks.psm1
    - modules/install.psm1
    - modules/edrive.psm1
    - modules/gaming.psm1
    - modules/config-backup.psm1
    - modules/remediation.psm1
  modified:
    - setup.ps1
    - lib/menu.psm1
    - lib/checkpoint.psm1

key-decisions:
  - "Split hardening.psm1 by concern area: debloat (bloatware/OneDrive/Cortana/notifications), privacy (telemetry/DiagTrack/ads), ui-tweaks (Explorer/taskbar/Edge/dark mode)"
  - "System check reduced to WinGet and PS version only (other dev tools are installed BY the setup, not prerequisites)"
  - "Restore point created at orchestrator level before any module runs, not per-module"

patterns-established:
  - "Module split pattern: each module exports one Invoke-* function, private helpers stay private"
  - "Stub module pattern: Write-Status INFO with 'Not yet implemented' detail, Export-ModuleMember single function"
  - "Orchestrator flow: system check -> restore point -> menu loop -> dispatch with phase banners"
  - "Dependency enforcement: Test-ModuleDependencies warns on unmet deps for single-module runs"

requirements-completed: [FRMW-03, CONF-01, UPDT-03]

# Metrics
duration: 5min
completed: 2026-02-23
---

# Phase 1 Plan 02: Split Modules, Stubs, and Orchestrator Rewrite Summary

**Split hardening.psm1 into debloat/privacy/ui-tweaks modules, created 5 stub modules, rewrote orchestrator with restore point creation, run-all phase banners, and dependency enforcement**

## Performance

- **Duration:** 5 min
- **Started:** 2026-02-23T11:44:31Z
- **Completed:** 2026-02-23T11:49:17Z
- **Tasks:** 2
- **Files modified:** 11

## Accomplishments
- Split hardening.psm1 into 3 concern-aligned modules preserving all existing code exactly
- Created 5 stub modules with proper Invoke-* exports and "Not yet implemented" output
- Rewrote setup.ps1 with restore point (CONF-01), run-all with phase banners, dependency enforcement
- Updated menu.psm1 and checkpoint.psm1 with correct paths, branding, and no platform filtering
- Deleted old hardening.psm1 and stub.psm1

## Task Commits

Each task was committed atomically:

1. **Task 1: Split hardening.psm1 into debloat, privacy, ui-tweaks and create stub modules** - `028b251` (feat)
2. **Task 2: Rewrite orchestrator, menu, and checkpoint** - `5edafac` (feat)

## Files Created/Modified
- `modules/debloat.psm1` - Bloatware removal, OneDrive, Cortana/Copilot, notification suppression (276 lines)
- `modules/privacy.psm1` - Privacy settings, DiagTrack, advertising ID, location, inking (73 lines)
- `modules/ui-tweaks.psm1` - Explorer defaults, taskbar, Edge suppression, dark mode (165 lines)
- `modules/install.psm1` - Stub for program installation (Phase 5)
- `modules/edrive.psm1` - Stub for E: drive re-registration (Phase 6)
- `modules/gaming.psm1` - Stub for gaming optimization (Phase 7)
- `modules/config-backup.psm1` - Stub for config backup/restore (Phase 8)
- `modules/remediation.psm1` - Stub for post-update remediation (Phase 9)
- `setup.ps1` - Main orchestrator with restore point, run-all, phase banners, dependency enforcement (251 lines)
- `lib/menu.psm1` - Menu display without platform filtering, "Windows Fresh Install Setup" branding
- `lib/checkpoint.psm1` - Reboot checkpoint with single-parent path resolution, "FreshInstallSetup-Resume" task

## Decisions Made
- Split hardening.psm1 by concern area rather than alphabetically -- debloat gets bloatware + OneDrive + Cortana + notifications since they are all "removing unwanted stuff"
- Reduced system check to WinGet and PowerShell version only, since Git/Scoop/Node/Python are installed BY the setup rather than being prerequisites
- Restore point created once at orchestrator level (before menu loop), not inside individual modules

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
None

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- Framework adaptation complete: orchestrator fully functional with all 8 modules registered
- Subsequent phases can implement module logic by replacing stub content without touching framework
- debloat.psm1, privacy.psm1, and ui-tweaks.psm1 contain real code ready for Phase 2-4 refinement
- lib/registry.psm1 available for all modules needing registry tweaks

## Self-Check: PASSED

All 11 created/modified files verified on disk. Both task commits (028b251, 5edafac) verified in git log.

---
*Phase: 01-framework-adaptation*
*Completed: 2026-02-23*
