---
phase: 01-framework-adaptation
plan: 01
subsystem: infra
tags: [powershell, registry, modules-json, repo-structure]

# Dependency graph
requires:
  - phase: none
    provides: "First plan in first phase -- no prior dependencies"
provides:
  - "Flat repo layout (setup.ps1, lib/, modules/, config/ at root)"
  - "lib/registry.psm1 shared helper (Set-RegistryTweak, Test-RegistryValue)"
  - "modules.json v2 with all 8 modules registered with dependency graph"
  - "setup.cmd entry point targeting root setup.ps1"
affects: [01-framework-adaptation, 02-debloating, 03-privacy-telemetry, 04-ui-quality-of-life]

# Tech tracking
tech-stack:
  added: []
  patterns: [shared-registry-helpers, module-dependency-graph, flat-repo-layout]

key-files:
  created:
    - lib/registry.psm1
    - setup.ps1
    - lib/checkpoint.psm1
    - lib/menu.psm1
    - modules/hardening.psm1
    - modules/stub.psm1
  modified:
    - lib/common.psm1
    - config/modules.json
    - setup.cmd

key-decisions:
  - "Moved Test-RegistryValue to registry.psm1 alongside Set-RegistryTweak to keep the pair together and reduce cross-module coupling"
  - "Used both order integer and depends array in modules.json v2 for simple sorting with explicit dependency validation"

patterns-established:
  - "Shared registry helpers: lib/registry.psm1 exports Set-RegistryTweak and Test-RegistryValue, loaded by orchestrator into session scope"
  - "Module registry v2: modules.json with id, name, group, phase, order, depends, script, function, requiresAdmin per module"
  - "Flat repo layout: all scripts at root level, no windows/ prefix"

requirements-completed: [FRMW-01, FRMW-02]

# Metrics
duration: 3min
completed: 2026-02-23
---

# Phase 1 Plan 01: Flatten Repo Structure and Module Registry Summary

**Flattened repo from windows/ prefix to root layout, extracted Set-RegistryTweak and Test-RegistryValue into lib/registry.psm1, and created modules.json v2 with all 8 modules and dependency graph**

## Performance

- **Duration:** 3 min
- **Started:** 2026-02-23T11:38:57Z
- **Completed:** 2026-02-23T11:41:27Z
- **Tasks:** 2
- **Files modified:** 10

## Accomplishments
- Flattened directory structure from windows/ prefix to repo root (setup.ps1, lib/, modules/)
- Extracted Set-RegistryTweak and Test-RegistryValue into shared lib/registry.psm1 with proper doc comments and mandatory parameters
- Created modules.json v2 with all 8 modules, dependency chains, phase/order fields
- Updated setup.cmd entry point to target root setup.ps1
- Removed windows/ directory entirely

## Task Commits

Each task was committed atomically:

1. **Task 1: Flatten repo structure and extract registry helpers** - `b1277b5` (feat)
2. **Task 2: Create modules.json v2 with complete module registry** - `e86b22a` (feat)

## Files Created/Modified
- `setup.ps1` - Main orchestrator (moved from windows/setup.ps1)
- `lib/common.psm1` - Shared helpers minus Test-RegistryValue (moved and updated)
- `lib/registry.psm1` - New shared registry helpers (Set-RegistryTweak, Test-RegistryValue)
- `lib/menu.psm1` - Menu display (moved from windows/lib/)
- `lib/checkpoint.psm1` - Reboot checkpoint logic (moved from windows/lib/)
- `modules/hardening.psm1` - Hardening module (moved from windows/modules/)
- `modules/stub.psm1` - Test stub module (moved from windows/modules/)
- `config/modules.json` - Module registry v2 with 8 modules
- `setup.cmd` - Entry point updated to root setup.ps1
- `lib/README.md` - Removed (no longer relevant)

## Decisions Made
- Moved Test-RegistryValue to registry.psm1 alongside Set-RegistryTweak, keeping the registry helper pair together and reducing coupling with common.psm1
- Used both `order` integer (primary sort key) and `depends` array (validation) in modules.json v2, matching the recommended pattern from RESEARCH.md

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered
None

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- Flat repo structure is in place for Plan 02 (hardening split, stubs, orchestrator rewrite)
- lib/registry.psm1 is ready for all modules that need registry tweaks
- modules.json v2 defines the complete module list for orchestrator rewrite in Plan 02
- setup.ps1 and menu.psm1 content not yet updated (path references still use old layout) -- that is Plan 02 scope

## Self-Check: PASSED

All 9 created/modified files verified on disk. Both task commits (b1277b5, e86b22a) verified in git log.

---
*Phase: 01-framework-adaptation*
*Completed: 2026-02-23*
