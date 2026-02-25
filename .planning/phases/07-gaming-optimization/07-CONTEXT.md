# Phase 7: Gaming Optimization - Context

**Gathered:** 2026-02-25
**Status:** Ready for planning

<domain>
## Phase Boundary

Tune the system for gaming performance with evidence-based Windows optimizations, NVIDIA GPU settings (via checklist), and game launcher library path configuration. High-end water-cooled hardware — aggressive settings are safe.

</domain>

<decisions>
## Implementation Decisions

### NVIDIA GPU settings
- Checklist only — no scripting of NVIDIA Control Panel settings (no stable API, registry paths change per driver version)
- Checklist uses Invoke-Checklist.ps1 format (H2 headers, bold-label fields) for interactive walkthrough
- Full gaming preset in Global Settings profile (not per-game):
  - Power Management Mode → Prefer Maximum Performance
  - Low Latency Mode → On
  - Shader Cache Size → Unlimited
  - Texture Filtering Quality → High Performance
  - Threaded Optimization → On
  - Triple Buffering → Off
  - V-Sync → Off (G-Sync handles this)
  - Max Pre-Rendered Frames → 1
  - G-Sync → Enabled (native G-Sync monitor)
  - Preferred refresh rate → Highest available

### Windows gaming tweaks
- All 5 roadmap items confirmed:
  1. HVCI (Memory Integrity) → Off
  2. Power plan → High Performance
  3. Game Mode → On
  4. SysMain service → Disabled
  5. Xbox services → All disabled (XblAuthManager, XblGameSave, XboxGipSvc, XboxNetApiSvc)
- Researcher should investigate additional evidence-based tweaks for Win11 24H2 on high-end hardware:
  - Hardware-Accelerated GPU Scheduling (HAGS)
  - Fullscreen optimizations disable
  - Nagle's algorithm disable
  - Timer resolution
  - Any other current best practices
- High-end water-cooled setup — no thermal constraints, can go aggressive on all settings

### Game launcher library paths
- 3 launchers: Steam, Battle.net, Epic Games (no others)
- Games live on D:\Games with per-launcher subfolders (D:\Games\Steam, D:\Games\Battlenet, D:\Games\Epic)
- Researcher should investigate config file automation (Steam's libraryfolders.vdf, Battle.net config, Epic settings)
- If scriptable and reliable → include in gaming.psm1
- If fragile → fall back to checklist

### Checklist vs. script boundary
- New gaming.psm1 module for all scriptable Windows tweaks (registry, services, power plan)
- NVIDIA settings → checklist only (checklists/nvidia-gaming.md)
- gaming.psm1 auto-triggers NVIDIA checklist at end (same pattern as install.psm1 triggering manual checklists)
- Launcher path config → in gaming.psm1 if research shows it's safe to script, otherwise checklist

### Claude's Discretion
- Which additional Windows tweaks to include based on research (must be evidence-based)
- Launcher config file editing approach (based on research findings)
- Module function decomposition within gaming.psm1
- Checklist step ordering for NVIDIA settings

</decisions>

<specifics>
## Specific Ideas

- Pattern should match existing modules: config-driven, Write-Status output, Write-ModuleSummary, called by orchestrator
- NVIDIA checklist follows same H2 format as drivers.md and manual-installs.md for Invoke-Checklist.ps1 compatibility
- Gaming module auto-triggers checklist at end, same as Invoke-ManualChecklists in install.psm1
- User has native G-Sync monitor — V-Sync should be off (G-Sync replaces it)
- Water-cooled system — no need for conservative thermal settings

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope

</deferred>

---

*Phase: 07-gaming-optimization*
*Context gathered: 2026-02-25*
