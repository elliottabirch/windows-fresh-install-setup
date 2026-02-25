# Roadmap: Windows Fresh Install Setup

## Overview

This roadmap transforms a fresh Windows 11 install into a fully configured gaming/development workstation through nine phases. The journey starts by adapting the existing framework from windows-dev-setup, then systematically strips Windows down (debloating, privacy, UI fixes), builds it back up (program installation, E: drive re-registration, gaming optimization), backs up the configuration layer, and finally installs a scheduled task to defend all changes against Windows Update reversions. Every phase produces an independently re-runnable module so individual concerns can be corrected after future updates.

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [x] **Phase 1: Framework Adaptation** - Adapt pulled orchestrator and module system; establish idempotency patterns and restore point creation
- [x] **Phase 2: Debloating** - Remove preinstalled bloatware, Copilot, Widgets, Cortana, Bing, OneDrive, and silent app installs
- [x] **Phase 3: Privacy and Telemetry** - Disable telemetry collection, tracking services, advertising ID, and telemetry scheduled tasks
- [x] **Phase 4: UI and Quality of Life** - Restore classic context menu, clean up Explorer/Start/Taskbar, suppress Edge annoyances, set dark mode
- [x] **Phase 5: Program Installation** - Bootstrap winget, bulk install C: drive programs, create driver and dev prerequisite checklists
- [x] **Phase 6: E: Drive Re-Registration** - Restore PATH entries, Defender exclusions, and startup entries for portable apps on E: drive
- [x] **Phase 7: Gaming Optimization** - Disable VBS, set power plan, optimize services, apply performance registry tweaks, configure GPU settings
- [x] **Phase 8: Configuration Backup and Checklists** - Per-component registry backups, app config restore from E: drive, manual step checklists
- [x] **Phase 9: Post-Update Remediation** - Scheduled task to detect and re-apply changes reverted by Windows Update

## Phase Details

### Phase 1: Framework Adaptation
**Goal**: The orchestrator runs on a fresh Windows 11 install, modules can be selected and executed independently, and a restore point exists before any changes
**Depends on**: Nothing (first phase)
**Requirements**: FRMW-01, FRMW-02, FRMW-03, CONF-01, UPDT-03
**Success Criteria** (what must be TRUE):
  1. Running `setup.ps1` on a fresh Windows 11 install presents a menu of available modules and allows selecting which to run
  2. Running a single module via the orchestrator creates a system restore point before making any changes
  3. Each module follows the idempotent pattern: running it twice produces the same result with no errors or side effects
  4. The module registry (modules.json) lists all modules for this repo and the orchestrator discovers them
**Plans**: 2 plans

Plans:
- [x] 01-01-PLAN.md -- Flatten repo structure, extract registry helpers to lib/registry.psm1, create modules.json v2
- [x] 01-02-PLAN.md -- Split hardening.psm1 into 3 modules, create 5 stubs, rewrite orchestrator with restore point and run-all

### Phase 2: Debloating
**Goal**: All preinstalled bloatware, unwanted system features (Copilot, Widgets, Cortana, Bing), and silent app delivery mechanisms are removed from a fresh install
**Depends on**: Phase 1
**Requirements**: DBLT-01, DBLT-02, DBLT-03, DBLT-04, DBLT-05, DBLT-06, NOTF-01, NOTF-02
**Success Criteria** (what must be TRUE):
  1. After running the debloat module, Candy Crush, TikTok, Spotify, Clipchamp, and other preinstalled UWP apps are gone from Start menu and Apps list
  2. Copilot icon is removed from taskbar and Copilot does not return after creating a new user profile
  3. Widgets panel is inaccessible from the taskbar and its background process is not running
  4. Searching from Start menu returns local results only (no Bing web results)
  5. OneDrive is uninstalled and its Explorer navigation entry is removed
**Plans**: 2 plans

Plans:
- [x] 02-01-PLAN.md -- Create config/debloat.json and refactor debloat.psm1 to config-driven architecture with keep-list safety
- [x] 02-02-PLAN.md -- Rewrite Copilot/Widgets/Cortana/Bing functions with layered 24H2 removal, add Store auto-update disable, complete notification suppression

