# Phase 1: Framework Adaptation - Context

**Gathered:** 2026-02-22
**Status:** Ready for planning

<domain>
## Phase Boundary

Adapt the pulled orchestrator and module system from windows-dev-setup for this repo's scope. Split the monolithic hardening module into phase-aligned modules, restructure the repo layout, establish idempotency patterns, create restore point logic, and register all planned modules. After this phase, the framework is ready to host real module implementations in subsequent phases.

**Requirements:** FRMW-01, FRMW-02, FRMW-03, CONF-01, UPDT-03

</domain>

<decisions>
## Implementation Decisions

### Module splitting strategy
- Split `hardening.psm1` into 3 modules aligned with roadmap phases:
  - `debloat.psm1` — bloatware removal, OneDrive removal, Copilot, Widgets, Cortana, Bing, silent app installs, notification suppression (Phase 2 + NOTF requirements)
  - `privacy.psm1` — telemetry, DiagTrack, advertising ID, activity history, location tracking, speech/inking, Spotlight, Delivery Optimization, telemetry scheduled tasks (Phase 3)
  - `ui-tweaks.psm1` — context menu, Explorer defaults, Start menu, taskbar, Edge suppression, dark mode (Phase 4)
- Split happens during Phase 1 — code is reorganized but NOT extended yet (extensions happen in their respective phases)
- Create stub modules for ALL new modules that will be built in later phases (install.psm1, edrive.psm1, gaming.psm1, config-backup.psm1, remediation.psm1)
- Each stub exports its `Invoke-<Name>` function with a placeholder body that outputs `[INFO] Not yet implemented`
- All stubs registered in `modules.json` from day one so the menu shows the full module list
- Extract `Set-RegistryTweak` and `Test-RegistryValue` from hardening.psm1 into a new `lib/registry.psm1` shared helper module (these are used by every module, not just hardening)

### Execution flow
- Keep interactive menu as secondary path for running individual modules
- Add "Run All" option as the primary path — executes all modules in prescribed order
- Enforce execution order: modules declare dependencies, orchestrator blocks a module from running if its prerequisites haven't completed in the current session
- Add phase banners between module groups during run-all (e.g., `=== Phase 2: Debloating ===`) for visual grouping
- Keep existing `[DONE]`/`[SKIP]`/`[FAIL]`/`[INFO]` per-action output format from `Write-Status`
- Keep `Write-ModuleSummary` post-module summary

### Repo restructure
- Flatten directory structure: move from `windows/` prefix to repo root
  - `windows/setup.ps1` → `setup.ps1`
  - `windows/lib/` → `lib/`
  - `windows/modules/` → `modules/`
- Config lives per-module: each module's data (bloatware list, package list, app manifest) lives next to the module or in a `config/` directory with clear naming
- Checklists are markdown files at repo root (e.g., `CHECKLIST-DRIVERS.md`, `CHECKLIST-PERIPHERALS.md`)
- Keep `setup.cmd` as the user-facing entry point (double-click to run)
- Remove `windows/` directory entirely after flattening

### Stripping old code
- Full cleanup of all pulled code:
  - Rename title strings, remove "dev setup" references, update to "Windows Fresh Install Setup"
  - Remove all macOS references and cross-platform conditionals
  - Remove `setup.sh` entirely (bash setup script for macOS)
  - Remove `stub.psm1` once real stubs exist for all modules
  - Remove `stub-macos` and `stub-windows` entries from modules.json
- Xbox Game Bar: KEEP in the bloatware removal list — user confirmed they use ShadowPlay/RTSS instead and consider Xbox Game Bar bloatware
- Existing bloatware app list in hardening.psm1 is kept as-is during the split (completeness review happens in Phase 2)

### Claude's Discretion
- Exact reboot checkpoint placement (which modules need reboots between them)
- Internal code organization within each split module (helper function naming, ordering)
- Exact dependency declaration format in modules.json (could be a `depends` array or `order` integer)
- Whether to keep checkpoint.psm1 as-is or simplify it for this repo's needs

</decisions>

<specifics>
## Specific Ideas

- The run-all flow should feel like a single automated pipeline — user kicks it off and walks away, coming back to a configured machine
- Phase banners during run-all give clear progress indication without requiring a GUI
- Module stubs prevent "module not found" errors if someone runs the orchestrator before all phases are implemented
- `Set-RegistryTweak` is the workhorse function — used by nearly every module, so extracting it to shared lib early prevents import tangles later

</specifics>

<deferred>
## Deferred Ideas

- None — discussion stayed within phase scope

</deferred>

---

*Phase: 01-framework-adaptation*
*Context gathered: 2026-02-22*
