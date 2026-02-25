# Requirements: Windows Fresh Install Setup

**Defined:** 2026-02-22
**Core Value:** After running the setup scripts on a fresh Windows install, the machine is 90% functional -- programs installed, bloat removed, settings applied -- with a clear checklist for the remaining manual steps.

**Prior Art:** Framework and hardening base pulled from `E:\Code\windows-dev-setup` (lib/, setup.ps1, hardening.psm1). Existing code is marked with `[EXISTING]` -- needs review/extension, not rebuild.

## v1 Requirements

Requirements for initial release. Each maps to roadmap phases.

### Framework (from windows-dev-setup)

- [x] **FRMW-01**: Pull orchestrator framework from windows-dev-setup (setup.ps1, lib/common.psm1, lib/menu.psm1, lib/checkpoint.psm1, config/modules.json) and adapt for this repo `[EXISTING]`
- [x] **FRMW-02**: Module registry (modules.json) updated with all new modules for this repo
- [x] **FRMW-03**: All modules follow existing patterns: self-elevating, idempotent, status output via Write-Status, Set-RegistryTweak for registry changes

### Debloating

- [x] **DBLT-01**: Script removes preinstalled UWP bloatware (Candy Crush, TikTok, Spotify, Clipchamp, Solitaire, News, etc.) and prevents reinstall on new profiles `[EXISTING -- review app list for completeness]`
- [x] **DBLT-02**: Script removes Copilot and blocks re-installation via Windows Update `[EXISTING]`
- [x] **DBLT-03**: Script removes Widgets from taskbar and disables background process `[EXISTING]`
- [x] **DBLT-04**: Script disables Cortana and removes background processes `[EXISTING]`
- [x] **DBLT-05**: Script disables Bing search integration in Start menu while keeping the search box visible `[EXISTING]`
- [x] **DBLT-06**: Script removes or neuters OneDrive (uninstall + remove Explorer nav entry) `[EXISTING]`

### Privacy & Telemetry

- [x] **PRIV-01**: Script disables Windows diagnostic data / telemetry to minimum level `[EXISTING]`
- [x] **PRIV-02**: Script disables DiagTrack (Connected User Experiences) service `[EXISTING]`
- [x] **PRIV-03**: Script disables Advertising ID, Activity History, and Tailored Experiences `[EXISTING]`
- [x] **PRIV-04**: Script disables location tracking, speech/inking telemetry `[EXISTING]`
- [x] **PRIV-05**: Script disables Windows Spotlight / lock screen suggestions and ads `[EXISTING -- partial, extend]`
- [x] **PRIV-06**: Script disables Delivery Optimization P2P sharing `[NEW]`
- [x] **PRIV-07**: Script disables telemetry scheduled tasks (Consolidator, UsbCeip, DmClient, XblGameSaveTask) `[NEW]`

### UI & Quality of Life

- [x] **UIQO-01**: Script restores classic/full right-click context menu (with 24H2 fallback detection and alternative approach if registry hack is broken) `[EXISTING -- extend with 24H2 detection]`
- [x] **UIQO-02**: Script enables showing file extensions and hidden files in Explorer `[EXISTING]`
- [x] **UIQO-03**: Script removes Gallery, Home, and OneDrive entries from Explorer navigation pane `[EXISTING OneDrive only -- extend with Gallery/Home]`
- [x] **UIQO-04**: Script sets Explorer default open location to This PC instead of Home `[NEW]`
- [x] **UIQO-05**: Script disables folder type auto-detection in Explorer (prevents layout changes for media folders) `[NEW]`
- [x] **UIQO-06**: Script removes Recommended section from Start menu `[EXISTING -- partial via content delivery, extend]`
- [x] **UIQO-07**: Script removes Start menu ads and suggested app promotions `[EXISTING]`
- [x] **UIQO-08**: Script removes Task View and Chat/Teams icon from taskbar `[EXISTING Chat only -- extend with Task View]`
- [x] **UIQO-09**: Script sets taskbar to never combine buttons (show labels) `[NEW]`
- [x] **UIQO-10**: Script provides custom pinned app layout for Start menu (after bloatware removal) `[NEW]`

### Edge Suppression

