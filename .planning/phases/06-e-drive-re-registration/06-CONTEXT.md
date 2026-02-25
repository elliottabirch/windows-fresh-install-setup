# Phase 6: E: Drive Re-Registration - Context

**Gathered:** 2026-02-25
**Status:** Ready for planning

<domain>
## Phase Boundary

Register portable applications from E:\Utilities on a fresh Windows install so they appear in Start Menu search, show in Add/Remove Programs, auto-start on boot (where needed), and have Defender exclusions (where needed). Config-driven approach with per-app flags. Fallback mechanism when E: drive is absent.

</domain>

<decisions>
## Implementation Decisions

### App discovery & inventory
- Config file approach (JSON, like packages.json) — single source of truth for all E: drive apps
- E:\Utilities is organized in nested subfolders — config specifies relative path per app
- Registration flags per app: M (Start Menu shortcut), S (Startup), D (Defender exclusion), U (Uninstall registry)
- P (PATH) flag removed — user doesn't need CLI tools on PATH from E: drive
- Start Menu shortcuts: `.lnk` files in `C:\ProgramData\Microsoft\Windows\Start Menu\Programs\` for system-wide searchability
- Uninstall registry entries: `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\{AppName}` for Add/Remove Programs visibility
- Discovery list in `edrive-discovery.md` — user marks Y/N and flags per app, then config is built from it
- ~27 active apps identified from E:\Utilities, ~10 old/skip items

### Deduplication with winget/checklists
- Apps that exist on E:\Utilities are removed from packages.json and manual-installs.md
- E: drive versions take priority over winget installs for: DBeaver, VS Code, darktable, DupeGuru
- E: drive versions take priority over checklists for: VLC, OBS, FanControl, MSI Afterburner, RTSS, Core Temp, IMatch, Creative Sound Blaster Connect 2
- Todo captured for cleanup: `.planning/todos/pending/2026-02-25-deduplicate-e-drive-apps-from-winget-and-checklists.md`

### Fallback when E: drive is absent
- Built into the E: drive module itself — no separate checklist
- Each app config entry has optional `fallback` field with `winget` ID or `url`
- When E:\Utilities (or specific app folder) doesn't exist, collect into "missing" list
- After processing all apps, print summary with winget install commands and download URLs
- All registration types (M, S, D, U) skip if app folder missing — consistent behavior

### Startup entry management
- Registry Run key approach: `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Run`
- Plain app name as registry value name (e.g., "FanControl" = "E:\Utilities\FanControl\FanControl.exe")
- User will mark which apps need S flag in the discovery list
- Skip creating Run keys for missing apps (fallback report covers the gap)

### Defender exclusion scope
- Folder path exclusions only (not process exclusions)
- Covers the entire app folder (exe + driver/DLL files)
- Only create exclusions if the app folder exists on disk
- Limited to hardware monitoring tools: Core Temp, FanControl, HWiNFO64, MSI Afterburner, RTSS
- No other app categories need Defender exclusions

### Claude's Discretion
- Config JSON schema design (field names, nesting structure)
- Module internal architecture (function decomposition)
- Exe discovery within app subfolders (how to locate the main executable)
- Start Menu shortcut creation method (COM WshShell vs New-Object)
- Uninstall registry entry fields (DisplayName, InstallLocation, Publisher, etc.)

</decisions>

<specifics>
## Specific Ideas

- Config pattern should match existing project conventions (packages.json, debloat.json) — JSON config read by PowerShell module
- Fallback summary should show actionable commands (not just "install these"), e.g., `winget install DBeaver.DBeaver.Community`
- Start Menu shortcuts make apps searchable by typing their name in the Start Menu — this is the primary user-facing benefit
- Uninstall registry entries make apps visible in Settings > Apps > Installed Apps
- Hardware monitoring tools (D-flagged) need exclusions because they access ring-0 drivers, SMBus, GPU interfaces

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope

</deferred>

---

*Phase: 06-e-drive-re-registration*
*Context gathered: 2026-02-25*
