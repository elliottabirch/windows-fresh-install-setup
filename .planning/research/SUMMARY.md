# Project Research Summary

**Project:** Windows Fresh Install Setup
**Domain:** Windows post-install automation (debloating, registry tweaks, program re-registration, gaming optimization)
**Researched:** 2026-02-22
**Confidence:** HIGH

## Executive Summary

This project is a personal Windows 11 post-install automation system for two gaming/development desktops. The goal is to reproduce a fully configured system state within 30-60 minutes after a fresh install, replacing hours of manual clicking and eliminating configuration drift between reinstalls. Research across stack, features, architecture, and pitfalls converges on a clear approach: PowerShell 5.1 numbered module scripts backed by JSON config, using winget for package management and well-established community tools (Win11Debloat, O&O ShutUp10++) for debloating. The primary differentiator over existing tools is the E: drive portable app re-registration system — no existing debloat tool addresses what happens to programs living on a drive that survived the reinstall.

The recommended architecture organizes setup into eight numbered PowerShell modules executed by a single orchestrator (setup.ps1). Each module is independently re-runnable via idempotent test-then-set patterns, which is critical because Windows updates actively revert registry tweaks and re-enable telemetry. Machine-specific behavior is handled through JSON config files merged at runtime, with no hardcoded hostnames in scripts. The two hardest technical problems in this domain are: (1) Windows UserChoice hash protection blocking programmatic file associations — direct registry writes are silently reverted, requiring the SetUserFTA utility; and (2) the classic right-click context menu registry hack being deprecated in 24H2 with no drop-in replacement yet settled.

The highest-impact single optimization is disabling VBS/Memory Integrity (5-15% FPS gain on CPU-bound games, up to 20% measured on Ryzen). The highest-risk debloating action is removing the Microsoft Store, which silently breaks winget. The pattern across all pitfalls is consistent: aggressive removal causes cascading failures, while targeted configuration changes with explicit "never remove" lists are safe. Every script must be designed to be safely re-runnable, because Windows Update is an adversary that regularly resets user customizations.

## Key Findings

### Recommended Stack

PowerShell 5.1 is the correct primary scripting target because it ships pre-installed on every Windows 11 machine, requiring zero bootstrapping. PowerShell 7 must itself be installed and is therefore inappropriate as the primary target on a fresh machine. winget is the correct package manager — also pre-installed, it supports declarative `export`/`import` JSON workflows. Win11Debloat (40k GitHub stars) handles the bulk debloating pass with CLI parameters suitable for automation; WinUtil (48k stars) is better used as a secondary verification tool. For E: drive app re-registration, SetUserFTA is the only viable programmatic file association tool — direct registry writes to UserChoice keys are silently reverted and actively blocked by the UCPD driver since February 2024.

**Core technologies:**
- PowerShell 5.1: Primary scripting language — pre-installed, zero dependencies on fresh install
- winget 1.28+: Package manager — pre-installed, supports declarative JSON package lists, ~9,000 packages
- Win11Debloat (Raphire): Debloating engine — 40k stars, CLI-scriptable, handles Copilot/Cortana/Widgets/telemetry
- O&O ShutUp10++: Privacy hardening — portable EXE, export/import settings for consistency across machines
- SetUserFTA: File association management — only tool that handles Windows UserChoice hash protection correctly
- Git: Version control — install early via winget; clone repo to E: drive which survives reinstall

**What NOT to use:**
- Chocolatey as primary package manager (requires separate install; paywalls advanced features)
- PowerShell 7 as primary scripting target (not pre-installed; adds bootstrap dependency)
- WinGet DSC YAML (requires PS7; overkill for 2-machine personal setup)
- IObit, CCleaner, and other "registry cleaner" tools (cause more problems than they solve; often adware-bundled)
- Random debloat scripts from forums (unverified, no undo path, no maintenance)

### Expected Features

**Must have (table stakes) — v1 P1:**
- Bloatware removal — Candy Crush, TikTok, Clipchamp, Cortana, Copilot, Widgets, Bing in Start search, OneDrive
- Privacy and telemetry hardening — DiagTrack service, advertising ID, activity history, telemetry scheduled tasks
- Classic right-click context menu restoration — single most-requested Win11 power user tweak (24H2 caveat: registry method deprecated, fallback needed)
- File Explorer cleanup — file extensions visible, hidden files shown, Gallery/Home/OneDrive nav removal, open to This PC
- Start menu cleanup — Recommended section, sponsored app suggestions
- Taskbar customization — remove Search/Task View/Chat, never combine taskbar buttons, left-align
- VBS/Memory Integrity disable — highest-impact gaming tweak (5-15% FPS); toggle via Settings or registry
- Power plan, Game Mode verify, service optimization (SysMain, DiagTrack, Xbox), SystemResponsiveness registry tweak
- E: drive PATH restoration — critical for daily workflow; portable apps invisible to Windows without it
- Winget bootstrap and bulk C: drive program install — core setup value proposition
- Manual step checklist — drivers, peripherals, licensed software, browser sign-in, VS Code sync
- Automatic restore point creation before any modifications

