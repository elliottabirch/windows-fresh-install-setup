# Phase 7: Gaming Optimization - Research

**Researched:** 2026-02-24
**Domain:** Windows gaming performance tuning, NVIDIA GPU configuration, game launcher library management
**Confidence:** HIGH (registry tweaks, service management) / MEDIUM (launcher config automation, additional tweaks)

## Summary

Phase 7 implements gaming optimizations for a high-end water-cooled desktop (RTX 4090-class, Ryzen, NVMe, 64GB+ RAM) running Windows 11 24H2. The work divides into three categories: (1) scriptable Windows tweaks via registry and service management in gaming.psm1, (2) an interactive NVIDIA Control Panel checklist in checklists/nvidia-gaming.md, and (3) game launcher library path configuration (Steam, Battle.net, Epic Games).

The five confirmed roadmap items (HVCI off, High Performance power plan, Game Mode on, SysMain disabled, Xbox services disabled) are all well-documented and straightforward to script using existing project patterns (Set-RegistryTweak, service disable loop, powercfg). The user also requested research into additional evidence-based tweaks: HAGS, fullscreen optimizations, Nagle's algorithm, and timer resolution. Of these, Nagle's and timer resolution are explicitly OUT OF SCOPE per REQUIREMENTS.md. HAGS should be enabled (required for DLSS 3/4 Frame Generation on RTX 40/50 series). Fullscreen optimizations are game-dependent and NOT recommended as a global disable. One additional tweak with strong evidence for 24H2 is disabling Multiplane Overlay (MPO), which fixes alt-tab stuttering.

For launcher config automation, Steam's libraryfolders.vdf is scriptable but fragile (Steam overwrites the steamapps copy -- must edit config/ copy, and Steam must be closed). Battle.net and Epic Games config files lack stable, documented formats for install path injection. All three launchers should use a checklist approach for safety and reliability.

**Primary recommendation:** Build gaming.psm1 with the 5 confirmed scriptable tweaks plus HAGS enable, MPO disable, SystemResponsiveness, and Win32PrioritySeparation. Use Invoke-Checklist.ps1 for NVIDIA settings and launcher library paths. Include DRS folder backup/restore as a simple file copy operation in gaming.psm1.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- NVIDIA GPU settings: Checklist only -- no scripting of NVIDIA Control Panel settings (no stable API, registry paths change per driver version)
- Checklist uses Invoke-Checklist.ps1 format (H2 headers, bold-label fields) for interactive walkthrough
- Full gaming preset in Global Settings profile (not per-game):
  - Power Management Mode -> Prefer Maximum Performance
  - Low Latency Mode -> On
  - Shader Cache Size -> Unlimited
  - Texture Filtering Quality -> High Performance
  - Threaded Optimization -> On
  - Triple Buffering -> Off
  - V-Sync -> Off (G-Sync handles this)
  - Max Pre-Rendered Frames -> 1
  - G-Sync -> Enabled (native G-Sync monitor)
  - Preferred refresh rate -> Highest available
- All 5 roadmap Windows gaming items confirmed:
  1. HVCI (Memory Integrity) -> Off
  2. Power plan -> High Performance
  3. Game Mode -> On
  4. SysMain service -> Disabled
  5. Xbox services -> All disabled (XblAuthManager, XblGameSave, XboxGipSvc, XboxNetApiSvc)
- 3 launchers: Steam, Battle.net, Epic Games (no others)
- Games live on D:\Games with per-launcher subfolders (D:\Games\Steam, D:\Games\Battlenet, D:\Games\Epic)
- New gaming.psm1 module for all scriptable Windows tweaks (registry, services, power plan)
- NVIDIA settings -> checklist only (checklists/nvidia-gaming.md)
- gaming.psm1 auto-triggers NVIDIA checklist at end (same pattern as install.psm1 triggering manual checklists)
- Launcher path config -> in gaming.psm1 if research shows it's safe to script, otherwise checklist

### Claude's Discretion
- Which additional Windows tweaks to include based on research (must be evidence-based)
- Launcher config file editing approach (based on research findings)
- Module function decomposition within gaming.psm1
- Checklist step ordering for NVIDIA settings