### Phase 3: Privacy and Telemetry
**Goal**: Windows telemetry, tracking, and advertising features are disabled to the minimum functional level
**Depends on**: Phase 1
**Requirements**: PRIV-01, PRIV-02, PRIV-03, PRIV-04, PRIV-05, PRIV-06, PRIV-07
**Success Criteria** (what must be TRUE):
  1. Windows diagnostic data is set to the minimum level and the DiagTrack service is stopped and disabled
  2. Settings > Privacy shows Advertising ID, Activity History, and Tailored Experiences all toggled off
  3. Lock screen shows a plain wallpaper with no Spotlight images, tips, or suggestions
  4. Telemetry scheduled tasks (Consolidator, UsbCeip, DmClient, XblGameSaveTask) are disabled in Task Scheduler
  5. Delivery Optimization is set to "This PC only" (no P2P sharing with internet peers)
**Plans**: 2 plans

Plans:
- [x] 03-01-PLAN.md -- Restructure privacy.psm1 into logical functions, fix telemetry level, add WerSvc/Tailored Experiences/Speech/FindMyDevice/per-app location
- [x] 03-02-PLAN.md -- Add Spotlight disable, Delivery Optimization, telemetry scheduled task disable, wire Invoke-Privacy

### Phase 4: UI and Quality of Life
**Goal**: Windows 11 looks and behaves like a power user environment -- classic context menu, clean Explorer, decluttered Start and Taskbar, Edge tamed, dark mode everywhere
**Depends on**: Phase 2 (debloating clears the slate for UI customization)
**Requirements**: UIQO-01, UIQO-02, UIQO-03, UIQO-04, UIQO-05, UIQO-06, UIQO-07, UIQO-08, UIQO-09, UIQO-10, EDGE-01, EDGE-02, EDGE-03, DARK-01
**Success Criteria** (what must be TRUE):
  1. Right-clicking a file shows the full classic context menu (not the truncated Windows 11 menu), with a documented fallback approach for 24H2 if the registry method is broken
  2. File Explorer opens to This PC, shows file extensions and hidden files, and the navigation pane has no Gallery, Home, or OneDrive entries
  3. Start menu shows pinned apps only with no Recommended section, no ads, and no suggested app promotions
  4. Taskbar shows separate labeled buttons for each window (never combined), and Task View / Chat icons are removed
  5. Opening Edge shows no first-run wizard, no default browser nag, no sidebar, no Copilot, no shopping assistant, and new tab is clean
**Plans**: 3 plans

Plans:
- [x] 04-01-PLAN.md -- Extend Explorer defaults (This PC, compact view, folder type auto-detect) and add nav pane cleanup (Gallery, Home removal)
- [x] 04-02-PLAN.md -- Add Start menu customization (Recommended hide, pin clearing, left-align) and extend taskbar (Task View, search, never-combine, news)
- [x] 04-03-PLAN.md -- Extend Edge suppression with 24H2 policies, verify dark mode, wire Invoke-UITweaks entry point

### Phase 5: Program Installation
**Goal**: All standard C: drive programs are installed via winget from a version-controlled package list, and checklists exist for drivers and dev prerequisites that require manual steps
**Depends on**: Phase 2 (debloating before install prevents stripping new app shortcuts)
**Requirements**: INST-01, INST-02, INST-03, INST-04, MANL-01, MANL-05
**Success Criteria** (what must be TRUE):
  1. Running the install module on a fresh Windows 11 install bootstraps winget if it is not yet available, then installs all packages from the package list without manual intervention
  2. The winget package list (JSON) is version-controlled in the repo and can be edited to add/remove programs
  3. A driver installation checklist exists with direct download URLs and install order for AMD chipset, NVIDIA GPU, Focusrite, and Creative Sound Blaster
  4. A WoW development prerequisites checklist exists covering Lua runtime, AHK v2, Node.js, Python, and C++ build tools (with winget IDs where available)
**Plans**: 3 plans

Plans:
- [x] 05-01-PLAN.md -- Create packages.json schema and implement install module (WinGet bootstrap, topo sort, bulk install, retry)
- [x] 05-02-PLAN.md -- Create driver and WoW dev prerequisites checklists with interactive runner script
- [x] 05-03-PLAN.md -- Populate packages.json from user's program-discovery.md markings