- [x] **EDGE-01**: Script suppresses Edge first-run experience, default browser nag, sidebar, startup boost, sign-in prompts `[EXISTING]`
- [x] **EDGE-02**: Script disables Copilot in Edge, Bing Chat on new tab, Microsoft 365 Copilot icon `[EXISTING]`
- [x] **EDGE-03**: Script disables Edge shopping assistant, Microsoft Rewards, collections, new tab content `[EXISTING]`

### Notification & Content Suppression

- [x] **NOTF-01**: Script disables content delivery, silent app installs, OEM pre-installed apps, and soft landing tips `[EXISTING]`
- [x] **NOTF-02**: Script disables all SubscribedContent types (Welcome Experience, tips, suggestions, Timeline) `[EXISTING]`

### Dark Mode

- [x] **DARK-01**: Script sets dark mode for both system UI and apps `[EXISTING]`

### Program Installation

- [x] **INST-01**: Script bootstraps winget if not immediately available on fresh install `[NEW]`
- [x] **INST-02**: Repo contains version-controlled winget package list (JSON) of all C:-installed programs `[NEW]`
- [x] **INST-03**: Script performs bulk silent install of all packages from the winget list `[NEW]`
- [x] **INST-04**: Repo contains driver installation checklist with direct download URLs (AMD chipset, NVIDIA GPU, Focusrite, Creative Sound Blaster) `[NEW]`

### E: Drive Re-Registration

- [x] **EDRV-01**: Script creates Start Menu shortcuts for all E:\Utilities programs from a config manifest (changed from PATH entries per user decision during Phase 6 discovery) `[NEW]`
- [x] **EDRV-02**: Script adds Windows Defender exclusions for flagged E:\Utilities programs (FanControl/Winring0, etc.) `[NEW]`
- [x] **EDRV-03**: Script creates startup entries (registry Run keys) for E:\Utilities programs that need auto-start (FanControl only per user discovery -- other apps use their own auto-start mechanisms) `[NEW]`

### Gaming Optimization

- [x] **GAME-01**: Script disables VBS / Memory Integrity (Core Isolation) for 5-15% FPS improvement `[NEW]`
- [x] **GAME-02**: Script sets power plan to High Performance and verifies Game Mode is enabled `[NEW]`
- [x] **GAME-03**: Script disables unnecessary services (SysMain, DiagTrack, Xbox services when not using Xbox) `[NEW -- DiagTrack partially covered in PRIV-02]`
- [x] **GAME-04**: Script applies SystemResponsiveness (10%) and Win32PrioritySeparation (0x26) registry tweaks `[NEW]`
- [x] **GAME-05**: Script or checklist configures NVIDIA Control Panel settings (Power Management, Low Latency Mode, Shader Cache) `[NEW]`
- [x] **GAME-06**: Script exports/imports NVIDIA GPU profiles from DRS directory backup `[NEW]`
- [x] **GAME-07**: Script or checklist re-points game launcher library paths to D: drive (Steam steamapps, Battle.net scan, Epic manifests) `[NEW]`

### Configuration Management

- [x] **CONF-01**: Script creates automatic system restore point before any modifications begin `[EXISTING]`
- [x] **CONF-02**: Script exports per-component registry backup before each change category (stored in repo) `[NEW]`
- [x] **CONF-03**: Repo contains app config backup/restore manifest listing known config file paths per application (AppData, etc.) `[NEW]`
- [x] **CONF-04**: Script restores application configs from backup location on E: drive `[NEW]`

### Post-Update Remediation

- [x] **UPDT-01**: Script or scheduled task detects when Windows Update has reverted debloating/privacy/UI changes `[NEW]`
- [x] **UPDT-02**: Remediation re-applies all registry tweaks, service disables, and bloatware removal idempotently `[NEW]`
- [x] **UPDT-03**: All scripts are designed to be idempotent (check current state before applying, safe to re-run) `[EXISTING pattern -- Set-RegistryTweak already idempotent]`

### Manual Steps & Checklists

- [x] **MANL-01**: Repo contains checklist for driver installation with download URLs and install order `[NEW]`
- [x] **MANL-02**: Repo contains checklist for peripheral software installation (Logitech G Hub, Razer Synapse, SteelSeries GG, Azeron) with download URLs `[NEW]`
- [x] **MANL-03**: Repo contains checklist for licensed software installation (Adobe Creative Cloud, IMatch, Lightroom Classic, darktable) `[NEW]`
- [x] **MANL-04**: Repo contains checklist for account logins and sync setup (browser profile, VS Code Settings Sync, Steam, Battle.net, Epic) `[NEW -- dotfiles in windows-dev-setup cover VS Code/git/shell]`
- [x] **MANL-05**: Repo contains checklist for WoW development prerequisites (Lua runtime, AHK v2, Node.js, Python, C++ build tools) `[NEW]`

