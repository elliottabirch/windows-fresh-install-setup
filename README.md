# Windows Fresh Install Setup — DEPRECATED

> **This repository is deprecated and archived (read-only).**
>
> Its contents were imported, with full history, into the **homelab monorepo**
> under [`fresh-install/`](https://github.com/elliottabirch/homelab/tree/master/fresh-install).
> All further changes happen there — this repo is no longer maintained and must
> not be committed to. Local clone: `~/code/homelab` / `C:\code\homelab`.

---

Automated Windows 11 post-install configuration. Strips bloatware, disables telemetry, applies UI preferences, installs programs, re-registers E: drive portable apps, tunes gaming performance, and defends changes against Windows Update.

## Prerequisites

- Windows 11 24H2
- Administrator rights
- PowerShell 5.1+
- E: drive for full functionality (edrive and config-backup modules skip gracefully without it)

## Quick Start

```powershell
# Menu mode -- presents interactive module selection
.\setup.ps1

# Run all -- select option 0 at the menu to execute all modules in dependency order

# Resume after reboot/interruption -- continues from last completed module
.\setup.ps1 -Resume
```

The script self-elevates to administrator if not already running elevated. A system restore point is created automatically before any module runs.

In menu mode, each module is listed with its current status (DONE/SKIP/FAIL). Select a module by number or enter `0` to run all modules sequentially in dependency order. Enter `Q` to quit.

## Module Execution Order

Modules execute in `order` sequence. Dependencies are enforced at runtime -- the orchestrator warns if a dependency has not completed and prompts to continue or abort.

| Module | Order | Phase | Description | Dependencies |
|--------|-------|-------|-------------|--------------|
| config-backup | 5 | 8 | Registry backup, AppData restore from E: drive | none |
| debloat | 10 | 2 | Remove bloatware, Copilot, Widgets, Cortana, Bing, OneDrive | none |
| privacy | 20 | 3 | Disable telemetry, tracking, advertising, Spotlight | none |
| ui-tweaks | 30 | 4 | Classic context menu, Explorer/Start/Taskbar cleanup, Edge policies, dark mode | debloat |
| install | 40 | 5 | WinGet bootstrap, bulk package install from packages.json | debloat |
| edrive | 50 | 6 | PATH, Defender exclusions, shortcuts, startup for E:\Utilities apps | install |
| gaming | 60 | 7 | VBS/HVCI, power plan, services, registry tweaks, NVIDIA DRS | install |
| remediation | 80 | 9 | Scheduled task to re-apply changes after Windows Update | debloat, privacy, ui-tweaks |

Config-backup runs first (order 5) to capture clean registry state before debloat/privacy/UI changes modify it.

## Config Files

| File | Purpose | When to Edit |
|------|---------|--------------|
| config/modules.json | Module registry and execution order | Rarely (only to add/remove modules) |
| config/debloat.json | AppX packages to remove and keep lists | When new bloatware appears in Windows updates |
| config/packages.json | WinGet package list for C: drive installs | When adding/removing programs |
| config/edrive.json | E:\Utilities app manifest with flags (PATH/Shortcut/Startup/Defender/Uninstall) | When adding/removing E: drive apps |
| config/appdata-backup.json | AppData paths for backup/restore per application | When adding apps with config in AppData |

All modules read their config JSON at entry. To change behavior, edit the config file -- not the module code.

## Checklists

Interactive checklists displayed via `scripts/Invoke-Checklist.ps1`. Some checklists are triggered automatically by their parent module (gaming triggers nvidia-gaming.md and game-launchers.md); others are run manually after setup.

| File | Phase | Description |
|------|-------|-------------|
| checklists/drivers.md | 5 | Chipset, GPU, audio, and peripheral drivers with install order |
| checklists/wow-dev-prereqs.md | 5 | Lua, AHK v2, Node.js, Python, C++ build tools for WoW addon dev |
| checklists/manual-installs.md | 5 | Programs without winget IDs or needing manual download |
| checklists/asus-motherboard.md | 5 | ASUS motherboard software (Armoury Crate, AI Suite, BIOS updates) |
| checklists/nvidia-gaming.md | 7 | NVIDIA Control Panel settings and DRS restore |
| checklists/game-launchers.md | 7 | Steam, Battle.net, Epic library paths on D:\Games |
| checklists/peripherals.md | 8 | Logitech G Hub, SteelSeries GG, Azeron setup |
| checklists/licensed-software.md | 8 | Adobe CC, IMatch, Lightroom, darktable activation |
| checklists/account-logins.md | 8 | Cloud sync sign-ins (browser, VS Code, Steam, etc.) |

## Test VM

See [test/README.md](test/README.md) for Hyper-V test VM setup and deployment workflow. Expected module behavior on the VM (which actions produce DONE vs SKIP due to VM limitations) is documented in [test/EXPECTATIONS.md](test/EXPECTATIONS.md).

The test VM uses a clean Windows 11 24H2 install with no E: drive and no physical GPU, so edrive and NVIDIA-specific actions will SKIP -- this is expected and validates graceful degradation.

## Architecture

**Orchestrator pattern.** `setup.ps1` reads `config/modules.json`, sorts modules by `order`, resolves dependencies, and runs each module. Phase banners group modules visually. The menu supports running individual modules with dependency warnings.

**Module pattern.** Each `.psm1` in `modules/` exports one `Invoke-*` function. Modules use `Set-RegistryTweak` from `lib/registry.psm1` for registry changes and follow an idempotent check-then-apply pattern -- running a module twice produces the same result with no errors.

**Config-driven.** Modules read their JSON config at entry (e.g., `debloat.psm1` reads `config/debloat.json`). Package lists, app manifests, and removal targets are all version-controlled JSON, not hardcoded values.

**Status output.** Every action prints a bracketed status tag: `[ DONE ]` (applied), `[ SKIP ]` (already done or not applicable), `[ FAIL ]` (error), `[ INFO ]` (informational). Module summaries show done/skipped/failed counts.

**Restore point.** Created once by `setup.ps1` before any module runs. Bypasses the 24-hour creation frequency limit via registry override.

**Post-update remediation.** `remediation.psm1` registers a CIM event-triggered scheduled task that monitors Windows Update Event ID 19. When triggered, it checks and re-applies debloat, privacy, and UI changes that Windows Update may revert. Uses a lockfile for debounce and toast notifications to inform the user.

**Resume support.** `.\setup.ps1 -Resume` reads checkpoint state from `lib/checkpoint.psm1` to skip already-completed modules, useful after a reboot mid-setup. The checkpoint state is cleaned up on resume.

**Lib modules:**

- `lib/common.psm1` -- Status output (`Write-Status`), module error handling, command/app existence checks
- `lib/registry.psm1` -- `Set-RegistryTweak` and `Test-RegistryValue` for idempotent registry operations
- `lib/menu.psm1` -- Interactive module selection menu
- `lib/checkpoint.psm1` -- Resume state persistence across reboots