**Should have (v1.x after core validated) — P2:**
- File association restoration for portable apps — highest complexity (UserChoice hash), highest risk; use SetUserFTA or DISM
- Windows Defender exclusions — FanControl.sys flagged as Trojan by late 2025 Defender builds
- Startup entry creation — FanControl, HWiNFO, MSI Afterburner, RTSS via Task Scheduler/registry Run keys
- Game launcher re-pointing — Steam, Battle.net, Epic library folder re-discovery after reinstall
- NVIDIA profile export/import — GPU settings backup from DRS directory
- App config backup/restore — VS Code extensions list, known AppData config paths per app
- Per-component registry backup — export before each change category, version-controlled .reg files
- DNS-over-HTTPS — Cloudflare 1.1.1.1 via native Windows 11 DoH support

**Defer (v2+) — P3:**
- Post-update remediation scheduled task — triggers on Windows Update Event ID 19, re-applies tweaks; complex, risk of boot loops
- WinGet DSC YAML manifests — wait for DSC 3.0 to mature; plain scripts sufficient now
- Dry-run/preview mode — doubles development effort for every helper function
- Multi-machine config overlays — start with single config; add machine-specific overrides only when divergence proves necessary
- Pre-flight validation — environment checks at script entry

**Anti-features (explicitly do not build):**
- Disabling Windows Update entirely (defer updates, never disable)
- Removing Windows Defender or Firewall (negligible gaming impact; use directory exclusions instead)
- TCP/IP "optimization" tweaks (Nagle, TCPAckFrequency) — debunked snake oil on modern networks
- Aggressive service disablement beyond DiagTrack and SysMain (breaks Update, security, Bluetooth, printing)
- Timer resolution hacks, HPET changes, Spectre/Meltdown mitigation disablement
- Removing Microsoft Store (breaks winget), removing Edge (breaks WebView2 runtime)
- GUI wrapper for scripts (over-engineering for 1 person on 2 machines)

### Architecture Approach

The architecture follows a numbered module pipeline orchestrated by a single `setup.ps1` entry point. Eight numbered modules in `modules/` handle discrete concerns. Shared utility functions live in `lib/` and are dot-sourced at module load time — avoiding formal .psm1 module ceremony, which is unnecessary overhead for a personal setup repo. Configuration is split into `config/shared.json` (95% of settings) and `config/machines/{hostname}.json` (machine-specific overrides), merged at runtime with no hardcoded machine names in scripts. The E: drive re-registration module is data-driven from a `config/e-drive-apps.json` manifest declaring each portable app's registration requirements. Every state-changing operation follows an idempotent test-then-set pattern via a shared `Set-RegistryValue` helper that checks current state before writing.

**Major components:**
1. `setup.ps1` (orchestrator) — loads machine profile, runs selected modules in order, passes merged config via `-Config` parameter
2. `lib/` shared utilities — `Common.ps1`, `Registry.ps1`, `MachineProfile.ps1`, `FileAssociation.ps1`, `PathManager.ps1`; idempotency guards and logging
3. `modules/01-Debloat.ps1` through `modules/08-AppConfig.ps1` — numbered, independently re-runnable modules
4. `config/` directory — JSON-driven: `packages.json` (winget IDs), `e-drive-apps.json` (app manifest), `machines/*.json` (per-machine overrides)
5. `checklists/` directory — `manual-steps.md`, `post-setup-verify.md`, `driver-install.md` for steps that cannot be automated
6. `registry-backups/` directory — exported .reg files for rollback and reference

**Key patterns:**
- Numbered module pipeline — enforces execution order visually; each module independently runnable with `-Phase` parameter
- Idempotent test-then-set — every registry write reads current state before modifying; logs "changed" vs "skipped"
- Machine profile config merging — shared JSON + per-hostname JSON merged at runtime; no hardcoded machine names in script logic
- E: drive app manifest — JSON-driven re-registration; data declares what each app needs, code applies it idempotently
- DryRun mode — every module accepts `-DryRun` switch; logs intended changes without modifying anything