### Phase 6: E: Drive Re-Registration
**Goal**: Portable applications on E:\Utilities are visible to Windows -- on the PATH, in Defender exclusion lists, and starting automatically where needed
**Depends on**: Phase 5 (C: drive installs first; some E: drive apps override associations set by winget packages)
**Requirements**: EDRV-01, EDRV-02, EDRV-03
**Success Criteria** (what must be TRUE):
  1. After running the module, typing any E:\Utilities program name (e.g., `code`, `vlc`, `obs64`) in a terminal launches the correct executable from E: drive
  2. Windows Defender does not flag FanControl or other known false-positive programs from E:\Utilities during normal operation
  3. FanControl, HWiNFO, MSI Afterburner, and RTSS start automatically on boot without manual intervention
**Plans**: 2 plans

Plans:
- [x] 06-01-PLAN.md -- Create config/edrive.json with all 17 active apps and deduplicate packages.json/manual-installs.md
- [x] 06-02-PLAN.md -- Implement edrive.psm1 with Start Menu shortcuts, startup entries, Defender exclusions, uninstall entries, and fallback reporting

### Phase 7: Gaming Optimization
**Goal**: The system is tuned for gaming performance with only evidence-based optimizations applied, and GPU settings are restored from backup
**Depends on**: Phase 5 (GPU drivers must be installed before NVIDIA settings can be configured)
**Requirements**: GAME-01, GAME-02, GAME-03, GAME-04, GAME-05, GAME-06, GAME-07
**Success Criteria** (what must be TRUE):
  1. Windows Security > Device Security > Core Isolation shows Memory Integrity is OFF
  2. Power plan is set to High Performance and Game Mode is enabled in Settings > Gaming
  3. SysMain service is disabled and non-essential Xbox services are disabled (without breaking Xbox Game Bar)
  4. NVIDIA Control Panel shows power management set to Prefer Maximum Performance, Low Latency Mode enabled, and shader cache is on (via script or documented checklist)
  5. Steam, Battle.net, and Epic Games library paths point to D: drive game folders
**Plans**: 2 plans

Plans:
- [x] 07-01-PLAN.md -- Implement gaming.psm1 with scriptable Windows tweaks (VBS/HVCI, power plan, services, registry), DRS backup/restore, and checklist trigger
- [x] 07-02-PLAN.md -- Create NVIDIA Control Panel checklist and game launcher library path checklist

### Phase 8: Configuration Backup and Checklists
**Goal**: Application configurations are restored from E: drive backups, and comprehensive checklists cover all manual steps that cannot be automated
**Depends on**: Phase 5 (programs must be installed before their configs can be restored)
**Requirements**: CONF-02, CONF-03, CONF-04, MANL-02, MANL-03, MANL-04
**Success Criteria** (what must be TRUE):
  1. Before each change category, the module exports a registry backup (.reg file) that is stored in the repo for rollback reference
  2. A config manifest (JSON) documents known config file paths per application (AppData locations, etc.) and a script restores them from E: drive backup
  3. Checklists exist for peripheral software (Logitech G Hub, Razer Synapse, SteelSeries GG, Azeron), licensed software (Adobe CC, IMatch, Lightroom, darktable), and account logins/sync setup (browser, VS Code, Steam, Battle.net, Epic)
**Plans**: 2 plans

Plans:
- [x] 08-01-PLAN.md -- Implement config-backup.psm1 with registry backup, appdata-backup.json manifest, bidirectional config backup/restore, modules.json update
- [x] 08-02-PLAN.md -- Create peripheral software, licensed software, and account logins checklists

### Phase 9: Post-Update Remediation
**Goal**: A scheduled task automatically detects when Windows Update has reverted debloating, privacy, or UI changes and re-applies them
**Depends on**: Phases 2, 3, 4 (must know which changes to re-apply)
**Requirements**: UPDT-01, UPDT-02
**Success Criteria** (what must be TRUE):
  1. After a Windows cumulative update, a scheduled task triggers and re-applies all registry tweaks, service disables, and bloatware removal without manual intervention
  2. The remediation script is idempotent -- running it when nothing has been reverted produces no errors and no unnecessary changes
**Plans**: 1 plan

