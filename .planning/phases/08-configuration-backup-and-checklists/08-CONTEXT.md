# Phase 8: Configuration Backup and Checklists - Context

**Gathered:** 2026-02-25
**Status:** Ready for planning

<domain>
## Phase Boundary

Restore application configs from E:\Backups, export registry backups before changes, and create checklists for manual steps (peripherals, licensed software, account logins). Bidirectional: backup current configs for future restores, and restore from E: backup on fresh installs.

</domain>

<decisions>
## Implementation Decisions

### Config restore scope
- Automated copy from E:\Backups into AppData — script reads a JSON manifest mapping backup paths to destinations
- Bidirectional: manifest supports both "backup" direction (AppData → E:\Backups) and "restore" direction (E:\Backups → AppData)
- Researcher should investigate which installed apps (from packages.json, edrive.json, checklists) store configs in AppData
- Restore before first app launch to prevent default configs from overwriting user settings
- Idempotent — skip if target already exists

### Registry backup strategy
- Dedicated pre-flight backup.psm1 module that runs before any other modules in the orchestrator
- Export all three hives: HKCU, HKLM\SOFTWARE, HKLM\SYSTEM\CurrentControlSet
- Store .reg files at E:\Backups\Registry (e.g., E:\Backups\Registry\HKCU_2026-02-25.reg)
- Timestamped filenames for versioning (keeps history)
- Fallback: if E: drive absent, write to backups/ folder in the repo instead

### Manual checklist coverage
- **Peripheral software** (3 apps): Logitech G Hub, SteelSeries GG, Azeron — no Razer
- **Licensed software** (4 apps): Adobe Creative Cloud, IMatch, Lightroom, darktable
- **Account logins/sync**: Single checklist (account-logins.md) covering browser, VS Code, Steam, Battle.net, Epic, and any other apps needing sign-in
- All checklists use Invoke-Checklist.ps1 H2 format

### Backup source location
- Top-level backup directory: E:\Backups
- App configs: E:\Backups\{AppName}\ (subfolders per app)
- Registry backups: E:\Backups\Registry\ (timestamped .reg files)
- NVIDIA DRS: E:\Backups\NVIDIA\Drs\ (already established by Phase 7)
- E:\Backups does not exist yet — backup direction creates the structure and populates it
- Restore direction reads from existing E:\Backups structure

### Claude's Discretion
- Which specific AppData paths to include in the config manifest (based on research)
- Config manifest JSON schema design
- backup.psm1 function decomposition
- Checklist step ordering and content for peripherals, licensed apps, and account logins
- Whether to split backup and restore into separate modules or keep in one

</decisions>

<specifics>
## Specific Ideas

- Follows existing module pattern: config-driven, Write-Status output, Write-ModuleSummary, called by orchestrator
- backup.psm1 runs FIRST in orchestrator order (before debloat, privacy, etc.) to capture clean registry state
- Config manifest should be a JSON file in config/ directory (like edrive.json, packages.json)
- Bidirectional design: same manifest serves both backup (pre-reinstall) and restore (post-reinstall)
- E:\Backups is the unified backup location for everything: app configs, registry, NVIDIA DRS

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope

</deferred>

---

*Phase: 08-configuration-backup-and-checklists*
*Context gathered: 2026-02-25*