### Deferred Ideas (OUT OF SCOPE)
None -- discussion stayed within phase scope

</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| GAME-01 | Script disables VBS / Memory Integrity (Core Isolation) for 5-15% FPS improvement | Registry keys at DeviceGuard and HypervisorEnforcedCodeIntegrity paths well-documented; benchmarks confirm 5-25% improvement in CPU-bound games |
| GAME-02 | Script sets power plan to High Performance and verifies Game Mode is enabled | powercfg /setactive for power plan; Game Mode registry at HKCU GameBar\AutoGameModeEnabled; both scriptable |
| GAME-03 | Script disables unnecessary services (SysMain, DiagTrack, Xbox services when not using Xbox) | DiagTrack already disabled in Phase 3 (PRIV-02); SysMain and Xbox services use same disable pattern from privacy.psm1 |
| GAME-04 | Script applies SystemResponsiveness (10%) and Win32PrioritySeparation (0x26) registry tweaks | Both are documented registry DWORDs; SystemResponsiveness at Multimedia\SystemProfile, W32PS at PriorityControl |
| GAME-05 | Script or checklist configures NVIDIA Control Panel settings | Locked to checklist approach; NVIDIA official latency guide provides setting recommendations; checklist follows Invoke-Checklist.ps1 H2 format |
| GAME-06 | Script exports/imports NVIDIA GPU profiles from DRS directory backup | DRS files at C:\ProgramData\NVIDIA Corporation\Drs (nvdrsdb0.bin, nvdrsdb1.bin, nvdrssel.bin); simple file copy operation |
| GAME-07 | Script or checklist re-points game launcher library paths to D: drive | Research shows launcher configs are fragile; recommend checklist for all 3 launchers with clear step-by-step instructions |

</phase_requirements>

## Standard Stack

### Core

This phase does not introduce external libraries or dependencies. All implementation uses built-in PowerShell cmdlets, Windows registry APIs, and existing project infrastructure.

| Tool | Purpose | Why Standard |
|------|---------|--------------|
| Set-RegistryTweak (lib/registry.psm1) | Idempotent registry writes | Project pattern; all modules use it |
| Set-Service / Stop-Service | Service management | Built-in PowerShell; same pattern as privacy.psm1 |
| powercfg.exe | Power plan management | Built-in Windows utility; only reliable way to set power plans |
| Invoke-Checklist.ps1 | Interactive checklist runner | Project tool; already used by install.psm1 for drivers/manual-installs |
| Copy-Item | DRS backup/restore | Built-in PowerShell; simple file copy for NVIDIA profile files |

### Supporting

| Tool | Purpose | When to Use |
|------|---------|-------------|
| Get-Service | Check service existence and state | Before disabling services (idempotency check) |
| Test-Path | Verify file/folder existence | DRS backup source/target, D:\Games folder structure |
| bcdedit.exe | Hypervisor launch type | May be needed to fully disable VBS after registry changes |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Manual NVIDIA checklist | NVIDIA Profile Inspector CLI export/import | NPI is a third-party tool not already in the project; registry paths change per driver version; checklist is more reliable and user-verified |
| Editing Steam libraryfolders.vdf | Checklist for Steam library setup | VDF editing is fragile -- Steam overwrites the steamapps/ copy on every launch; must edit config/ copy with Steam fully closed; format is non-standard (Valve KeyValue, not JSON); too many failure modes for a setup script |
| Individual launcher config editing | Unified launcher checklist | Battle.net and Epic configs lack documented, stable formats; checklist approach is universally reliable |

## Architecture Patterns

### Recommended Module Structure

```
modules/gaming.psm1          # Scriptable Windows tweaks (main module)
checklists/nvidia-gaming.md   # NVIDIA Control Panel interactive checklist
checklists/game-launchers.md  # Game launcher library path checklist
config/                       # No new config file needed (all values hardcoded -- no user variability)
```

### Pattern 1: Registry Tweak Groups (same as privacy.psm1)