Plans:
- [x] 09-01-PLAN.md -- Implement remediation.psm1 with check-then-fix functions, CIM event-triggered scheduled task, lockfile debounce, toast notifications, and runner script

## Progress

**Execution Order:**
Phases execute in numeric order: 1 -> 2 -> 3 -> 4 -> 5 -> 6 -> 7 -> 8 -> 9

Note: Phases 2 and 3 are independent of each other (both depend only on Phase 1) and could theoretically run in either order. Phase 4 depends on Phase 2. Phases 5-8 form a sequential chain. Phase 9 depends on Phases 2, 3, and 4.

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. Framework Adaptation | 2/2 | Complete | 2026-02-23 |
| 2. Debloating | 2/2 | Complete | 2026-02-24 |
| 3. Privacy and Telemetry | 2/2 | Complete | 2026-02-24 |
| 4. UI and Quality of Life | 3/3 | Complete | 2026-02-24 |
| 5. Program Installation | 3/3 | Complete | 2026-02-24 |
| 6. E: Drive Re-Registration | 2/2 | Complete | 2026-02-24 |
| 7. Gaming Optimization | 2/2 | Complete | 2026-02-25 |
| 8. Configuration Backup and Checklists | 2/2 | Complete | 2026-02-25 |
| 9. Post-Update Remediation | 1/1 | Complete | 2026-02-25 |
| 10. Documentation and VM Validation | 3/3 | Complete | 2026-02-25 |
| 11. Audit Gap Closure | 2/2 | Complete   | 2026-02-25 |

### Phase 10: Documentation and extended VM validation

**Goal:** Main README.md exists as concise personal reference, validate-setup.ps1 covers all 9 phases with JSON output, and test documentation covers full end-to-end VM workflow
**Depends on:** Phase 9
**Requirements:** DOC-01, DOC-02, DOC-03, DOC-04
**Success Criteria** (what must be TRUE):
  1. README.md at repo root documents all commands, module execution order, config files, checklists, and architecture
  2. validate-setup.ps1 runs all phase checks unconditionally (no -Phase parameter) with 25-30 new checks for Phases 5-9
  3. test/EXPECTATIONS.md documents expected SKIP/DONE behavior for every module on a Hyper-V test VM
  4. test/README.md has full end-to-end testing workflow with Phase 5-9 notes and remediation trigger test
**Plans:** 3/3 plans complete

Plans:
- [x] 10-01-PLAN.md -- Create main README.md and test/EXPECTATIONS.md
- [x] 10-02-PLAN.md -- Extend validate-setup.ps1 with Phase 5-9 checks, remove -Phase, add JSON output
- [x] 10-03-PLAN.md -- Update test/README.md with full testing workflow

### Phase 11: Audit Gap Closure

**Goal:** Close all tech debt identified by v1.0 milestone audit — fix latent WARN bug, complete remediation coverage, eliminate checklist double-prompting, and synchronize requirement documentation
**Depends on:** Phase 10
**Requirements:** FRMW-03 (fix), UPDT-02 (fix), MANL-01 (fix), MANL-05 (fix), DOC-01, DOC-02, DOC-03, DOC-04
**Gap Closure:** Closes gaps from v1.0 milestone audit
**Success Criteria** (what must be TRUE):
  1. Write-Status accepts WARN as a valid status (lib/common.psm1 ValidateSet includes WARN)
  2. Remediation module checks Start_TrackDocs, Start_TrackProgs, and SystemToast.Suggested\Enabled for reversion
  3. install.psm1 Invoke-ManualChecklists targets only install-specific checklists (drivers, manual-installs, asus-motherboard, wow-dev-prereqs) — no double-prompting in Run-All mode
  4. EDRV-01 and EDRV-03 requirement text amended to match actual implementation
  5. DOC-01..04 appear in REQUIREMENTS.md traceability table
  6. ROADMAP.md progress table shows correct counts/status for all phases
**Plans:** 2/2 plans complete

Plans:
- [ ] 11-01-PLAN.md -- Fix WARN ValidateSet bug, add 3 missing remediation settings, fix checklist double-prompting
- [ ] 11-02-PLAN.md -- Amend EDRV-01 and EDRV-03 requirement text in REQUIREMENTS.md
