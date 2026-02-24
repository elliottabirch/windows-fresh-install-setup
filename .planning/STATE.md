# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-02-22)

**Core value:** After running the setup scripts on a fresh Windows install, the machine is 90% functional -- programs installed, bloat removed, settings applied -- with a clear checklist for the remaining manual steps.
**Current focus:** Phase 3: Privacy and Telemetry -- COMPLETE. Ready for Phase 4 planning.

## Current Position

Phase: 3 of 9 (Privacy and Telemetry) -- COMPLETE
Plan: 2 of 2 in current phase (all complete)
Status: Phase 03 Complete
Last activity: 2026-02-24 -- Plan 03-02 complete (Spotlight, Delivery Optimization, telemetry scheduled tasks)

Progress: [####......] 33%

## Performance Metrics

**Velocity:**
- Total plans completed: 6
- Average duration: 3 min
- Total execution time: 0.30 hours

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| 1. Framework Adaptation | 2 | 8 min | 4 min |
| 2. Debloating | 2 | 5 min | 2.5 min |
| 3. Privacy and Telemetry | 2 | 5 min | 2.5 min |

**Recent Trend:**
- Last 5 plans: 3 min, 5 min, 3 min, 3 min, 2 min
- Trend: stable

*Updated after each plan completion*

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

### Pending Todos

None yet.

### Blockers/Concerns

- Phase 4: Classic context menu 24H2 deprecation needs current workaround validation during planning.
- Phase 6: E:\Utilities app manifest requires per-app audit -- cannot be scripted generically.
- Phase 7: NVIDIA Control Panel settings cannot be automated via native PowerShell. May become checklist item.

## Session Continuity

Last session: 2026-02-24
Stopped at: Completed 03-02-PLAN.md (Phase 03 complete)
Resume file: .planning/phases/03-privacy-and-telemetry/03-02-SUMMARY.md
