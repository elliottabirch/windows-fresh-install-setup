---
phase: 05-testing
plan: 03
subsystem: install
tags: [winget, packages-json, checklists, program-discovery, drivers, asus, manual-install]

# Dependency graph
requires:
  - phase: 05-testing
    provides: "config/packages.json schema (Plan 01), checklists/drivers.md and wow-dev-prereqs.md (Plan 02), Invoke-Checklist.ps1 runner"
provides:
  - "Production-ready config/packages.json with 23 winget packages across 9 categories"
  - "Expanded drivers.md checklist (14 entries covering GPU, audio, network, USB drivers)"
  - "New asus-motherboard.md checklist (8 entries for ASUS/ROG motherboard software)"
  - "New manual-installs.md catch-all checklist (17 entries for manual/no-winget programs)"
affects: [06-edrive, 07-gaming-optimization, 08-config-backup]

# Tech tracking
tech-stack:
  added: []
  patterns: [program-discovery-to-config-pipeline, y-c-n-e-marking-system]

key-files:
  created:
    - checklists/asus-motherboard.md
    - checklists/manual-installs.md
  modified:
    - config/packages.json
    - checklists/drivers.md

key-decisions:
  - "VS Build Tools depends_on VS Community (not VS Code) since both are full VS installs"
  - "Overwolf sub-apps (CurseForge, RaiderIO, Warcraft Logs, Porofessor) documented as single Overwolf checklist entry with post-install sub-app instructions"
  - "Node.js Y-marked with [no winget] not added to packages.json or new checklist -- already covered by Volta in wow-dev-prereqs.md"
  - "Adobe Lightroom Classic Y-marked with [no winget] handled as Creative Cloud post-install note in manual-installs.md"
  - "Discord moved from packages.json (placeholder) to manual-installs.md checklist -- user marked C, and it has no winget ID"
  - "Firefox and Git removed from packages.json -- not in program-discovery.md (were placeholder examples from Plan 01)"

patterns-established:
  - "Program discovery pipeline: user marks Y/C/N/E in discovery doc, executor translates to packages.json + checklists"
  - "Checklist organization: drivers.md (hardware), asus-motherboard.md (mobo vendor), wow-dev-prereqs.md (dev tools), manual-installs.md (catch-all)"

requirements-completed: [INST-02]

# Metrics
duration: 3min
completed: 2026-02-24
---

# Phase 5 Plan 03: Program Data Population Summary

**23 winget packages from user's program inventory across 9 categories, plus 4 checklists covering 44 manual-install entries for drivers, ASUS software, and no-winget programs**

## Performance

- **Duration:** 3 min (excludes checkpoint wait time)
- **Started:** 2026-02-24T21:03:43Z
- **Completed:** 2026-02-24T21:31:00Z
- **Tasks:** 2
- **Files modified:** 4 (1 modified, 1 expanded, 2 created)

## Accomplishments
- Populated config/packages.json with all 23 Y-marked programs that have winget IDs, organized into 9 logical categories (Browsers, Dev Tools, Communication, Productivity, AI/LLM, Media, Gaming, System Utilities, Peripheral Software)
- Expanded checklists/drivers.md from 4 entries to 14, adding NVIDIA App, PhysX, HD Audio, Realtek audio/ethernet/control, Creative USB/ASIO/Connect 2, and Marvell network
- Created checklists/asus-motherboard.md with 8 ASUS/ROG software entries (Armoury Crate, AURA, ROG services)
- Created checklists/manual-installs.md with 17 entries covering Discord, gaming platforms (Battle.net, Overwolf, League), media tools (OBS, VLC, IMatch), system utilities (FanControl, MSI Afterburner, RTSS, Core Temp), and peripheral software (Azeron, L-Connect 3)
- Correctly routed Y-marked no-winget entries: Node.js via Volta (already in wow-dev-prereqs.md), Lightroom via Creative Cloud, Overwolf sub-apps via Overwolf platform entry

## Task Commits

Each task was committed atomically:

1. **Task 1: User marks program-discovery.md** - Checkpoint resolved (user fixed 2 invalid markings: PowerShell 7 `7`->`y`, Creative SB Connect 2 `v`->`c`)
2. **Task 2: Populate packages.json and update checklists** - `e2c08bd` (feat)

## Files Created/Modified
- `config/packages.json` - Replaced 3 placeholder categories with 9 real categories containing 23 winget packages from user's program inventory
- `checklists/drivers.md` - Expanded from 4 to 14 driver entries (added NVIDIA App/PhysX/HD Audio, Realtek audio/ethernet/control, Creative USB/ASIO/Connect 2, Marvell)
- `checklists/asus-motherboard.md` - New checklist for 8 ASUS/ROG motherboard software entries with install order (Armoury Crate first)
- `checklists/manual-installs.md` - New catch-all checklist for 17 programs that need manual download/install

## Decisions Made
- VS Build Tools `depends_on` changed from VS Code to VS Community 2022 -- Build Tools are a subset of the VS installer family, and Community should be installed first
- Removed Firefox and Git from packages.json -- they were placeholder examples from Plan 01 and are not in the user's program-discovery.md inventory
- Discord moved from packages.json to manual-installs.md -- user marked it C (checklist) and it has no winget ID (user-level install)
- Overwolf sub-apps (CurseForge, RaiderIO, Warcraft Logs, Porofessor.gg) consolidated into single Overwolf checklist entry with instructions to install sub-apps from within Overwolf
- ASUS motherboard software got its own checklist (8 entries) rather than being lumped into manual-installs.md, since they form a cohesive vendor-specific install group

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
- Two entries in program-discovery.md had invalid markings (`7` and `v` instead of Y/C/N/E). Resolved via checkpoint: user corrected PowerShell 7 Preview to `y` and Creative Sound Blaster Connect 2 to `c`.

## User Setup Required

None - no external service configuration required. The user's program-discovery.md markings were the input data for this plan (completed during the checkpoint).

## Next Phase Readiness
- config/packages.json is production-ready with real user data -- the install module (modules/install.psm1) from Plan 01 can now install all 23 packages
- All 4 checklists are compatible with the Invoke-Checklist.ps1 runner from Plan 02
- Phase 5 (Program Installation) is complete -- all 3 plans executed
- Phase 6 (E: Drive Portable Apps) can reference E-marked entries from program-discovery.md

## Self-Check: PASSED

- FOUND: config/packages.json
- FOUND: checklists/drivers.md
- FOUND: checklists/asus-motherboard.md
- FOUND: checklists/manual-installs.md
- FOUND: e2c08bd (Task 2 commit)

---
*Phase: 05-testing*
*Completed: 2026-02-24*
