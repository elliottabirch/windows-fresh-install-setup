# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-02-22)

**Core value:** After running the setup scripts on a fresh Windows install, the machine is 90% functional -- programs installed, bloat removed, settings applied -- with a clear checklist for the remaining manual steps.
**Current focus:** Phase 11: Audit Gap Closure -- Close tech debt from v1.0 milestone audit (WARN bug, remediation drift, checklist overlap, doc fixes).

## Current Position

Phase: 11 of 11 (Audit Gap Closure)
Plan: 2 of 2 in current phase
Status: Phase 11 complete (all plans)
Last activity: 2026-02-25 -- Phase 11 complete, all v1.0 milestone work done

Progress: [##########] 100%

## Performance Metrics

**Velocity:**
- Total plans completed: 24
- Average duration: 3 min
- Total execution time: 0.85 hours

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 1. Framework Adaptation | 2 | 8 min | 4 min |
| 2. Debloating | 2 | 5 min | 2.5 min |
| 3. Privacy and Telemetry | 2 | 5 min | 2.5 min |
| 4. UI and Quality of Life | 3 | 6 min | 2 min |
| 5. Program Installation | 3 | 7 min | 2.3 min |
| 6. E: Drive Re-Registration | 2 | 4 min | 2 min |
| 7. Gaming Optimization | 2 | 4 min | 2 min |
| 8. Config Backup & Checklists | 2 | 4 min | 2 min |
| 9. Post-Update Remediation | 1 | 3 min | 3 min |

**Recent Trend:**
- Last 5 plans: 2 min, 3 min, 3 min, 5 min, 1 min
- Trend: stable/improving

*Updated after each plan completion*
| Phase 04 P03 | 2min | 2 tasks | 1 files |
| Phase 05 P01 | 2min | 2 tasks | 2 files |
| Phase 05 P02 | 2min | 2 tasks | 3 files |
| Phase 05 P03 | 3min | 2 tasks | 4 files |
| Phase 06 P01 | 2min | 2 tasks | 4 files |
| Phase 06 P02 | 2min | 1 tasks | 1 files |
| Phase 07 P01 | 2min | 1 tasks | 1 files |
| Phase 07 P02 | 2min | 2 tasks | 2 files |
| Phase 08 P01 | 2min | 1 tasks | 4 files |
| Phase 08 P02 | 2min | 2 tasks | 3 files |
| Phase 09 P01 | 3min | 2 tasks | 2 files |
| Phase 10 P01 | 3min | 2 tasks | 2 files |
| Phase 10 P02 | 5min | 2 tasks | 3 files |
| Phase 10 P03 | 1min | 1 tasks | 1 files |
| Phase 11 P01 | 1min | 2 tasks | 3 files |
| Phase 11 P02 | 1min | 1 tasks | 1 files |

## Accumulated Context

### Decisions

Decisions are logged in PROJECT.md Key Decisions table.
Recent decisions affecting current work:

- [Roadmap]: Framework pulled from windows-dev-setup -- adapt, do not rebuild. 21 existing requirements need review/extension.
- [Roadmap]: Debloat runs before program install to prevent stripping new app shortcuts.
- [Roadmap]: File associations deferred to v2 (UserChoice hash protection too complex for v1).
- [Roadmap]: Post-update remediation is v1 scope -- scheduled task to re-apply after Windows Update.
- [Phase 1]: Split hardening.psm1 into debloat/privacy/ui-tweaks aligned with roadmap phases.
- [Phase 1]: Flatten repo from windows/ prefix to root. Per-module config. Checklists as root markdown.
- [Phase 1]: Extract Set-RegistryTweak to lib/registry.psm1. Create stubs for all future modules.
- [Phase 1]: Add run-all with enforced execution order and phase banners. Keep menu as secondary path.
- [Phase 1]: Remove Xbox Game Bar (user uses ShadowPlay/RTSS). Remove setup.sh. Full cleanup of old refs.
- [Plan 01-01]: Moved Test-RegistryValue to registry.psm1 alongside Set-RegistryTweak (pair together, reduce coupling).
- [Plan 01-01]: modules.json v2 uses both order integer (sort key) and depends array (validation).
- [Plan 01-02]: Split hardening.psm1 by concern area: debloat/privacy/ui-tweaks, each exports one Invoke-* function.
- [Plan 01-02]: System check reduced to WinGet and PS version only (other tools installed BY setup, not prerequisites).
- [Plan 01-02]: Restore point created at orchestrator level before any module runs, not per-module.
- [Plan 02-01]: ScreenSketch and WindowsCamera moved to keep list per user decision (were in removal list).
- [Plan 02-01]: 42 exact removal entries for 24H2 (added Clipchamp, Teams, Todos, QuickAssist, GamingApp).
- [Plan 02-01]: Defensive Deprovisioned registry key creation on both exact-name and wildcard removal paths.
- [Plan 02-01]: Config-driven module pattern: read JSON config at function entry via Get-DebloatConfig helper.
- [Plan 02-02]: Copilot removal uses 4-layer approach: app uninstall (both package names) + deprovision + HKLM policy + HKCU policy.
- [Plan 02-02]: Bing search disable uses HKLM policy as primary (survives profile resets), HKCU BingSearchEnabled as secondary.
- [Plan 02-02]: Cortana cleanup is defensive: SKIP on fresh 24H2, remove on upgrade scenarios.
- [Plan 02-02]: FeatureManagementEnabled added to ContentDeliveryManager for 24H2 content delivery durability.
- [Plan 03-01]: AllowTelemetry=1 not 0: Home/Pro ignores 0, set honest minimum with MaxTelemetryAllowed=1 cap.
- [Plan 03-01]: Location uses HKCU ConsentStore Deny (REG_SZ) instead of HKLM global disable, preserving per-app override.
- [Plan 03-01]: WerSvc added to service disables: stops crash data to Microsoft, local Event Viewer unaffected.
- [Plan 03-02]: Spotlight uses ContentDeliveryManager HKCU keys (Home/Pro compatible), avoids Enterprise-only CloudContent policy.
- [Plan 03-02]: DODownloadMode=0 registry-only: disables P2P but keeps DoSvc for CDN acceleration.
- [Plan 03-02]: Scheduled tasks disabled (not deleted) for reversibility; Phase 9 remediation can re-disable.
- [Plan 03-02]: SubscribedContent-338387Enabled intentionally duplicated between privacy and debloat modules for self-containment.
- [Plan 04-01]: FolderType uses REG_SZ NotSpecified via Set-RegistryTweak -Type String, not DWORD.
- [Plan 04-01]: Nav pane CLSID hiding uses Set-ItemProperty directly (not Set-RegistryTweak) for CLSID key creation pattern.
- [Plan 04-01]: OneDrive nav pane entry explicitly skipped with note pointing to Phase 2 debloat.
- [Plan 04-01]: 24H2 context menu comment documents deprecation risk and registry-only constraint.
- [Plan 04-02]: HideRecommendedSection uses 4-layer approach: HKLM policy, PolicyManager, Education trick, Start_Layout.
- [Plan 04-02]: ConfigureStartPins uses direct Set-ItemProperty (not Set-RegistryTweak) for String value with companion ProviderSet DWord.
- [Plan 04-02]: TaskbarAl placed in Set-StartMenuDefaults (not Set-TaskbarDefaults) as left alignment is a Start menu layout decision.
- [Plan 04-02]: System tray icon overflow documented as manual step with INFO message (EnableAutoTray ignored on Win11 22H2+).
- [Plan 04-03]: No EdgeCopilotEnabled policy (mobile-only per MS docs); CopilotPageContext + Microsoft365CopilotChatIconEnabled is the correct Windows approach.
- [Plan 04-03]: 24H2 Edge policy additions marked with dated section boundary comment for auditability.
- [Plan 04-03]: DARK-01 confirmed satisfied by existing Set-DarkMode without changes.
- [Plan 05-01]: Comments avoid literal forbidden flags to pass verification scripts cleanly.
- [Plan 05-02]: Checklist markdown uses H2 numbered headers with bold-label fields (Download/Command/Action/Verify/Notes) for machine parseability.
- [Plan 05-02]: Invoke-Checklist.ps1 is standalone (no lib/common.psm1 dependency) with its own display helpers.
- [Plan 05-02]: Driver URLs point to stable landing pages, not version-specific download links.
- [Plan 05-03]: VS Build Tools depends_on VS Community 2022 (not VS Code) since both are full VS installer family.
- [Plan 05-03]: Overwolf sub-apps (CurseForge, RaiderIO, Warcraft Logs, Porofessor) consolidated as single Overwolf checklist entry.
- [Plan 05-03]: Firefox and Git removed from packages.json -- placeholder examples from Plan 01, not in user's inventory.
- [Plan 05-03]: Discord moved from packages.json to manual-installs.md checklist (user marked C, no winget ID).
- [Plan 05-03]: ASUS motherboard software gets own checklist (8 entries) as cohesive vendor-specific group.
- [Plan 06-01]: U (Uninstall registry) flag added to ALL 17 E: drive apps for Settings > Apps visibility.
- [Plan 06-01]: VS Code removed from packages.json but NOT added to edrive.json (not in E:\Utilities discovery list).
- [Plan 06-01]: VLC removed from manual-installs.md per dedup todo even though not in edrive.json active apps.
- [Plan 06-02]: Flag processing order enforced as D->S->M->U regardless of config array order to prevent WinRing0 quarantine.
- [Plan 06-02]: Publisher field set to "E: Drive Portable" on all uninstall entries for easy identification in Settings > Apps.
- [Plan 07-01]: VBS/HVCI disabled via registry only -- no bcdedit hypervisorlaunchtype off to preserve WSL2/Hyper-V/Docker.
- [Plan 07-01]: DiagTrack excluded from gaming service disables -- already handled by privacy.psm1 (PRIV-02).
- [Plan 07-01]: Restore-NvidiaDRS exported but NOT called in Invoke-Gaming -- nvidia-gaming.md checklist instructs DRS restore after driver install.
- [Plan 07-01]: DRS backup path hardcoded to E:\Backups\NVIDIA\Drs -- single machine, no config variability.
- [Plan 07-01]: Checklist trigger targets only nvidia-gaming.md and game-launchers.md (not all checklists in directory).
- [Plan 07-02]: NVIDIA settings remain manual checklist only (no registry automation) per locked decision.
- [Plan 07-02]: DRS restore step positioned last in nvidia-gaming.md (after all Global Settings applied).
- [Plan 07-02]: Game launcher paths all use D:\Games subfolders for dedicated games drive.
- [Plan 08-01]: Registry backup uses reg.exe export for 3 specific hives (HKCU, HKLM\SOFTWARE, HKLM\SYSTEM\CurrentControlSet) with E: drive primary and repo backups/ fallback.
- [Plan 08-01]: AppData manifest uses %APPDATA%/%LOCALAPPDATA% environment variable tokens expanded at runtime -- never hardcodes usernames.
- [Plan 08-01]: Invoke-ConfigBackup runs RESTORE direction on fresh install; Backup-AppData is standalone for pre-reinstall capture.
- [Plan 08-01]: Config-backup module runs first in orchestrator (order 5) to capture clean registry state before debloat/privacy/UI changes.
- [Plan 08-01]: Excluded cloud-synced apps and portable E: drive apps from manifest -- they restore via cloud login or survive on E: drive.
- [Plan 08-02]: Config restore instructions reference E:\Backups paths matching appdata-backup.json manifest.
- [Plan 08-02]: Account logins checklist covers cloud-synced apps only -- no file backup needed, just sign-in.
- [Plan 09-01]: Inline check lists in remediation.psm1 instead of importing Phase 2/3/4 modules (they do non-remediation work).
- [Plan 09-01]: Two-task toast architecture: SYSTEM event task writes signal file, user-context logon task shows BurntToast notification.
- [Plan 09-01]: JSON Lines log with ProgramData fallback always, E:\Backups additionally when available.
- [Plan 09-01]: SysMain included in service remediation; Xbox services excluded (needed for controllers, less likely reverted).
- [Phase 10]: Run-all mode documented as menu option 0, not -RunAll flag (parameter does not exist in setup.ps1)
- [Plan 10-02]: Phase 6 checks gate on E:\Utilities presence -- SKIP all when absent (VM-safe)
- [Plan 10-02]: ConvertTo-Json -Depth 3 explicit for PowerShell 5.1 compatibility
- [Plan 10-02]: Representative WinGet checks use exact IDs from packages.json (Chrome, Steam, 1Password, GitHub CLI)
- [Plan 10-02]: Registry backup checks fall back from repo backups/ to E:\Backups\Registry
- [Plan 10-03]: Deploy section uses Option A/B pattern instead of messy fallback text
- [Plan 10-03]: EXPECTATIONS.md referenced in both Phase 6 notes and standalone Expected Results section for discoverability
- [Plan 11-01]: WARN color uses DarkYellow (PowerShell's amber/orange), no counter increment (informational like INFO)
- [Plan 11-01]: Start_TrackDocs/Start_TrackProgs in Repair-UISettings as separate startTrackingKeys section
- [Plan 11-01]: Explicit checklist arrays in install.psm1 instead of wildcard discovery to prevent double-prompting

### Pending Todos

1. **Set up Hyper-V test VM for script validation** — Test Phases 1-4 on a clean Windows 11 24H2 install before running on live machines. (`.planning/todos/pending/2026-02-24-set-up-hyper-v-test-vm-for-script-validation.md`)

### Roadmap Evolution

- Phase 10 added: Documentation and extended VM validation
- Phase 11 added: Audit Gap Closure (from v1.0 milestone audit)

### Blockers/Concerns

- Phase 4: Classic context menu 24H2 deprecation documented with dated comment (works as of 2026-02, no alternative).
- Phase 6: E:\Utilities app manifest created (edrive.json). Exe filenames are best-known conventions; user may need to verify/correct when populating real E: drive.
- Phase 7: NVIDIA Control Panel settings resolved as interactive checklist (nvidia-gaming.md) -- not automatable via PowerShell.

## Session Continuity

Last session: 2026-02-25
Stopped at: Phase 11 complete -- all v1.0 milestone phases done (11/11)
Resume file: .planning/phases/11-audit-gap-closure/11-VERIFICATION.md
