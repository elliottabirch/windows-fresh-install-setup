---
phase: 02-debloating
plan: 01
subsystem: debloat
tags: [powershell, json-config, uwp-removal, appx, keep-list, deprovisioning]

# Dependency graph
requires:
  - phase: 01-framework-adaptation
    provides: Module structure (debloat.psm1 stub), orchestrator, lib/common.psm1, lib/registry.psm1
provides:
  - config/debloat.json with externalized remove/wildcard/keep lists
  - Config-driven Remove-BloatwareApps with keep-list safety validation
  - Defensive Deprovisioned registry key creation pattern
affects: [02-debloating, 09-post-update-remediation]

# Tech tracking
tech-stack:
  added: []
  patterns: [config-driven-module, keep-list-validation, deprovisioned-registry-keys]

key-files:
  created: [config/debloat.json]
  modified: [modules/debloat.psm1]

key-decisions:
  - "ScreenSketch and WindowsCamera moved to keep list per user decision (were in removal list)"
  - "42 exact removal entries for 24H2 (added Clipchamp, Teams, Todos, QuickAssist, GamingApp)"
  - "Defensive Deprovisioned registry key creation on both exact-name and wildcard removal paths"
  - "Keep-list validation runs before any removal loop to catch config conflicts"

patterns-established:
  - "Config-driven module: read JSON config at function entry via Get-DebloatConfig helper"
  - "Keep-list safety: validate removal list against keep list, warn on conflicts, skip protected apps"
  - "Belt-and-suspenders deprovisioning: cmdlet removal + defensive registry key creation"

requirements-completed: [DBLT-01, DBLT-06, NOTF-01]

# Metrics
duration: 3min
completed: 2026-02-24
---

# Phase 2 Plan 01: Config-Driven Debloat Summary

**Externalized 24H2 bloatware lists to config/debloat.json (42 remove, 15 wildcard, 14 keep) and refactored debloat.psm1 with keep-list safety validation and defensive deprovisioning**

## Performance

- **Duration:** 3 min
- **Started:** 2026-02-24T06:13:08Z
- **Completed:** 2026-02-24T06:15:58Z
- **Tasks:** 2
- **Files modified:** 2

## Accomplishments
- Created config/debloat.json with complete 24H2-audited app removal list (42 exact, 15 wildcard, 14 keep)
- Refactored Remove-BloatwareApps to read from config instead of hardcoded arrays
- Added keep-list validation that warns and skips conflicting apps before any removal
- Added wildcard keep-list check preventing protected apps from being caught by broad patterns
- Added defensive Deprovisioned registry key creation for both exact-name and wildcard removal paths
- Moved ScreenSketch and WindowsCamera from removal to keep list per user decision

## Task Commits

Each task was committed atomically:

1. **Task 1: Create config/debloat.json with 24H2-audited lists** - `a4a78c6` (feat)
2. **Task 2: Refactor debloat.psm1 to config-driven architecture with keep-list safety** - `c4587ec` (feat)

## Files Created/Modified
- `config/debloat.json` - Externalized removal (42), wildcard (15), and keep (14) lists for debloat module
- `modules/debloat.psm1` - Config-driven debloat module with Get-DebloatConfig, keep-list validation, and Deprovisioned registry keys

## Decisions Made
- ScreenSketch and WindowsCamera moved to keep list (were in removal list in original code, user decided to keep them)
- Added 4 new apps to removal list for 24H2: Clipchamp.Clipchamp, Microsoft.Todos, MSTeams, MicrosoftCorporationII.QuickAssist
- Added Microsoft.GamingApp to removal list (separate from GamingServices, both removed per user preference for Steam/Battle.net only)
- Added 2 new wildcard patterns: *TikTok*, *LinkedIn* (OEM promotional apps seen on retail hardware)
- Added *Flipboard* to wildcards (was in original code, retained)

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
- PowerShell (pwsh) is not available in WSL2 environment; verification scripts were adapted to Node.js equivalents. This does not affect the PowerShell module code itself, which will run on Windows.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- config/debloat.json is ready for Plan 02 to build upon (Copilot/Widgets/Cortana layered removal)
- debloat.psm1 config-driven architecture is established; Plan 02 will rewrite the remaining functions (Disable-CortanaAndSearch, Suppress-Notifications) with enhanced 24H2 patterns
- Module still exports only Invoke-Debloat; no API changes for orchestrator

## Self-Check: PASSED

- config/debloat.json: FOUND
- modules/debloat.psm1: FOUND
- 02-01-SUMMARY.md: FOUND
- Commit a4a78c6: FOUND
- Commit c4587ec: FOUND

---
*Phase: 02-debloating*
*Completed: 2026-02-24*
