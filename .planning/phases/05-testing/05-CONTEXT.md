# Phase 5: Program Installation - Context

**Gathered:** 2026-02-24
**Status:** Ready for planning

<domain>
## Phase Boundary

Bootstrap winget on a fresh Windows 11 install, bulk-install C: drive programs from a version-controlled package list (config/packages.json), and provide interactive checklists with auto-download for drivers and prerequisites that require manual installation. The package list is derived from the current machine inventory in `program-discovery.md` — the user will mark items Y/C/N/E before planning begins.

</domain>

<decisions>
## Implementation Decisions

### Package list format
- Single JSON file (`config/packages.json`) with categorized groups (browsers, dev-tools, communication, etc.)
- Same pattern as `config/debloat.json` — version-controlled, easily editable
- Each package entry includes a winget ID and can declare explicit dependencies via `depends_on`
- Categories are ordered logically but the dependency graph drives actual install order

### Install behavior
- Interactive mode — let each installer show its own UI (no `--silent` flag)
- Do NOT auto-accept license agreements — let winget prompt for each
- Sequential installation — one package at a time, no parallelism
- Explicit dependency resolution — packages can declare `depends_on` pointing to other package IDs; script resolves topological order

### Failure handling
- On failure: log the error, show FAIL status, continue to next package
- If a dependency fails, skip all packages that depend on it
- After all packages: list failures and prompt "Retry these N packages?"
- Module is idempotent — rerunning skips already-installed packages

### Checklist format
- Both: Markdown reference docs in repo AND an interactive PowerShell script
- Interactive script reads from the markdown docs
- For each checklist step: auto-download the installer where a direct URL exists, then walk through running each with confirmation
- Separate checklists for: drivers, dev prerequisites, peripheral software (exact contents determined by user's program-discovery.md markings)

### Claude's Discretion
- Winget bootstrap implementation details (App Installer detection, fallback approach)
- Exact JSON schema for packages.json (as long as it supports categories, winget IDs, and depends_on)
- How to detect if a package is already installed (winget list parsing vs exit codes)
- Checklist markdown structure and interactive script UX details

</decisions>

<specifics>
## Specific Ideas

- Program inventory captured from current machine via `winget list` — see `program-discovery.md` in this phase directory
- User will mark each program as Y (winget), C (checklist), N (skip), or E (E: drive portable) before planning
- Node.js should use Volta (not direct install) per CLAUDE.md conventions
- Python uses pyenv in WSL2 but Windows-side Python versions are installed via winget
- Overwolf sub-apps (CurseForge, RaiderIO, Warcraft Logs, etc.) are managed by Overwolf itself — only Overwolf needs to be in the install list
- Battle.net has no winget ID — goes in checklist
- Many Creative/audio apps have no winget ID — likely checklist items
- Adobe Lightroom Classic is installed via Creative Cloud, not standalone

</specifics>

<deferred>
## Deferred Ideas

- E: drive portable app registration (PATH, Defender exclusions, startup entries) — Phase 6
- Gaming optimization and GPU settings — Phase 7
- Config backup/restore from E: drive — Phase 8
- Peripheral software detailed configuration (Logitech profiles, Razer profiles) — Phase 8 checklists

</deferred>

---

*Phase: 05-program-installation*
*Context gathered: 2026-02-24*