### Critical Pitfalls

1. **Removing Microsoft Store breaks winget** — winget depends on Store-distributed runtime packages (`Microsoft.UI.Xaml`, `Microsoft.DesktopAppInstaller`). Never remove the Store; remove Store apps individually. Verify `winget list` works after every debloating step.

2. **Removing Edge breaks WebView2 Runtime** — WebView2 is a system-level rendering engine used by Office, many Electron apps, and Windows Settings panels. It does not auto-reinstall after removal. Keep Edge installed; unpin it, disable background processes, change default browser, but do not remove it.

3. **Disabling Windows Update infrastructure services** — BITS, Windows Update Medic, and wuauserv must never be disabled. DiagTrack (telemetry uploader) shares infrastructure with update services but is safe to disable independently. Target only DiagTrack for disablement.

4. **Windows Updates silently revert all customizations** — Feature updates re-enable telemetry, restore Copilot/Widgets, reset context menu, restore Bing search. Every script must be idempotent and safely re-runnable. Design for ongoing drift correction, not one-time application.

5. **Registry tweaks that break on Windows version changes** — The classic context menu registry hack is deprecated in 24H2. The classic Alt+Tab registry hack was removed in 24H2. Every tweak function must include OS version guards via `(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').DisplayVersion`. Maintain a compatibility matrix.

6. **Snake oil gaming optimizations** — Spectre/Meltdown mitigation disablement, HPET changes, timer resolution hacks (NtSetTimerResolution), disabling Game Mode, disabling fullscreen optimizations — all either unmeasurable or actively harmful. Apply only tweaks with cited benchmarked impact. Real levers: VBS disable (5-15% FPS), NVIDIA Control Panel settings, AMD PBO + DOCP/EXPO in BIOS.

7. **File association UserChoice hash protection** — Direct registry writes to UserChoice file association keys are silently reverted by Windows since 10 1511. The UCPD driver actively blocks writes to protected protocol associations (http, https, .pdf) since February 2024. Use SetUserFTA or DISM export/import; never raw `reg add` for file associations.

## Implications for Roadmap

Based on the combined dependency graph from FEATURES.md, the module pipeline from ARCHITECTURE.md, and the phase-to-pitfall mapping from PITFALLS.md, the project maps naturally onto eight phases. Debloat must come before install because debloating after app install can strip configurations and shortcuts from newly installed apps. Drivers must precede gaming optimization because NVIDIA Control Panel settings require GPU drivers installed. E: drive re-registration must come after C: drive installs because some winget packages create associations that portable apps need to override.

### Phase 1: Project Foundation and Bootstrap

**Rationale:** Nothing else can run until execution policy is set, admin elevation is confirmed, and shared utility functions exist. This phase is frequently missed and causes "looks done but isn't" failures on fresh installs.
**Delivers:** `setup.ps1` orchestrator with `-Phase` parameter, `lib/` shared utilities (`Registry.ps1`, `Common.ps1`, `MachineProfile.ps1`), `config/shared.json` and `config/machines/` structure, `bootstrap.bat` for execution policy bypass, automatic restore point creation, and logging infrastructure.
**Addresses:** Winget bootstrap timing (asheroto workaround or wait period), restore point creation, admin elevation check
**Avoids:** PowerShell execution policy blocks scripts on fresh install (Pitfall 10 from PITFALLS.md); batch-applying all tweaks without checkpoints

### Phase 2: Debloating and Telemetry Hardening

**Rationale:** Must run before program installation. Debloating first gives a clean slate for Start menu and taskbar customization. Some debloat operations can affect installer behavior if run after.
**Delivers:** `modules/01-Debloat.ps1` with curated UWP app removal list (explicit, version-controlled), telemetry service and scheduled task disablement, Copilot/Widgets/Cortana/Bing removal, privacy registry keys.
**Addresses:** Bloatware removal, privacy/telemetry hardening (all P1 features)
**Avoids:** Removing Microsoft Store (Pitfall 1), removing Edge/WebView2 (Pitfall 2), disabling BITS/wuauserv (Pitfall 3), Xbox Game Bar removal breaking game capture (Pitfall 11)
**Critical requirement:** Explicit "never remove" list for Store, Edge, WebView2, Xbox Game Bar, BITS, wuauserv must be documented before any removal logic is written.

### Phase 3: System UI and Registry Tweaks

