---
phase: 06-e-drive-re-registration
plan: 01
subsystem: config
tags: [edrive, portable-apps, json-config, deduplication, winget, defender-exclusions]

# Dependency graph
requires:
  - phase: 05-program-installation
    provides: packages.json and manual-installs.md that need deduplication
provides:
  - config/edrive.json with 17 portable app registrations and fallback entries
  - Deduplicated packages.json (4 winget packages removed)
  - Deduplicated manual-installs.md (7 checklist entries removed, renumbered 1-10)
affects: [06-e-drive-re-registration plan 02, edrive.psm1 module implementation]

# Tech tracking
tech-stack:
  added: []
  patterns: [edrive.json config manifest with M/U/S/D flags and fallback fields]

key-files:
  created: [config/edrive.json]
  modified: [config/packages.json, checklists/manual-installs.md]

key-decisions:
  - "U (Uninstall registry) flag added to ALL 17 apps for visibility in Settings > Apps"
  - "VS Code removed from packages.json per deduplication todo but NOT added to edrive.json (not in E:\\Utilities discovery list)"
  - "Creative Sound Blaster Connect 2 not in manual-installs.md, so no removal needed there"
  - "VLC removed from manual-installs.md even though not in E:\\Utilities (was marked for E: drive priority in dedup todo)"

patterns-established:
  - "edrive.json schema: version/base_path/apps array with name/path/exe/flags/fallback per app"
  - "Fallback field uses winget object for winget-installable apps, url object for manual downloads"

requirements-completed: [EDRV-01, EDRV-02, EDRV-03]

# Metrics
duration: 2min
completed: 2026-02-25
---

# Phase 6 Plan 01: E: Drive Config Manifest Summary

**edrive.json manifest with 17 portable apps (M/U/S/D flags), packages.json and manual-installs.md deduplicated to eliminate E: drive overlaps**

## Performance

- **Duration:** 2 min
- **Started:** 2026-02-25T00:43:51Z
- **Completed:** 2026-02-25T00:46:37Z
- **Tasks:** 2
- **Files modified:** 4

## Accomplishments
- Created config/edrive.json with all 17 active apps from E:\Utilities discovery, each with name/path/exe/flags fields
- All apps have M (Start Menu) and U (Uninstall registry) flags; 5 hardware monitoring tools have D (Defender exclusion); FanControl has S (Startup)
- Removed 4 winget packages from packages.json (VS Code, DBeaver, darktable, DupeGuru) and 7 entries from manual-installs.md (OBS, VLC, IMatch, FanControl, MSI Afterburner, RTSS, Core Temp)
- Every removed app has a corresponding fallback entry (winget ID or download URL) in edrive.json for when E: drive is absent

## Task Commits

Each task was committed atomically:

1. **Task 1: Create config/edrive.json with all 17 active apps** - `83ac137` (feat)
2. **Task 2: Deduplicate packages.json and manual-installs.md** - `a59cda0` (feat)

## Files Created/Modified
- `config/edrive.json` - E: drive app registration manifest with 17 apps, flags, and fallback entries
- `config/packages.json` - Removed 4 E: drive overlap packages (19 packages remaining across 9 categories)
- `checklists/manual-installs.md` - Removed 7 E: drive overlap entries (10 entries remaining, renumbered 1-10)
- `.planning/todos/pending/2026-02-25-deduplicate-e-drive-apps-from-winget-and-checklists.md` - Marked as completed

## Decisions Made
- U (Uninstall registry) flag added to all 17 apps per plan instruction, making every E: drive app visible in Settings > Apps > Installed Apps
- VS Code removed from packages.json per deduplication todo, but NOT added to edrive.json since it was not in the user's 17 active apps from the E:\Utilities discovery list
- Creative Sound Blaster Connect 2 was not present in manual-installs.md, so no removal was needed (only 7 entries removed instead of 8)
- VLC removed from manual-installs.md even though it is not in the E:\Utilities active app list (deduplication todo listed it as an E: drive priority)

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Fixed trailing comma in packages.json after removing last items from Media & Photography category**
- **Found during:** Task 2 (Deduplicate packages.json)
- **Issue:** Removing darktable and DupeGuru left a trailing comma after Adobe Creative Cloud, making the JSON invalid
- **Fix:** Removed the trailing comma
- **Files modified:** config/packages.json
- **Verification:** JSON parses successfully via python3 json.load()
- **Committed in:** a59cda0 (Task 2 commit)

---

**Total deviations:** 1 auto-fixed (1 bug)
**Impact on plan:** Trivial JSON syntax fix necessary for correctness. No scope creep.

## Issues Encountered
None

## User Setup Required
None - no external service configuration required.

## Next Phase Readiness
- config/edrive.json is ready to be consumed by modules/edrive.psm1 (Plan 02)
- packages.json and manual-installs.md are clean with no E: drive overlaps
- Fallback entries ensure all removed apps are recoverable when E: drive is absent

## Self-Check: PASSED

All files verified present. All commits verified in git log.

---
*Phase: 06-e-drive-re-registration*
*Completed: 2026-02-25*