**What:** Group related registry tweaks into private functions, each with a Write-Status INFO header, then call Set-RegistryTweak for each value.
**When to use:** For all registry-based gaming tweaks (VBS, Game Mode, SystemResponsiveness, Win32PrioritySeparation, MPO, HAGS).
**Example:**
```powershell
function Disable-MemoryIntegrity {
    Write-Status -Status "INFO" -Message "Disabling VBS / Memory Integrity (Core Isolation)"

    # Disable HVCI (Memory Integrity)
    Set-RegistryTweak -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" `
        -Name "Enabled" -Value 0 -Description "Disable Memory Integrity (HVCI)"

    # Disable VBS
    Set-RegistryTweak -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" `
        -Name "EnableVirtualizationBasedSecurity" -Value 0 -Description "Disable Virtualization Based Security"

    Write-Status -Status "INFO" -Message "VBS/HVCI changes require reboot to take effect"
}
```

### Pattern 2: Service Disable Loop (same as privacy.psm1 Disable-TelemetryServices)

**What:** Iterate over an array of service names, check existence, stop if running, set to Disabled. Idempotent with SKIP/DONE status output.
**When to use:** For SysMain and Xbox services.
**Example:**
```powershell
function Disable-GamingServices {
    Write-Status -Status "INFO" -Message "Disabling non-essential services for gaming"

    foreach ($svcName in @("SysMain", "XblAuthManager", "XblGameSave", "XboxGipSvc", "XboxNetApiSvc")) {
        try {
            $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
            if ($null -eq $svc) {
                Write-Status -Status "SKIP" -Message "Disable $svcName service" -Detail "Service not found"
                continue
            }
            if ($svc.StartType -eq "Disabled") {
                Write-Status -Status "SKIP" -Message "Disable $svcName service" -Detail "Already disabled"
                continue
            }
            if ($svc.Status -eq "Running") {
                Stop-Service -Name $svcName -Force -ErrorAction Stop
            }
            Set-Service -Name $svcName -StartupType Disabled -ErrorAction Stop
            Write-Status -Status "DONE" -Message "Disable $svcName service"
        }
        catch {
            Write-Status -Status "FAIL" -Message "Disable $svcName service" -Detail $_.Exception.Message
        }
    }
}
```

### Pattern 3: Checklist Auto-Trigger (same as install.psm1 Invoke-ManualChecklists)

**What:** At the end of gaming.psm1's Invoke-Gaming, discover and offer to run checklist files using Invoke-Checklist.ps1.
**When to use:** For triggering nvidia-gaming.md and game-launchers.md after scriptable tweaks complete.
**Example:**
```powershell
# At end of Invoke-Gaming
$checklistDir = Join-Path $PSScriptRoot "..\checklists"
$runnerScript = Join-Path $PSScriptRoot "..\scripts\Invoke-Checklist.ps1"