**Rationale:** Logically follows debloating; applies power user QoL changes. Groups all registry-based UI customization in one module so re-running after Windows Update hits only this module.
**Delivers:** `modules/02-SystemTweaks.ps1` — classic context menu restoration (with OS version guard and fallback logic), Explorer cleanup, Start menu cleanup, taskbar customization, additional privacy hardening registry keys.
**Addresses:** Classic context menu, File Explorer cleanup, Start menu, taskbar (all P1 features)
**Avoids:** Registry version incompatibility (Pitfall 7) — every tweak must include `DisplayVersion` guard; context menu deprecated in 24H2 requires conditional logic with fallback
**Research flag needed:** Classic context menu 24H2 deprecation needs current workaround validation — Windhawk vs ExplorerPatcher vs alternative registry path needs testing on current build.

### Phase 4: Program Installation (C: Drive)

**Rationale:** Installs all C: drive programs via winget after debloating is complete. Separated from E: drive re-registration because the two have different idempotency patterns (winget list check vs manifest-driven).
**Delivers:** `modules/03-InstallPrograms.ps1`, `config/packages.json` (categorized winget package IDs by type), bulk install with pre-check via `winget list --id` to skip already-installed packages.
**Addresses:** Automated bulk program install (P1), explicit separation of winget-managed (C:) vs manually-managed (E:) programs
**Avoids:** winget upgrade reinstalling E: drive apps to C: drive (Pitfall 9) — packages.json must only contain C: drive programs; E: drive apps explicitly excluded and documented as manually managed.

### Phase 5: E: Drive Portable App Re-Registration

**Rationale:** Runs after C: drive installs to avoid association conflicts. This is the project's primary differentiator — no existing tool addresses this. Requires the most upfront documentation work to build the app manifest.
**Delivers:** `modules/04-EDriveReregister.ps1`, `config/e-drive-apps.json` manifest (per-app registration tiers), `lib/FileAssociation.ps1`, `lib/PathManager.ps1` — PATH additions, App Paths registry entries, Start Menu shortcuts, non-protected file associations, Windows Defender exclusions for flagged apps (FanControl.sys).
**Addresses:** E: drive PATH restoration (P1), Defender exclusions (P2), startup entry creation (P2)
**Avoids:** Incomplete re-registration (Pitfall 8) — manifest must categorize apps into tiers: PATH-only, reinstall-required, portable, complex. Protected protocol associations (http, https, .pdf) go to manual checklist, not script.
**Research flag needed:** Per-app audit of every E:\Utilities program to determine registration tier and specific requirements. This cannot be scripted generically — each app must be individually assessed before the manifest can be built.

### Phase 6: Gaming Optimization

**Rationale:** Depends on GPU drivers being installed (manual prerequisite step). Groups all performance-related changes so they can be documented with benchmark citations and re-run as a unit after updates.
**Delivers:** `modules/06-GamingOptimize.ps1` — VBS/Memory Integrity disable, High Performance power plan (or Ultimate Performance where beneficial), Game Mode verification, service optimization (SysMain where appropriate, Xbox non-essential components), SystemResponsiveness and Win32PrioritySeparation registry tweaks, HAGS enable via registry, NVIDIA DRS profile import from backup.
**Addresses:** Gaming optimization basics (P1 — VBS, power plan, services), NVIDIA profile backup/restore (P2)
**Avoids:** Snake oil optimizations (Pitfall 6) — every tweak must have a benchmark citation; no HPET/Spectre/timer resolution/bcdedit changes; Game Mode and fullscreen optimizations left ON; Hyper-V preserved for WSL (disable VBS/Memory Integrity specifically, not Hyper-V).

### Phase 7: Development Prerequisites