### Documentation

- [x] **DOC-01**: README.md exists at repo root as concise personal reference with overview, prerequisites, quick start, module table, config files, checklists, test VM reference, and architecture sections `[NEW]`
- [x] **DOC-02**: validate-setup.ps1 covers all 9 phases with JSON output, no -Phase parameter, and 25-30 Phase 5-9 checks `[NEW]`
- [x] **DOC-03**: test/EXPECTATIONS.md documents expected SKIP/DONE behavior for every module on a Hyper-V test VM `[NEW]`
- [x] **DOC-04**: test/README.md has full end-to-end testing workflow with Phase 5-9 notes and remediation trigger test `[NEW]`

## v2 Requirements

Deferred to future release. Tracked but not in current roadmap.

### E: Drive Advanced

- **EDRV-04**: File association restoration using SetUserFTA or DISM export/import (complex -- UserChoice hash protection)
- **EDRV-05**: App-specific registry entry re-registration for portable apps with registry dependencies

### Infrastructure

- **INFR-01**: WinGet DSC (Desired State Configuration) YAML manifests for declarative machine state
- **INFR-02**: Dry-run / preview mode showing what changes would be made without applying
- **INFR-03**: Multi-machine config overlays (base.json + per-machine overrides when divergence is needed)
- **INFR-04**: Pre-flight validation (verify drive layout, internet, admin rights, winget, Windows version)
- **INFR-05**: Windows feature toggle script (enable/disable WSL, Sandbox, VMP for different workflows)

## Out of Scope

Explicitly excluded. Documented to prevent scope creep.

| Feature | Reason |
|---------|--------|
| Custom Windows ISO / MicroWin | Post-install focus; ISOs are fragile across Windows versions |
| Disabling Windows Defender | Negligible gaming impact per benchmarks; massive security risk |
| TCP/IP "optimizations" (Nagle, TcpNoDelay, TcpAckFrequency) | Snake oil -- debunked for modern networking; zero measurable benefit |
| Timer resolution hacks (NtSetTimerResolution, HPET changes) | Snake oil -- increases power consumption; games manage their own timer |
| Disabling CPU P-States / frequency scaling | Increases heat/power; modern Ryzen boosts within 1ms; no benefit |
| RAM "optimization" registry tweaks (ClearPageFile, LargeSystemCache) | Windows XP-era tweaks that hurt modern memory management |
| Aggressive service disabling beyond specific targets | Breaks Windows Update, Store, Bluetooth, printing unpredictably |
| Removing Microsoft Store | Required for winget to function; breaks UWP updates |
| Removing Microsoft Edge | Breaks WebView2 runtime used by Office, Widgets, and dozens of apps |
| Removing Xbox Game Bar | Breaks game capture, HDR, and game performance overlay |
| GUI wrapper for scripts | Over-engineering for a personal tool on 2 machines |
| Full system image backup/restore | Different problem domain; config-as-code is more maintainable |
| DNS-over-HTTPS setup | User has local DNS resolver; not applicable |
| Multiple Windows user profiles | No workflow conflicts between use cases |
| Full dev environment setup | Separate config scripts already exist; this repo handles prerequisites only |
| Dotfiles management | Stays in windows-dev-setup repo; referenced in checklist only |

## Traceability

Which phases cover which requirements. Updated during roadmap creation.