$gamingChecklists = @("nvidia-gaming.md", "game-launchers.md")
foreach ($cl in $gamingChecklists) {
    $clPath = Join-Path $checklistDir $cl
    if (Test-Path $clPath) {
        & $runnerScript -ChecklistPath $clPath
    }
}
```

### Pattern 4: DRS Backup/Restore (simple file copy)

**What:** Copy NVIDIA DRS files (nvdrsdb0.bin, nvdrsdb1.bin, nvdrssel.bin) to/from a backup location.
**When to use:** For GAME-06 (NVIDIA GPU profile export/import).
**Example:**
```powershell
function Restore-NvidiaDRS {
    $drsPath = "C:\ProgramData\NVIDIA Corporation\Drs"
    $backupPath = "D:\Backups\NVIDIA\Drs"  # Or configurable path
    $drsFiles = @("nvdrsdb0.bin", "nvdrsdb1.bin", "nvdrssel.bin")

    if (-not (Test-Path $backupPath)) {
        Write-Status -Status "SKIP" -Message "NVIDIA DRS restore" -Detail "Backup folder not found: $backupPath"
        return
    }

    foreach ($file in $drsFiles) {
        $src = Join-Path $backupPath $file
        $dst = Join-Path $drsPath $file
        if (Test-Path $src) {
            Copy-Item -Path $src -Destination $dst -Force
            Write-Status -Status "DONE" -Message "Restore $file"
        } else {
            Write-Status -Status "SKIP" -Message "Restore $file" -Detail "Not found in backup"
        }
    }
}
```

### Anti-Patterns to Avoid

- **Automating NVIDIA Control Panel via registry:** NVIDIA's DRS registry paths change between driver versions. Direct registry edits for 3D settings are unsupported and will break on driver updates. Use checklist instead.
- **Editing launcher config files when launcher is running:** Steam, Battle.net, and Epic all overwrite config files on launch/exit. Any file edits while the launcher is running will be lost.
- **Disabling services by deleting them:** Use `Set-Service -StartupType Disabled`, not service deletion. Deletion is irreversible and can break Windows Update ability to restore services.
- **Using bcdedit without informing user:** bcdedit changes survive OS updates and can prevent Hyper-V, WSL2, and Docker from working. Always show INFO status about reboot requirements.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| VDF file parsing | Custom VDF parser for Steam config | Checklist-based Steam library setup | VDF is Valve's proprietary key-value format; no reliable PowerShell parser exists; Steam overwrites files on launch |
| NVIDIA Control Panel automation | Registry-based NVIDIA settings script | Interactive checklist with Invoke-Checklist.ps1 | Registry paths change per driver version; no stable API; manual verification is required |
| Power plan creation | Custom power plan via registry | `powercfg /setactive` with built-in GUID | High Performance plan already exists in Windows; just activate it |
| Game launcher path detection | Automatic game folder discovery | Hardcoded paths from CONTEXT.md (D:\Games\Steam, D:\Games\Battlenet, D:\Games\Epic) | Only 3 launchers on known paths; detection logic adds complexity with no benefit |

**Key insight:** Gaming optimization is fundamentally about setting known values in known locations. The complexity is not in the logic but in knowing which settings are evidence-based versus snake oil, and which can be safely automated versus which require manual verification.

## Common Pitfalls

### Pitfall 1: VBS Disable Requires Reboot and May Break WSL2
**What goes wrong:** User disables VBS/HVCI via registry but doesn't reboot, or disables VBS with `bcdedit /set hypervisorlaunchtype off` which breaks WSL2 and Hyper-V.
**Why it happens:** VBS changes are only applied on boot. Full VBS disable (not just HVCI) requires hypervisor to be off, which disables all virtualization features.
**How to avoid:** Only disable HVCI (Memory Integrity), NOT the full VBS/hypervisor. This provides the gaming benefit (5-15% FPS gain) without breaking WSL2. Do NOT use `bcdedit /set hypervisorlaunchtype off`. Show clear INFO message about reboot requirement.
**Warning signs:** WSL2 stops working; Docker Desktop fails to start; Hyper-V VMs won't boot.

### Pitfall 2: DiagTrack Already Disabled in Phase 3
**What goes wrong:** Gaming module tries to disable DiagTrack, but it's already disabled by privacy.psm1.
**Why it happens:** GAME-03 mentions DiagTrack, but PRIV-02 already covers it.
**How to avoid:** Do NOT include DiagTrack in gaming.psm1's service disable list. The Set-Service call is idempotent so it would SKIP, but it's misleading to show DiagTrack under "Gaming Optimization" when it's a privacy concern handled elsewhere. Add a code comment noting PRIV-02 coverage.
**Warning signs:** Duplicate SKIP messages in output for DiagTrack.

### Pitfall 3: Xbox Service Disable May Affect Game Controllers
**What goes wrong:** Disabling XboxGipSvc (Xbox Accessory Management Service) can cause Xbox/compatible game controllers to stop working.
**Why it happens:** XboxGipSvc manages Xbox controller input. Some third-party controllers also use Xbox protocols.
**How to avoid:** Show a clear WARNING message before disabling XboxGipSvc: "This may affect Xbox/compatible game controllers. Re-enable XboxGipSvc service if controllers stop working." User context says they don't use Xbox features, but controllers are a common edge case.
**Warning signs:** Game controllers become unresponsive after running the script.

### Pitfall 4: Steam libraryfolders.vdf Has Two Copies
**What goes wrong:** Script edits `Steam\steamapps\libraryfolders.vdf` but Steam overwrites it on every launch from the master copy at `Steam\config\libraryfolders.vdf`.
**Why it happens:** The steamapps copy is a generated file. The config copy is the authoritative source.
**How to avoid:** If ever scripting Steam config (not recommended), always edit `config/libraryfolders.vdf`, never `steamapps/libraryfolders.vdf`. But checklist approach avoids this entirely -- Steam has a built-in UI for adding library folders.
**Warning signs:** Added library folders disappear after restarting Steam.

### Pitfall 5: NVIDIA DRS Restore Requires Driver Installation First
**What goes wrong:** DRS files are restored before NVIDIA drivers are installed, so there's no `C:\ProgramData\NVIDIA Corporation\Drs` folder yet, or the restored files get overwritten by the driver installer.
**Why it happens:** Phase 7 depends on Phase 5, but driver installation happens via manual checklist, not automation.
**How to avoid:** DRS restore function should: (1) check that the DRS folder exists, (2) warn user that NVIDIA drivers must be installed first, (3) ideally run AFTER the NVIDIA checklist step, not before. Consider placing DRS restore as a step within the nvidia-gaming.md checklist rather than in gaming.psm1.
**Warning signs:** DRS folder doesn't exist; restored files get overwritten by fresh driver install.

## Code Examples

### Example 1: Disable HVCI (Memory Integrity Only)
```powershell
# Disable HVCI (Memory Integrity) without breaking WSL2/Hyper-V
# Do NOT disable full VBS or hypervisor -- that breaks virtualization
Set-RegistryTweak -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" `
    -Name "Enabled" -Value 0 -Description "Disable Memory Integrity (HVCI) for gaming performance"

