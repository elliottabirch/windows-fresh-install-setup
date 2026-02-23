# Windows Fresh Install Setup

## What This Is

A version-controlled repository of PowerShell scripts, configuration files, and checklists that restore two Windows desktop PCs to a honed, debloated state after a fresh Windows install. Covers program installation, Windows debloating, registry tweaks, power user settings, and re-registration of programs installed on non-C: drives.

## Core Value

After running the setup scripts on a fresh Windows install, the machine is 90% functional — programs installed, bloat removed, settings applied — with a clear checklist for the remaining manual steps.

## Requirements

### Validated

<!-- Shipped and confirmed valuable. -->

(None yet — ship to validate)

### Active

<!-- Current scope. Building toward these. -->

- [ ] Windows debloating scripts (Cortana, Bing Search, Copilot, Widgets, telemetry, preinstalled bloatware removal)
- [ ] Power user registry tweaks (classic context menus, file extensions visible, etc.)
- [ ] Automated program installation via package manager (winget/chocolatey) for C:-installed programs
- [ ] Re-registration scripts for E:\Utilities programs (PATH, file associations, registry entries)
- [ ] Driver installation checklist/scripts (AMD chipset, NVIDIA GPU, Focusrite DAC, Creative Sound Blaster)
- [ ] Gaming optimization settings (GPU driver config, Windows game mode, power plan)
- [ ] WoW development environment prerequisites (Lua runtime, VS Code, AHK v2, Node.js, Python, C++ build tools)
- [ ] Photography tool restoration (IMatch, Lightroom Classic, darktable — re-registration or reinstall guidance)
- [ ] Steam and game launcher restoration (Steam, Battle.net, Epic Games)
- [ ] Configuration backup/restore for key applications (VS Code settings, browser profiles, etc.)
- [ ] Hardware-specific peripheral setup (Logitech G Hub, Razer Synapse, SteelSeries GG, Azeron)
- [ ] Checklist for manual installation steps (Adobe Creative Cloud, licensed software, complex installers)
- [ ] Same config works for both desktops (main rig and portable gaming rig)

### Out of Scope

<!-- Explicit boundaries. Includes reasoning to prevent re-adding. -->

- Multiple Windows user profiles — no workflow conflicts between use cases, single account is sufficient
- Full dev environment setup scripts — separate config scripts already exist for that; this repo handles prerequisites only
- Game data/save backup — games are on D:/E: drives and survive C: reinstall
- Mobile/laptop considerations — both machines are desktops
- Automated Windows installation (unattended install, custom ISO) — focus is post-install setup

## Context

**Hardware:**
- 2 similar AMD/NVIDIA desktop PCs (main gaming rig + portable gaming rig)
- AMD Ryzen CPU, NVIDIA GPU, ASUS ROG motherboard
- Focusrite audio interface (DAC), Creative Sound Blaster sound bar
- Multiple peripherals: Logitech, Razer, SteelSeries, Azeron

**Drive layout:**
- C: — Windows + standard program installs (wiped on reinstall)
- D: — Games, Photos (Lightroom library), Vortex Mods (survives reinstall)
- E: — Utilities (portable apps, see E:\Utilities), Code projects, OBS Recordings (survives reinstall)

**E:\Utilities programs (need re-registration after reinstall):**
darktable, DBeaver, FanControl, HWiNFO64, IMatch, Microsoft VS Code, MSI Afterburner, OBS Studio, RivaTuner Statistics Server, SimC, TradeSkillMaster Application, VLC, ZeroBrane, and others.

**Use cases (single account, no profile switching):**
1. WoW addon development — Lua, AHK v2 scripts (WoW-specific), VS Code
2. SimC development — C++ (simc), Python (simc-ga-optimizer)
3. Photography — IMatch, Lightroom Classic, darktable
4. Gaming — Steam, Battle.net, Epic Games, performance optimization
5. General power user — web browsing, file management, utilities

**Windows power user QoL research needed:**
- Classic/full right-click context menu (Windows 11 defaults to truncated menu)
- Windows Explorer enhancements (tabs, better navigation, removing clutter like Gallery/Home)
- Taskbar improvements (ungrouping, smaller icons, clock on all monitors)
- Start menu cleanup (remove recommendations, ads, suggested apps)
- Privacy/telemetry hardening beyond basic debloating
- What the gamer/power user community is currently recommending (Chris Titus WinUtil, O&O ShutUp10, etc.)
- Registry tweaks and Group Policy settings that experienced users apply
- Which Windows features to disable vs keep (Hyper-V, WSL, Windows Sandbox, etc.)

**Current installed program audit captured** — full registry export and UWP app list available for categorization during requirements phase.

## Constraints

- **Automation level**: Hybrid — automate what's scriptable, checklist what requires manual intervention (license activation, logins, complex installers like Adobe)
- **Debloating aggressiveness**: Aggressive — disable telemetry, remove Copilot/Widgets/Cortana/Bing, strip unused Windows features, accept minor risk
- **Multi-machine**: Scripts must work on both desktops without machine-specific hardcoding
- **Non-destructive to other drives**: Scripts must never modify D: or E: drive contents, only re-register/re-link programs
- **Idempotent**: Scripts should be safe to run multiple times without side effects

## Key Decisions

<!-- Decisions that constrain future work. Add throughout project lifecycle. -->

| Decision | Rationale | Outcome |
|----------|-----------|---------|
| Single Windows account (no profiles) | No workflow conflicts between use cases | — Pending |
| Aggressive debloating | User wants honed base state, accepts risk | — Pending |
| Hybrid automation | Some installs require manual steps (Adobe, licenses) | — Pending |
| Same config for both PCs | Similar hardware, same use cases | — Pending |
| PowerShell as primary scripting language | Native to Windows, no additional dependencies on fresh install | — Pending |
| Pull framework from windows-dev-setup | Existing repo has battle-tested orchestrator, module system, idempotent registry helpers, checkpoint/resume, and comprehensive hardening module covering ~60% of debloating/privacy/UI requirements. No sense rebuilding. | — Pending |
| Dotfiles stay in windows-dev-setup | Separation of concerns — this repo is system-level setup, that repo is dev environment config. Referenced in checklists. | — Pending |

---
*Last updated: 2026-02-22 after windows-dev-setup audit*