**Rationale:** Lower priority than gaming setup; independent of gaming optimization. Separated from general program install so it can be selectively skipped or re-run.
**Delivers:** `modules/07-DevPrerequisites.ps1` — winget installs for Node.js, Python, Lua runtime, AHK v2, C++ Build Tools (MSVC), WSL configuration, VS Code extensions list export/import guidance.
**Addresses:** WoW dev environment prerequisites (table stakes for owner's workflow), developer tool baseline
**Avoids:** No special pitfall exposure; standard winget installs of known packages with documented IDs.

### Phase 8: App Config Restore and Checklist Generation

**Rationale:** Runs last because it requires programs to be installed first (VS Code sync needs VS Code installed, browser profile guidance needs browser installed). Also generates the final manual steps checklist.
**Delivers:** `modules/08-AppConfig.ps1`, `checklists/manual-steps.md` (dynamically generated from what modules could not automate), `checklists/post-setup-verify.md` (static verification checklist) — app-specific config file restoration from E: backup location, NVIDIA profile import from DRS directory.
**Addresses:** App config backup/restore (P2), game launcher re-pointing (P2), NVIDIA profile import (P2), manual step checklist (P1)
**Avoids:** Running config restore before programs are installed (dependency ordering).

### Phase Ordering Rationale

- Debloat before install is a hard dependency: debloating after program install can strip shortcuts and configurations from newly installed apps.
- UI tweaks directly after debloat: gives a clean taskbar/Start state before new app installs add their entries.
- C: drive install before E: drive re-registration: winget packages may create associations that portable apps need to override.
- GPU drivers (manual) before gaming optimization: NVIDIA Control Panel and DRS profile settings require a driver to be installed.
- Dev prerequisites and app config are independent of each other but both depend on programs being installed.
- All phases are independently re-runnable via `-Phase` parameter: this is a maintenance tool, not a one-shot pipeline. After every Windows feature update, individual phases will be re-run to correct drift.

### Research Flags

Phases requiring deeper research during planning:

- **Phase 3 (System Tweaks):** Classic context menu 24H2 deprecation needs current workaround validation. The registry method is confirmed broken on 24H2+. Windhawk and ExplorerPatcher patch explorer.exe (risky on updates). Research needed on whether a stable alternative exists or whether this becomes a checklist item for 24H2 machines.
- **Phase 5 (E: Drive Re-registration):** Requires manual audit of every E:\Utilities program before scripts can be written. No generic solution exists — registration requirements are per-app. This is the highest-effort research and documentation task in the project.
- **Phase 6 (Gaming Optimization):** NVIDIA Control Panel automation gap needs resolution. NVIDIA CP settings cannot be set via native PowerShell. Options to research: NVIDIA Profile Inspector CLI flags, NvAPIWrapper library, or accept this as a manual checklist item with documented settings.

Phases with standard well-documented patterns (safe to skip research-phase):

- **Phase 1 (Foundation):** Standard PowerShell orchestrator pattern; winget bootstrap timing documented in STACK.md.
- **Phase 2 (Debloating):** Win11Debloat source code is a direct reference implementation. AppxPackage removal patterns are official Microsoft API.
- **Phase 4 (Program Installation):** winget CLI is thoroughly documented by Microsoft. Package list curation is configuration work, not research.
- **Phase 7 (Dev Prerequisites):** Standard winget installs of known, stable packages.

## Confidence Assessment

| Area | Confidence | Notes |
|------|------------|-------|
| Stack | HIGH | Official Microsoft docs for winget, PS5.1, execution policy. Community tools verified via GitHub star counts and active maintenance. SetUserFTA UCPD.sys update (May 2024) confirmed. |
| Features | MEDIUM-HIGH | Table stakes features well-documented across community sources. VBS FPS impact verified via Tom's Hardware benchmarks (RTX 4090) and TheFPSReview (Ryzen 9950X3D). Some gaming registry tweaks are hardware-specific and need per-system benchmarking to validate. |
| Architecture | HIGH | Module pipeline and idempotency patterns verified against multiple reference implementations (Win10-Initial-Setup-Script, windows-debloat-automated, WinUtil source code). App Paths registration documented in official Microsoft Shell App Registration docs. JSON config pattern is standard PS5.1. |
| Pitfalls | MEDIUM-HIGH | Store/Edge/BITS pitfalls corroborated by official GitHub issues (winget-cli #1570, #1861). 24H2 context menu deprecation verified via Eleven Forum community reports. Snake oil debunking supported by WindowsForum, XDA, and Tom's Hardware. Some gaming optimization claims are hardware-specific and variable. |

**Overall confidence:** HIGH

### Gaps to Address

- **Classic context menu 24H2 fallback:** Registry method confirmed broken on 24H2. No settled replacement exists yet. Research needed during Phase 3 planning to determine what is stable on current builds.
- **E: drive app registration tiers:** Cannot be filled by general research. Each E:\Utilities program must be individually assessed during Phase 5 planning. The `e-drive-apps.json` manifest is the project's most time-intensive deliverable.
- **NVIDIA Control Panel automation:** Cannot be scripted via native PowerShell. Options (Profile Inspector CLI, NvAPIWrapper) need investigation during Phase 6 planning, or this becomes a documented manual checklist item.
- **Winget availability timing on fresh install:** winget is pre-installed on Windows 11 but the Store auto-updates it; on a truly fresh install there may be a 10-15 minute window where it is not at the required version. The asheroto bootstrap script workaround needs integration or documentation in Phase 1.
- **24H2 compatibility matrix:** Several tweaks noted as "24H2 behavior changed" across research files. A full compatibility matrix should be built during Phase 3 planning rather than assumed from pre-24H2 documentation.
- **SetUserFTA redistribution terms:** Free for personal use; confirm whether including in a public Git repo is permitted before shipping.

## Sources

### Primary (HIGH confidence)
- [Microsoft Learn — winget documentation](https://learn.microsoft.com/en-us/windows/package-manager/winget/) — package management, export/import, DSC
- [Microsoft Learn — PowerShell execution policies](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies) — bootstrap execution policy
- [Microsoft Learn — App registration (App Paths)](https://learn.microsoft.com/en-us/windows/win32/shell/app-registration) — E: drive re-registration patterns
- [Microsoft Learn — DISM file association export/import](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/export-or-import-default-application-associations) — bulk association restore
- [Microsoft Learn — VS Code Settings Sync](https://code.visualstudio.com/docs/configure/settings-sync) — config restore guidance
- [Microsoft Learn — WinGet Configuration (DSC)](https://learn.microsoft.com/en-us/windows/package-manager/configuration/) — why DSC is deferred
- [winget-cli GitHub issues #1570, #1861](https://github.com/microsoft/winget-cli/issues/) — winget upgrade drive bug and Store dependency confirmed via official repo
- [Xbox Game Bar debloat breakage (GitHub)](https://github.com/LeDragoX/Win-Debloat-Tools/issues/98) — Xbox removal consequences with reproduction steps

### Secondary (MEDIUM confidence)
- [Win11Debloat by Raphire (GitHub, 40k stars)](https://github.com/Raphire/Win11Debloat) — debloating engine, CLI parameters, architecture patterns
- [Chris Titus WinUtil (GitHub, 48k stars)](https://github.com/ChrisTitusTech/winutil) — architecture reference, known issues documentation
- [Tom's Hardware — VBS FPS impact benchmarks](https://www.tomshardware.com/news/windows-vbs-harms-performance-rtx-4090) — 5-10% FPS impact from VBS on RTX 4090
- [TheFPSReview — Ryzen 9950X3D VBS benchmarks](https://www.thefpsreview.com/2025/03/13/) — up to 20% FPS gap with VBS on AMD CPUs
- [Eleven Forum — Classic context menu registry hack broken in 24H2](https://www.elevenforum.com/t/reg-hack-to-get-old-context-menu-no-longer-works.1380/) — registry method deprecation confirmation
- [UCPD driver protection (Binary Ninja)](https://binary.ninja/2025/03/25/default-browser-upcd.html) — UserChoice hash active blocking since Feb 2024
- [Win10-Initial-Setup-Script by Disassembler0 (GitHub)](https://github.com/Disassembler0/Win10-Initial-Setup-Script) — idempotency architecture patterns reference
- [Sophia Script for Windows (GitHub, 9k stars)](https://github.com/farag2/Sophia-Script-for-Windows) — 150+ documented tweaks, reference for Microsoft-safe methods
- [O&O ShutUp10++ (official)](https://www.oo-software.com/en/shutup10) — privacy settings export/import pattern
- [SetUserFTA (official)](https://setuserfta.com/) — file association management, May 2024 UCPD.sys compatibility update
- [XDA Developers — Debloat myths and snake oil](https://www.xda-developers.com/windows-debloat-myths-slow-pc/) — anti-feature validation
- [Windows Forum — Debloating breaks updates](https://windowsforum.com/threads/debloating-windows-11-why-a-cleaner-pc-can-break-updates.383570/) — cautionary reference

### Tertiary (LOW confidence, needs per-system validation)
- [Windows Forum — Gaming Tuning Guide 2026](https://windowsforum.com/threads/windows-11-gaming-tuning-guide-2026-safe-consistent-performance.401517/) — gaming optimization claims need benchmarking per hardware
- [Overclock.net — Ryzen Custom Power Plans](https://www.overclock.net/threads/ryzen-custom-power-plans-for-windows-10-11-snappy-lowpower-highpower.1776353/) — Balanced vs High Performance on Ryzen (hardware-specific, community source)
- [WindowsMize (GitHub, 54 stars)](https://github.com/agadiffe/WindowsMize) — script organization patterns reference only; low adoption, do not follow directly

---
*Research completed: 2026-02-22*
*Ready for roadmap: yes*