# Also disable via DeviceGuard main key for completeness
Set-RegistryTweak -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" `
    -Name "EnableVirtualizationBasedSecurity" -Value 0 -Description "Disable VBS"

# DO NOT run: bcdedit /set hypervisorlaunchtype off
# That breaks WSL2, Hyper-V, Docker, and all virtualization
```

### Example 2: Set High Performance Power Plan
```powershell
# High Performance GUID is a well-known constant across Windows versions
$highPerfGuid = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c"

# Check current active plan
$activePlan = powercfg /getactivescheme
if ($activePlan -match $highPerfGuid) {
    Write-Status -Status "SKIP" -Message "Set High Performance power plan" -Detail "Already active"
} else {
    powercfg /setactive $highPerfGuid
    if ($LASTEXITCODE -eq 0) {
        Write-Status -Status "DONE" -Message "Set High Performance power plan"
    } else {
        Write-Status -Status "FAIL" -Message "Set High Performance power plan" -Detail "Exit code: $LASTEXITCODE"
    }
}
```

### Example 3: Enable Game Mode via Registry
```powershell
# Game Mode is controlled by this HKCU key
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\GameBar" `
    -Name "AutoGameModeEnabled" -Value 1 -Description "Enable Game Mode"

# Also ensure the Game Bar doesn't disable game mode
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\GameBar" `
    -Name "AllowAutoGameMode" -Value 1 -Description "Allow automatic Game Mode activation"
```

### Example 4: Enable HAGS (Hardware-Accelerated GPU Scheduling)
```powershell
# Required for DLSS 3/4 Frame Generation on RTX 40/50 series
# Average FPS impact is ~0.3% (negligible) but Frame Generation won't work without it
Set-RegistryTweak -Path "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" `
    -Name "HwSchMode" -Value 2 -Description "Enable Hardware-Accelerated GPU Scheduling (HAGS)"
```

### Example 5: Disable Multiplane Overlay (MPO)
```powershell
# Fixes alt-tab stuttering and rendering glitches in Win11 24H2
# Documented NVIDIA workaround: https://nvidia.custhelp.com/app/answers/detail/a_id/5157
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Microsoft\Windows\Dwm" `
    -Name "OverlayTestMode" -Value 5 -Description "Disable Multiplane Overlay (MPO) via DWM"
