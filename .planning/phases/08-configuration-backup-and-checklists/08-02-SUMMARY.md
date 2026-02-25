---
phase: 08-configuration-backup-and-checklists
plan: 02
subsystem: checklists
tags: [peripheral-software, licensed-software, account-logins, invoke-checklist, manual-steps]

# Dependency graph
requires:
  - phase: 05-program-installation
    provides: "Invoke-Checklist.ps1 runner and H2-numbered-step format"
  - phase: 08-configuration-backup-and-checklists
    provides: "config-backup.psm1 for automated config restore before app launches"
provides:
  - "Peripheral software checklist (Logitech G Hub, SteelSeries GG, Azeron)"
  - "Licensed software checklist (Adobe CC, IMatch 6, Lightroom Classic, darktable)"
  - "Account logins checklist (11 cloud-synced apps)"
affects: [09-post-update-remediation]

# Tech tracking
tech-stack:
  added: []
  patterns: [H2-numbered-step checklist format, config-restore-before-first-launch pattern]

key-files:
  created:
    - checklists/peripherals.md
    - checklists/licensed-software.md
    - checklists/account-logins.md
  modified: []

key-decisions:
  - "Config restore instructions reference E:\\Backups paths matching appdata-backup.json manifest"
  - "Account logins checklist covers cloud-synced apps only -- no file backup needed, just sign-in"

patterns-established:
  - "Config-restore-before-first-launch: peripheral and licensed software checklists instruct restoring config BEFORE first app launch to prevent defaults overwriting user settings"

requirements-completed: [MANL-02, MANL-03, MANL-04]

# Metrics
duration: 2min
completed: 2026-02-25
---

# Phase 8 Plan 02: Manual Checklists Summary

**Three interactive checklists for peripheral software (3 apps), licensed software (4 apps), and account logins (11 apps) using H2-numbered-step format for Invoke-Checklist.ps1**

## Performance

- **Duration:** 2 min
- **Started:** 2026-02-25T07:16:09Z
- **Completed:** 2026-02-25T07:18:10Z
- **Tasks:** 2
- **Files modified:** 3

## Accomplishments
- Peripheral software checklist with Logitech G Hub, SteelSeries GG, and Azeron (config restore from E:\Backups before first launch)
- Licensed software checklist with Adobe CC, IMatch 6, Lightroom Classic, and darktable (license activation + config restore instructions)
- Account logins checklist covering 11 cloud-synced apps (Chrome, 1Password, VS Code, Steam, Battle.net, Epic, Discord, Slack, Tailscale, Parsec, Claude Desktop)
- All checklists use the H2-numbered-step format compatible with Invoke-Checklist.ps1

## Task Commits

Each task was committed atomically:

1. **Task 1: Create peripheral software checklist** - `7d528e4` (feat)
2. **Task 2: Create licensed software and account logins checklists** - `bb562b1` (feat)

## Files Created/Modified
- `checklists/peripherals.md` - 3-step checklist for Logitech G Hub, SteelSeries GG, Azeron with download URLs and config restore
- `checklists/licensed-software.md` - 4-step checklist for Adobe CC, IMatch 6, Lightroom Classic, darktable with activation and config restore
- `checklists/account-logins.md` - 11-step checklist for cloud-synced apps requiring sign-in (no file backup needed)

## Decisions Made
- Config restore instructions reference E:\Backups paths matching the appdata-backup.json manifest from Plan 08-01
- Account logins are a separate checklist from licensed software since they require only sign-in (no file backup or license keys)
- Lightroom Classic appears in licensed-software.md as step 3 (installed via Adobe CC step 1, but has its own catalog import step)

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
None

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- All 9 checklist files now exist in the checklists/ directory covering the full post-install workflow
- Phase 8 ready for completion after Plan 08-01 is also executed
- Phase 9 (post-update remediation) can proceed independently

## Self-Check: PASSED

All 3 created files verified present. Both task commits (7d528e4, bb562b1) confirmed in git log.

---
*Phase: 08-configuration-backup-and-checklists*
*Completed: 2026-02-25*