| Requirement | Phase | Status |
|-------------|-------|--------|
| FRMW-01 | Phase 1: Framework Adaptation | Complete |
| FRMW-02 | Phase 1: Framework Adaptation | Complete |
| FRMW-03 | Phase 1: Framework Adaptation | Complete |
| DBLT-01 | Phase 2: Debloating | Complete |
| DBLT-02 | Phase 2: Debloating | Complete |
| DBLT-03 | Phase 2: Debloating | Complete |
| DBLT-04 | Phase 2: Debloating | Complete |
| DBLT-05 | Phase 2: Debloating | Complete |
| DBLT-06 | Phase 2: Debloating | Complete |
| PRIV-01 | Phase 3: Privacy and Telemetry | Complete |
| PRIV-02 | Phase 3: Privacy and Telemetry | Complete |
| PRIV-03 | Phase 3: Privacy and Telemetry | Complete |
| PRIV-04 | Phase 3: Privacy and Telemetry | Complete |
| PRIV-05 | Phase 3: Privacy and Telemetry | Complete |
| PRIV-06 | Phase 3: Privacy and Telemetry | Complete |
| PRIV-07 | Phase 3: Privacy and Telemetry | Complete |
| UIQO-01 | Phase 4: UI and Quality of Life | Complete |
| UIQO-02 | Phase 4: UI and Quality of Life | Complete |
| UIQO-03 | Phase 4: UI and Quality of Life | Complete |
| UIQO-04 | Phase 4: UI and Quality of Life | Complete |
| UIQO-05 | Phase 4: UI and Quality of Life | Complete |
| UIQO-06 | Phase 4: UI and Quality of Life | Complete |
| UIQO-07 | Phase 4: UI and Quality of Life | Complete |
| UIQO-08 | Phase 4: UI and Quality of Life | Complete |
| UIQO-09 | Phase 4: UI and Quality of Life | Complete |
| UIQO-10 | Phase 4: UI and Quality of Life | Complete |
| EDGE-01 | Phase 4: UI and Quality of Life | Complete |
| EDGE-02 | Phase 4: UI and Quality of Life | Complete |
| EDGE-03 | Phase 4: UI and Quality of Life | Complete |
| NOTF-01 | Phase 2: Debloating | Complete |
| NOTF-02 | Phase 2: Debloating | Complete |
| DARK-01 | Phase 4: UI and Quality of Life | Complete |
| INST-01 | Phase 5: Program Installation | Complete |
| INST-02 | Phase 5: Program Installation | Complete |
| INST-03 | Phase 5: Program Installation | Complete |
| INST-04 | Phase 5: Program Installation | Complete |
| EDRV-01 | Phase 6: E: Drive Re-Registration | Complete |
| EDRV-02 | Phase 6: E: Drive Re-Registration | Complete |
| EDRV-03 | Phase 6: E: Drive Re-Registration | Complete |
| GAME-01 | Phase 7: Gaming Optimization | Complete |
| GAME-02 | Phase 7: Gaming Optimization | Complete |
| GAME-03 | Phase 7: Gaming Optimization | Complete |
| GAME-04 | Phase 7: Gaming Optimization | Complete |
| GAME-05 | Phase 7: Gaming Optimization | Complete |
| GAME-06 | Phase 7: Gaming Optimization | Complete |
| GAME-07 | Phase 7: Gaming Optimization | Complete |
| CONF-01 | Phase 1: Framework Adaptation | Complete |
| CONF-02 | Phase 8: Configuration Backup and Checklists | Complete |
| CONF-03 | Phase 8: Configuration Backup and Checklists | Complete |
| CONF-04 | Phase 8: Configuration Backup and Checklists | Complete |
| UPDT-01 | Phase 9: Post-Update Remediation | Complete |
| UPDT-02 | Phase 9: Post-Update Remediation | Complete |
| UPDT-03 | Phase 1: Framework Adaptation | Complete |
| MANL-01 | Phase 5: Program Installation | Complete |
| MANL-02 | Phase 8: Configuration Backup and Checklists | Complete |
| MANL-03 | Phase 8: Configuration Backup and Checklists | Complete |
| MANL-04 | Phase 8: Configuration Backup and Checklists | Complete |
| MANL-05 | Phase 5: Program Installation | Complete |
| DOC-01 | Phase 10: Documentation and VM Validation | Complete |
| DOC-02 | Phase 10: Documentation and VM Validation | Complete |
| DOC-03 | Phase 10: Documentation and VM Validation | Complete |
| DOC-04 | Phase 10: Documentation and VM Validation | Complete |

**Coverage:**
- v1 requirements: 62 total (21 existing/extend, 41 new)
- Mapped to phases: 62
- Unmapped: 0

---
*Requirements defined: 2026-02-22*
*Last updated: 2026-02-25 -- DOC-01..04 added, Phase 11 gap closure phase created*