```

### Example 6: DRS Backup with Existence Checks
```powershell
function Backup-NvidiaDRS {
    param([string]$BackupPath)

    $drsPath = "C:\ProgramData\NVIDIA Corporation\Drs"
    if (-not (Test-Path $drsPath)) {
        Write-Status -Status "SKIP" -Message "NVIDIA DRS backup" -Detail "DRS folder not found (drivers not installed?)"
        return
    }

    if (-not (Test-Path $BackupPath)) {
        New-Item -Path $BackupPath -ItemType Directory -Force | Out-Null
    }

    foreach ($file in @("nvdrsdb0.bin", "nvdrsdb1.bin", "nvdrssel.bin")) {
        $src = Join-Path $drsPath $file
        if (Test-Path $src) {
            Copy-Item -Path $src -Destination (Join-Path $BackupPath $file) -Force
            Write-Status -Status "DONE" -Message "Backup $file"
        }
    }
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Disable fullscreen optimizations globally | Leave fullscreen optimizations enabled (game-dependent) | Win11 22H2+ | Microsoft improved windowed game optimization; global disable can actually hurt performance |
| Nagle's algorithm disable (TcpNoDelay) | Do not modify (snake oil per REQUIREMENTS.md Out of Scope) | Always | Zero measurable benefit on modern networking; explicitly out of scope |
| Timer resolution hacks (HPET, NtSetTimerResolution) | Do not modify (snake oil per REQUIREMENTS.md Out of Scope) | Always | Games manage their own timer; increases power consumption; explicitly out of scope |
| NVIDIA Profile Inspector for settings | NVIDIA Control Panel manual configuration | Ongoing | NPI is useful for per-game profiles but adds third-party dependency; Global Settings via NVCP is sufficient for this use case |
| Ultimate Performance power plan | High Performance power plan | Win11 | Ultimate Performance is hidden in Win11 and provides negligible additional benefit over High Performance on desktop hardware |
| Disable SysMain for SSD performance | Disable SysMain (minimal impact on NVMe but reduces background activity) | Win11 24H2 | On NVMe with ample RAM, SysMain effect is negligible; disabling eliminates background disk activity |
| HAGS optional | HAGS required for DLSS 3/4 Frame Generation | RTX 40 series (2022) | Must enable for Frame Generation; ~0.3% average FPS change; ~1GB extra VRAM usage |
| VBS/HVCI disable both | Disable HVCI only, keep VBS for WSL2 compatibility | Win11 | Disabling just HVCI provides gaming benefit; full VBS disable breaks virtualization |

**Deprecated/outdated:**
- Disabling fullscreen optimizations globally: No longer recommended; modern games handle this correctly
- TCP/IP Nagle tweaks: Debunked; explicitly in project Out of Scope
- Timer resolution hacks: Debunked; explicitly in project Out of Scope
- CPU P-State disabling: Harmful; explicitly in project Out of Scope
- RAM "optimization" tweaks: Windows XP-era; explicitly in project Out of Scope

## Open Questions

1. **VBS vs HVCI granularity**
   - What we know: Disabling HVCI (Memory Integrity) alone provides 5-15% FPS improvement. Full VBS disable provides additional benefit but breaks WSL2/Hyper-V.
   - What's unclear: Whether the user needs WSL2 on this gaming machine (the dev environment doc mentions WSL2 as primary dev platform). If WSL2 is needed, only HVCI can be disabled, not full VBS.
   - Recommendation: Disable HVCI only (not full VBS). Do NOT use bcdedit to disable hypervisor. Add a commented note about full VBS disable as an option if WSL2 is not needed on this machine.

2. **DRS Backup Source Location**
   - What we know: NVIDIA DRS files live at `C:\ProgramData\NVIDIA Corporation\Drs`. Backup needs a source to restore from.
   - What's unclear: Where the user's DRS backup currently lives (E: drive? specific subfolder?). The backup path should match the project's backup strategy (Phase 8 covers config backup/restore).
   - Recommendation: Use a configurable backup path, defaulting to `E:\Backups\NVIDIA\Drs`. Let Phase 8 coordinate the overall backup location strategy.

3. **Launcher Checklist Scope**
   - What we know: All 3 launchers (Steam, Battle.net, Epic) need library paths configured to D:\Games subfolders.
   - What's unclear: Whether these launchers are already installed at this point in setup (Phase 5 installs via winget, but launchers may need first-run setup before library paths can be configured).
   - Recommendation: Checklist should include first-launch instructions for each launcher, then library path configuration. Note that game launchers need to complete initial setup before library paths can be added.

## Sources

### Primary (HIGH confidence)
- Tom's Hardware VBS/HVCI benchmarks: https://www.tomshardware.com/news/windows-vbs-harms-performance-rtx-4090 -- RTX 4090 VBS performance impact testing
- NVIDIA System Latency Optimization Guide (official): https://www.nvidia.com/en-us/geforce/guides/system-latency-optimization-guide/ -- Official NVIDIA latency settings recommendations
- Microsoft VBS documentation: https://learn.microsoft.com/en-us/windows/security/hardware-security/enable-virtualization-based-protection-of-code-integrity -- Official HVCI registry paths
- NVIDIA DRS backup (NVIDIA Developer Forums): https://forums.developer.nvidia.com/t/nvidia-control-panel-settings-backup-does-only-nvdrsdb0-bin-work-and-not-nvdrsdb1-bin/217745 -- DRS file structure and backup

### Secondary (MEDIUM confidence)
- Steam libraryfolders.vdf format (DeepWiki analysis of steamlocate-rs): https://deepwiki.com/akorb/SteamShutdown/2.2.2-library-path-detection -- VDF format old vs new structure
- Steam community discussion on libraryfolders.vdf overwrite behavior: https://steamcommunity.com/discussions/forum/0/3044985412473578414/ -- config/ vs steamapps/ copy distinction
- PCWorld HAGS analysis: https://www.pcworld.com/article/2339130/should-you-enable-hardware-accelerated-gpu-scheduling-in-windows-11.html -- HAGS benchmark data and DLSS requirement
- Epic Games manifest file analysis: https://codeinsecurity.wordpress.com/2019/11/22/moving-epic-games-store-games-without-re-installing-them/ -- .item manifest format
- XDA Developers gaming optimization for Win11: https://www.xda-developers.com/im-stuck-with-windows-for-gaming-in-2026-but-heres-how-im-optimizing-it/ -- Current best practices overview
- Microsoft MPO discussion: https://learn.microsoft.com/en-us/answers/questions/3881462/how-can-i-disable-windows-mpo-in-2025-(24h2-window -- MPO disable methods for 24H2

### Tertiary (LOW confidence)
- Win32PrioritySeparation values (community forums): https://forums.blurbusters.com/viewtopic.php?t=8535 -- Hex value meanings and gaming impact (community knowledge, not officially documented)
- Overclock.net NVIDIA settings discussion: https://www.overclock.net/threads/best-nvidia-control-panel-settings.1814470/ -- Community-sourced optimal NVIDIA settings

## Metadata

**Confidence breakdown:**
- Registry tweaks (VBS, HVCI, power plan, Game Mode, services): HIGH -- Official Microsoft documentation, multiple verified sources
- Additional tweaks (HAGS, MPO, SystemResponsiveness, W32PS): MEDIUM -- Community consensus backed by NVIDIA official guide and benchmark data, but per-game variability exists
- NVIDIA Control Panel settings: HIGH -- Official NVIDIA latency guide confirms recommended values
- DRS backup/restore: HIGH -- Simple file copy; file paths confirmed by NVIDIA Developer Forums
- Launcher config automation: MEDIUM -- Steam VDF format documented but fragile; Battle.net/Epic formats underdocumented; checklist is safer
- Pitfalls: HIGH -- Well-documented failure modes from community experience

**Research date:** 2026-02-24
**Valid until:** 2026-04-24 (stable domain; Windows gaming optimization rarely changes between Windows releases)
