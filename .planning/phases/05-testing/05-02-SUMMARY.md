---
phase: 05-testing
plan: 02
subsystem: checklists
tags: [powershell, markdown, drivers, winget, interactive-script, wow-dev]

# Dependency graph
requires:
  - phase: 01-framework-adaptation
    provides: Project structure with scripts/ directory and PowerShell conventions
provides:
  - Driver installation checklist with ordered download URLs (AMD, NVIDIA, Focusrite, Creative)
  - WoW dev prerequisites checklist with winget commands and verification steps
  - Interactive checklist runner script (Invoke-Checklist.ps1) that parses markdown format
affects: [05-program-installation, 06-portable-apps, 07-gaming-optimization]

# Tech tracking
tech-stack:
  added: []
  patterns: [parseable-markdown-checklists, interactive-powershell-runner]

key-files:
  created:
    - checklists/drivers.md
    - checklists/wow-dev-prereqs.md
    - scripts/Invoke-Checklist.ps1
  modified: []

key-decisions:
  - "Checklist markdown uses H2 numbered headers with bold-label fields (Download/Command/Action/Verify/Notes) for machine parseability"
  - "Invoke-Checklist.ps1 is standalone (no lib/common.psm1 dependency) with its own display helpers"
  - "Driver URLs point to stable landing pages, not version-specific download links"

patterns-established:
  - "Parseable markdown checklist format: ## N. Step Name with **Label:** value fields"
  - "Interactive script reads markdown docs as data source (docs = config)"

requirements-completed: [INST-04, MANL-01, MANL-05]

# Metrics
duration: 2min
completed: 2026-02-24
---

# Phase 5 Plan 02: Program Installation Checklists Summary

**Driver and WoW dev prerequisites checklists with interactive PowerShell runner that parses markdown format for step-by-step guided installation**

## Performance

- **Duration:** 2 min
- **Started:** 2026-02-24T20:58:08Z
- **Completed:** 2026-02-24T21:00:36Z
- **Tasks:** 2
- **Files created:** 3

## Accomplishments
- Driver installation checklist with 4 drivers in correct install order (chipset first for bus init, GPU second, audio last) with stable download page URLs
- WoW dev prerequisites checklist with 5 tools (Lua, AHK v2, Volta/Node.js, Python, C++ Build Tools) including winget commands and verification steps
- Interactive checklist runner script that parses either markdown file, opens URLs in browser, executes winget commands, and tracks completion/skip/fail status

## Task Commits

Each task was committed atomically:

1. **Task 1: Create driver and WoW dev prerequisites checklists** - `ec2e669` (feat)
2. **Task 2: Create interactive checklist runner script** - `7eca85f` (feat)

## Files Created/Modified
- `checklists/drivers.md` - Driver installation reference with AMD Chipset, NVIDIA GPU, Focusrite, Creative Sound Blaster in correct install order
- `checklists/wow-dev-prereqs.md` - WoW dev prerequisites reference with winget IDs and verification steps for Lua, AHK v2, Volta, Python, C++ Build Tools
- `scripts/Invoke-Checklist.ps1` - Interactive checklist runner that parses markdown H2 sections and walks through each step with browser/command support

## Decisions Made
- Used consistent parseable markdown format (H2 numbered headers + bold-label fields) so the script and humans both benefit from the same docs
- Made Invoke-Checklist.ps1 standalone (no dependency on lib/common.psm1) since it is a utility script, not a module
- Linked to stable download pages (not versioned installer URLs) per research recommendation -- URLs change with every driver release
- Driver install order follows community best practice: chipset first (bus initialization), GPU second (PCIe), audio interfaces last (USB/PCIe)

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- Checklists are ready for use on a fresh Windows install
- Interactive runner can be invoked standalone or integrated into the setup menu as a future enhancement
- The parseable markdown format established here can be reused for additional checklists (e.g. peripheral software in Phase 8)

## Self-Check: PASSED

All 3 files exist. Both commit hashes verified (ec2e669, 7eca85f).

---
*Phase: 05-testing*
*Completed: 2026-02-24*
