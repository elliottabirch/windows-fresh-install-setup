# Phase 3: Privacy and Telemetry - Research

**Researched:** 2026-02-23
**Domain:** Windows 11 24H2 privacy registry tweaks, telemetry suppression, scheduled task management
**Confidence:** HIGH

## Summary

Phase 3 extends the existing `modules/privacy.psm1` (73 lines) to comprehensively disable Windows 11 24H2 telemetry, advertising features, Spotlight/lock screen ads, Delivery Optimization P2P sharing, and telemetry scheduled tasks. The existing code already covers DiagTrack/dmwappushservice service disables, advertising ID, activity history, inking/typing telemetry, and feedback suppression. This phase adds Tailored Experiences, online speech recognition, Find My Device, Windows Spotlight, Delivery Optimization, telemetry scheduled tasks, WerSvc service disable, and updates the location approach from global disable to per-app control.

All changes use the same `Set-RegistryTweak` idempotent pattern established in Phase 1. The scheduled task and service disable patterns already exist in the codebase (debloat.psm1 disables Cortana scheduled tasks, privacy.psm1 already stops/disables DiagTrack and dmwappushservice). No new infrastructure or libraries are needed -- this phase is purely additive registry keys, scheduled task disables, and service disables within the existing module.

**Primary recommendation:** Restructure `privacy.psm1` into logical private functions (telemetry settings, service management, scheduled tasks, Spotlight, Delivery Optimization) following the same pattern as `debloat.psm1`, then extend with the new settings. No config file needed -- all values are hardcoded per user decision.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

1. **Telemetry Aggressiveness Level**
   - Set AllowTelemetry=1 (Required Diagnostic Data), not 0 -- Microsoft forces minimum required on non-Enterprise SKUs anyway. Setting 0 is misleading.
   - Real enforcement comes from disabling the DiagTrack service and telemetry scheduled tasks.
   - Disable Tailored Experiences, Inking/Typing telemetry, Online Speech Recognition, Find My Device.
   - Location: per-app control, not global disable. Change from HKLM global disable to per-app permission model using HKCU-level setting.

2. **Lock Screen and Spotlight Handling**
   - Full Spotlight disable -- lock screen shows user's chosen wallpaper, no rotating images, no tips, no "Like what you see?" prompts.
   - Also disable "Get fun facts, tips, and more on your lock screen" separately.
   - Clean lock screen: wallpaper only, no ads, no suggestions.

3. **Scheduled Task Disable Scope**
   - Required: Consolidator, UsbCeip, DmClient, XblGameSaveTask (from PRIV-07)
   - Research-recommended extras included (see findings below)
   - Method: Disable only (not delete). Reversible.

4. **Service Disable Boundaries**
   - DiagTrack (already in code)
   - dmwappushservice (already in code)
   - WerSvc (Windows Error Reporting) -- disable. Stops crash data to Microsoft. Local logs unaffected.
   - Research-recommended extras included (see findings below)

5. **Config Architecture**
   - Hardcoded -- no config file. Privacy settings are the same on both desktops.

### Claude's Discretion

- **Delivery Optimization:** Claude decides whether to set registry mode only or also disable DoSvc service, based on what meets "This PC only" criteria without slowing Windows Update.

### Deferred Ideas (OUT OF SCOPE)

None -- discussion stayed within Phase 3 scope.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| PRIV-01 | Script disables Windows diagnostic data / telemetry to minimum level | AllowTelemetry=1 at HKLM policy path + MaxTelemetryAllowed=1. Existing code sets 0, needs update to 1 per user decision. |
| PRIV-02 | Script disables DiagTrack (Connected User Experiences) service | Already implemented in current privacy.psm1. Add WerSvc to the service disable loop. |
| PRIV-03 | Script disables Advertising ID, Activity History, and Tailored Experiences | Advertising ID and Activity History already implemented. Add Tailored Experiences at HKCU Privacy path and HKCU CloudContent policy path. |
| PRIV-04 | Script disables location tracking, speech/inking telemetry | Inking/typing already implemented. Change location from global HKLM disable to HKCU CapabilityAccessManager "Deny". Add online speech recognition disable. Add Find My Device disable. |
| PRIV-05 | Script disables Windows Spotlight / lock screen suggestions and ads | New: RotatingLockScreenEnabled=0, RotatingLockScreenOverlayEnabled=0, SubscribedContent-338387Enabled=0, DisableSpotlightCollectionOnDesktop=1 at CloudContent policy path. |
| PRIV-06 | Script disables Delivery Optimization P2P sharing | New: DODownloadMode=0 at HKLM DeliveryOptimization policy path. Registry-only approach (no DoSvc disable). |
| PRIV-07 | Script disables telemetry scheduled tasks | New: Disable Consolidator, UsbCeip, KernelCeipTask, DmClient, DmClientOnScenarioDownload, XblGameSaveTask, Microsoft-Windows-DiskDiagnosticDataCollector, QueueReporting, MapsToastTask, MapsUpdateTask. |
</phase_requirements>

## Standard Stack

### Core

This phase has no external dependencies. All work uses built-in PowerShell cmdlets and the project's existing helpers.

| Tool | Version | Purpose | Why Standard |
|------|---------|---------|--------------|
| Set-RegistryTweak | lib/registry.psm1 | Idempotent registry value setting | Project standard -- handles key creation, skip-if-set, error reporting |
| Set-Service / Stop-Service | PowerShell built-in | Service startup type management | Native cmdlet, already used in privacy.psm1 |
| Disable-ScheduledTask | PowerShell built-in | Task Scheduler management | Native cmdlet, already used in debloat.psm1 (Cortana tasks) |
| Write-Status | lib/common.psm1 | Consistent status output | Project standard for all modules |

### Supporting

| Tool | Purpose | When to Use |
|------|---------|-------------|
| Get-ScheduledTask | Query task existence before disabling | Defensive check before Disable-ScheduledTask |
| Get-Service | Query service existence before stopping | Defensive check before Stop-Service |
| Set-ItemProperty (REG_SZ) | String registry values (location ConsentStore) | CapabilityAccessManager uses REG_SZ "Deny", not DWORD |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Individual Set-RegistryTweak calls | Hashtable-driven loop | Reduces boilerplate but loses per-setting descriptions in status output. Keep individual calls for clarity. |
| Config file (debloat.json pattern) | Hardcoded values | User explicitly chose hardcoded. Both machines identical. Simpler. |

## Architecture Patterns

### Recommended Module Structure

```
modules/privacy.psm1
  |-- Set-TelemetrySettings          # PRIV-01: AllowTelemetry, MaxTelemetryAllowed
  |-- Disable-TelemetryServices      # PRIV-02: DiagTrack, dmwappushservice, WerSvc
  |-- Set-PrivacyToggles             # PRIV-03 + PRIV-04: Advertising ID, Activity History,
  |                                  #   Tailored Experiences, Location, Speech, Inking,
  |                                  #   Find My Device, Feedback
  |-- Disable-WindowsSpotlight       # PRIV-05: Lock screen Spotlight + tips
  |-- Set-DeliveryOptimization       # PRIV-06: DODownloadMode
  |-- Disable-TelemetryTasks         # PRIV-07: Scheduled tasks
  |-- Invoke-Privacy (exported)      # Calls all above in order
```

This mirrors the debloat.psm1 pattern: multiple private functions, one exported `Invoke-Privacy` entry point.

### Pattern 1: Registry Tweak Groups

**What:** Group related registry settings into logical private functions. Each function handles one concern area.
**When to use:** Every requirement in this phase.
**Example:**
```powershell
# Source: Project pattern from debloat.psm1
function Set-TelemetrySettings {
    Write-Status -Status "INFO" -Message "Configuring telemetry to minimum level"

    # AllowTelemetry=1 (Required Diagnostic Data -- minimum on Home/Pro)
    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" `
        -Name "AllowTelemetry" -Value 1 -Description "Set telemetry to Required (minimum for Home/Pro)"

    Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" `
        -Name "MaxTelemetryAllowed" -Value 1 -Description "Cap maximum telemetry to Required level"
}
```

### Pattern 2: Defensive Service Disable

**What:** Check service existence, stop if running, then disable. Wrap in try/catch for resilience.
**When to use:** PRIV-02 (services).
**Example:**
```powershell
# Source: Existing pattern from privacy.psm1 lines 15-31
foreach ($svcName in @("DiagTrack", "dmwappushservice", "WerSvc")) {
    try {
        $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
        if ($null -eq $svc) {
            Write-Status -Status "SKIP" -Message "Disable $svcName service" -Detail "Service not found"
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
```

### Pattern 3: Defensive Scheduled Task Disable

**What:** Query task existence by path, disable if found, skip if not present.
**When to use:** PRIV-07 (scheduled tasks).
**Example:**
```powershell
# Source: Adapted from debloat.psm1 Cortana task pattern (lines 255-260)
$telemetryTasks = @(
    @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "Consolidator" }
    @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "UsbCeip" }
    # ... more tasks
)

foreach ($taskDef in $telemetryTasks) {
    $task = Get-ScheduledTask -TaskName $taskDef.Name -TaskPath $taskDef.Path -ErrorAction SilentlyContinue
    if ($null -eq $task) {
        Write-Status -Status "SKIP" -Message "Disable task $($taskDef.Name)" -Detail "Not found"
        continue
    }
    if ($task.State -eq "Disabled") {
        Write-Status -Status "SKIP" -Message "Disable task $($taskDef.Name)" -Detail "Already disabled"
        continue
    }
    Disable-ScheduledTask -TaskName $taskDef.Name -TaskPath $taskDef.Path -ErrorAction SilentlyContinue | Out-Null
    Write-Status -Status "DONE" -Message "Disable task $($taskDef.Name)"
}
```

### Pattern 4: REG_SZ Values for CapabilityAccessManager

**What:** The location ConsentStore uses string values ("Allow"/"Deny"), not DWORDs. `Set-RegistryTweak` supports `-Type String`.
**When to use:** PRIV-04 location per-app control.
**Example:**
```powershell
# Set location default to Deny while allowing per-app override through Settings
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location" `
    -Name "Value" -Value "Deny" -Type String -Description "Default deny location access (per-app override via Settings)"
```

### Anti-Patterns to Avoid

- **Setting AllowTelemetry=0 on Home/Pro:** Microsoft ignores this on non-Enterprise SKUs. The value is silently treated as 1. Setting 0 is misleading and confuses anyone reading the code later.
- **Using Group Policy CloudContent keys on Home edition:** `DisableWindowsSpotlightFeatures` and similar policies under `Software\Policies\Microsoft\Windows\CloudContent` only work on Enterprise/Education editions. For Home/Pro, use the ContentDeliveryManager HKCU keys instead.
- **Deleting scheduled tasks instead of disabling:** Tasks deleted by `Unregister-ScheduledTask` cannot be recovered without reinstalling Windows features. `Disable-ScheduledTask` is reversible.
- **Disabling the DoSvc (Delivery Optimization) service:** This breaks Windows Update download acceleration. Setting DODownloadMode=0 (HTTP only) achieves "This PC only" while keeping the service functional for faster Microsoft CDN downloads.
- **Global HKLM location disable:** Setting `HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors\DisableLocation=1` completely removes the location toggle from Settings, preventing per-app override. Use HKCU ConsentStore instead.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Idempotent registry setting | Manual New-Item/Set-ItemProperty/check logic | `Set-RegistryTweak` (lib/registry.psm1) | Already handles key creation, skip-if-set, error reporting, status output |
| Service state management | Manual sc.exe or WMI calls | `Get-Service` / `Stop-Service` / `Set-Service` | Native PowerShell cmdlets, already proven in privacy.psm1 |
| Task schedule management | schtasks.exe | `Get-ScheduledTask` / `Disable-ScheduledTask` | Native PowerShell cmdlets, already used in debloat.psm1 |

**Key insight:** This phase is pure configuration. Every operation is a registry write, service disable, or scheduled task disable. The project already has patterns for all three. No new infrastructure needed.

## Common Pitfalls

### Pitfall 1: AllowTelemetry Value Confusion Across SKUs

**What goes wrong:** Scripts set AllowTelemetry=0 expecting to fully disable telemetry, but Windows Home/Pro ignores this and treats it as 1 (Required).
**Why it happens:** AllowTelemetry=0 ("Diagnostic data off") is only honored on Enterprise, Education, and Server SKUs.
**How to avoid:** Set AllowTelemetry=1 explicitly. Pair with DiagTrack service disable and telemetry task disable for actual enforcement.
**Warning signs:** Code comment says "Disable telemetry" but value is 0 on a Home/Pro system. Misleading but functionally harmless.
**Confidence:** HIGH -- verified via Microsoft Learn docs and community consensus (Win11Debloat, Sophia Script).

### Pitfall 2: Spotlight Policy Keys Don't Work on Home/Pro

**What goes wrong:** Scripts set `HKCU:\Software\Policies\Microsoft\Windows\CloudContent\DisableWindowsSpotlightFeatures=1` and expect Spotlight to be disabled, but nothing changes on Home/Pro.
**Why it happens:** The AllowWindowsSpotlight CSP and its related CloudContent policy keys are Enterprise/Education only (confirmed in Microsoft CSP docs: "Editions: Enterprise, Education").
**How to avoid:** On Home/Pro, use the user-level ContentDeliveryManager keys instead: `RotatingLockScreenEnabled=0` and `RotatingLockScreenOverlayEnabled=0`.
**Warning signs:** Spotlight still shows rotating images despite policy keys being set.
**Confidence:** HIGH -- verified via Microsoft Experience Policy CSP documentation showing Enterprise/Education only scope.

### Pitfall 3: Delivery Optimization Service vs. Registry Confusion

**What goes wrong:** Disabling the DoSvc service or setting DODownloadMode at the wrong registry path has no effect or breaks Windows Update.
**Why it happens:** Three different registry locations exist: (1) Group Policy path `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization`, (2) Config path `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Config`, (3) Per-user path under `HKU\S-1-5-20`. Only the Group Policy path is authoritative.
**How to avoid:** Use `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization\DODownloadMode=0`. Do NOT disable the DoSvc service.
**Warning signs:** Windows Update downloads are abnormally slow after changes.
**Confidence:** HIGH -- verified via Microsoft Learn Delivery Optimization Reference (DODownloadMode=0 is "HTTP Only", disables P2P but keeps Delivery Optimization functional).

### Pitfall 4: Location Disable Approach

**What goes wrong:** Setting `HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors\DisableLocation=1` completely removes the location toggle from Settings. Apps like Weather can never request location, even if user wants to grant it later.
**Why it happens:** HKLM policy overrides all user-level settings and grays out the Settings UI.
**How to avoid:** Remove the existing HKLM DisableLocation key. Instead set `HKCU:\...\CapabilityAccessManager\ConsentStore\location\Value="Deny"` to default-deny while preserving user/per-app override capability.
**Warning signs:** Settings > Privacy > Location shows toggle grayed out with "Some settings are managed by your organization."
**Confidence:** HIGH -- verified via ElevenForum tutorials and Microsoft documentation.

### Pitfall 5: Scheduled Tasks That Don't Exist on Fresh 24H2

**What goes wrong:** Script fails or shows errors for tasks that existed in earlier Windows versions but were removed in 24H2.
**Why it happens:** Microsoft removes/renames scheduled tasks across Windows versions. Tasks like `DmClient` may not exist on a fresh 24H2 install.
**How to avoid:** Always use `Get-ScheduledTask -ErrorAction SilentlyContinue` and check for null before attempting disable. Report "SKIP" for missing tasks.
**Warning signs:** Red error messages in script output for non-existent tasks.
**Confidence:** MEDIUM -- task existence varies by Windows edition and version. Defensive coding handles all cases.

## Code Examples

Verified patterns from official sources and community projects:

### Telemetry Registry Settings (PRIV-01)

```powershell
# Source: Microsoft Learn DataCollection policy + Sophia Script pattern
# Path: HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection
# AllowTelemetry: 0=Off(Enterprise only), 1=Required, 2=Enhanced, 3=Full
# MaxTelemetryAllowed: caps the maximum regardless of user Settings toggle
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" `
    -Name "AllowTelemetry" -Value 1 -Description "Set telemetry to Required (minimum for Home/Pro)"
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection" `
    -Name "MaxTelemetryAllowed" -Value 1 -Description "Cap maximum telemetry to Required level"
```

### Tailored Experiences (PRIV-03)

```powershell
# Source: Win11Debloat Disable_Telemetry.reg + ElevenForum tutorial
# Two layers: direct setting + policy (belt and suspenders)
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy" `
    -Name "TailoredExperiencesWithDiagnosticDataEnabled" -Value 0 `
    -Description "Disable tailored experiences"
Set-RegistryTweak -Path "HKCU:\Software\Policies\Microsoft\Windows\CloudContent" `
    -Name "DisableTailoredExperiencesWithDiagnosticData" -Value 1 `
    -Description "Disable tailored experiences (policy)"
```

### Online Speech Recognition (PRIV-04)

```powershell
# Source: Win11Debloat Disable_Telemetry.reg + ElevenForum tutorial
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Speech_OneCore\Settings\OnlineSpeechPrivacy" `
    -Name "HasAccepted" -Value 0 -Description "Disable online speech recognition"
```

### Find My Device (PRIV-04)

```powershell
# Source: ElevenForum tutorial, TheWindowsClub
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\FindMyDevice" `
    -Name "AllowFindMyDevice" -Value 0 -Description "Disable Find My Device"
```

### Location Per-App Default Deny (PRIV-04)

```powershell
# Source: ElevenForum, Microsoft CapabilityAccessManager docs
# REG_SZ "Deny" -- NOT DWORD. This defaults location to off for all apps
# but users can still enable per-app via Settings > Privacy > Location
Set-RegistryTweak -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\location" `
    -Name "Value" -Value "Deny" -Type String -Description "Default deny location access (per-app override via Settings)"

# Remove the existing HKLM global disable (from current code) to allow per-app control
$hklmLocationPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\LocationAndSensors"
if (Test-Path $hklmLocationPath) {
    Remove-ItemProperty -Path $hklmLocationPath -Name "DisableLocation" -ErrorAction SilentlyContinue
    Write-Status -Status "DONE" -Message "Remove global location disable" -Detail "Allows per-app control"
}
```

### Windows Spotlight Disable (PRIV-05)

```powershell
# Source: Win11Debloat Disable_Lockscreen_Tips.reg + Disable_Desktop_Spotlight.reg + ElevenForum
# Works on Home/Pro (NOT using Enterprise-only CloudContent policy keys)
$cdmPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager"

# Disable Spotlight rotating images on lock screen
Set-RegistryTweak -Path $cdmPath -Name "RotatingLockScreenEnabled" -Value 0 `
    -Description "Disable Windows Spotlight on lock screen"

# Disable "Get fun facts, tips, and more" overlay on lock screen
Set-RegistryTweak -Path $cdmPath -Name "RotatingLockScreenOverlayEnabled" -Value 0 `
    -Description "Disable lock screen tips and fun facts overlay"

# Disable lock screen tips subscribed content (belt and suspenders)
Set-RegistryTweak -Path $cdmPath -Name "SubscribedContent-338387Enabled" -Value 0 `
    -Description "Disable lock screen tips subscribed content"

# Disable Spotlight collection on desktop (policy -- works on Pro, harmless on Home)
Set-RegistryTweak -Path "HKCU:\Software\Policies\Microsoft\Windows\CloudContent" `
    -Name "DisableSpotlightCollectionOnDesktop" -Value 1 `
    -Description "Disable Windows Spotlight on desktop"
```

### Delivery Optimization (PRIV-06)

```powershell
# Source: Microsoft Learn Delivery Optimization Reference
# DODownloadMode=0 = "HTTP Only" -- disables P2P, keeps DO service for CDN acceleration
# Do NOT disable the DoSvc service
Set-RegistryTweak -Path "HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization" `
    -Name "DODownloadMode" -Value 0 -Description "Set Delivery Optimization to HTTP Only (no P2P)"
```

### Telemetry Scheduled Tasks (PRIV-07)

```powershell
# Source: Sophia Script + Win11Debloat + community consensus
# All tasks disabled (not deleted) for reversibility
$telemetryTasks = @(
    # Customer Experience Improvement Program
    @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "Consolidator" }
    @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "UsbCeip" }
    @{ Path = "\Microsoft\Windows\Customer Experience Improvement Program\"; Name = "KernelCeipTask" }
    # DM Client (Feedback)
    @{ Path = "\Microsoft\Windows\Feedback\Siuf\"; Name = "DmClient" }
    @{ Path = "\Microsoft\Windows\Feedback\Siuf\"; Name = "DmClientOnScenarioDownload" }
    # Xbox telemetry
    @{ Path = "\Microsoft\XblGameSave\"; Name = "XblGameSaveTask" }
    # Disk diagnostic data
    @{ Path = "\Microsoft\Windows\DiskDiagnostic\"; Name = "Microsoft-Windows-DiskDiagnosticDataCollector" }
    # Windows Error Reporting queue
    @{ Path = "\Microsoft\Windows\Windows Error Reporting\"; Name = "QueueReporting" }
    # Maps telemetry (downloads map data and sends usage)
    @{ Path = "\Microsoft\Windows\Maps\"; Name = "MapsToastTask" }
    @{ Path = "\Microsoft\Windows\Maps\"; Name = "MapsUpdateTask" }
)
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| AllowTelemetry=0 on all editions | AllowTelemetry=1 on Home/Pro, 0 on Enterprise | Always been this way, poorly documented | Scripts setting 0 on Home/Pro are misleading |
| Lock screen Spotlight via CloudContent policy | ContentDeliveryManager HKCU keys on Home/Pro | Windows 10 onwards | CloudContent policies are Enterprise/Education only |
| Delivery Optimization Bypass mode (100) | DODownloadMode=0 (HTTP Only) | Windows 11 deprecated Bypass | Mode 100 deprecated, can cause download failures |
| Win11Debloat uses HKLM DataCollection path | Sophia Script uses same + MaxTelemetryAllowed | 2024+ | Adding MaxTelemetryAllowed provides defense-in-depth |
| Global HKLM location disable | HKCU CapabilityAccessManager ConsentStore | Windows 10 1809+ | Per-app control preserves user flexibility |
| KB5046633 (Oct 2024) default wallpaper change | Spotlight now default on lock screen and desktop | October 2024 | Fresh 24H2 installs have Spotlight enabled by default, making explicit disable more important |

**Deprecated/outdated:**
- DODownloadMode=100 (Bypass): Deprecated in Windows 11. Use mode 0 instead.
- AllowTelemetry=0 on Home/Pro: Never actually worked. Value is silently treated as 1.

## Delivery Optimization Decision (Claude's Discretion)

**Recommendation: Registry-only approach (DODownloadMode=0). Do NOT disable DoSvc service.**

Rationale:
1. DODownloadMode=0 ("HTTP Only") fully satisfies the success criteria: "Delivery Optimization is set to 'This PC only' (no P2P sharing with internet peers)." Mode 0 disables all peer-to-peer but keeps Delivery Optimization active for Microsoft CDN download acceleration.
2. Disabling DoSvc would force fallback to raw BITS downloads, which are significantly slower for Windows Update. Microsoft's Delivery Optimization CDN uses intelligent routing even in HTTP-only mode.
3. The success criteria says "This PC only" which maps directly to no peer sharing. DODownloadMode=0 achieves this.

**Confidence:** HIGH -- Microsoft Learn documentation explicitly describes mode 0 as "disables peer-to-peer caching but still allows Delivery Optimization to download content over HTTP from the download's original source or a Microsoft Connected Cache server."

## Additional Services Research

Beyond the three core services (DiagTrack, dmwappushservice, WerSvc), the community tools (Sophia Script, Win11Debloat) do NOT recommend disabling additional telemetry services on consumer systems. The XDA article "I disabled these 5 Windows 11 background services and saw zero downsides" focuses on SysMain, Print Spooler, Fax, Remote Desktop, and Windows Search -- none of which are telemetry services, and several are useful on gaming rigs.

**Recommendation:** Stick with the three services (DiagTrack, dmwappushservice, WerSvc). Do not add additional service disables beyond what the user specified. The telemetry scheduled task disables provide the remaining coverage.

**Confidence:** HIGH -- both major community scripts agree on this limited scope.

## Existing Code Changes Required

The current `privacy.psm1` needs these specific modifications:

1. **AllowTelemetry value:** Change from 0 to 1 (line 12)
2. **Add MaxTelemetryAllowed=1:** New setting alongside AllowTelemetry
3. **Add WerSvc** to the service disable loop (line 15)
4. **Location approach:** Remove the HKLM DisableLocation=1 setting (line 47). Replace with HKCU CapabilityAccessManager ConsentStore "Deny" (REG_SZ)
5. **Add new settings:** Tailored Experiences, Online Speech Recognition, Find My Device, App Launch Tracking
6. **Add new functions:** Disable-WindowsSpotlight, Set-DeliveryOptimization, Disable-TelemetryTasks
7. **Restructure:** Split monolithic Set-PrivacySettings into logical private functions

## SubscribedContent-338387 Overlap with Phase 2

Note: `SubscribedContent-338387Enabled=0` is already set in debloat.psm1's `Suppress-Notifications` function (line 328). This key controls "Get Fun Facts, Tips, etc. on lock screen." Setting it again in privacy.psm1 is idempotent (Set-RegistryTweak skips if already set) and makes the privacy module self-contained for lock screen cleanup. The redundancy is acceptable and provides defense-in-depth.

## Open Questions

1. **DmClient task path on 24H2**
   - What we know: Sophia Script lists the DmClient task under `\Microsoft\Windows\Feedback\Siuf\`. Community sources also reference this path.
   - What's unclear: Whether this exact path exists on a fresh 24H2 Home/Pro install. The task may have been renamed or removed.
   - Recommendation: Use defensive `Get-ScheduledTask -ErrorAction SilentlyContinue` pattern. SKIP if not found. No impact if task doesn't exist.

2. **XblGameSaveTask path on 24H2**
   - What we know: This task is under `\Microsoft\XblGameSave\`. User does not use Xbox Game Bar (removed in Phase 1).
   - What's unclear: Whether the task persists after Xbox Game Bar removal. It may already be gone.
   - Recommendation: Same defensive pattern. SKIP if not found.

## Sources

### Primary (HIGH confidence)
- [Microsoft Learn: Experience Policy CSP](https://learn.microsoft.com/en-us/windows/client-management/mdm/policy-csp-experience) -- AllowWindowsSpotlight, ConfigureWindowsSpotlightOnLockScreen, AllowSpotlightCollection edition requirements (Enterprise/Education only)
- [Microsoft Learn: Delivery Optimization Reference](https://learn.microsoft.com/en-us/windows/deployment/do/waas-delivery-optimization-reference) -- DODownloadMode values, mode 0 = HTTP Only description
- [Microsoft Learn: Configure Windows Spotlight](https://learn.microsoft.com/en-us/windows/configuration/windows-spotlight/) -- Spotlight configuration options, KB5046633 default change
- [Microsoft Learn: Required diagnostic events for Windows 11 24H2](https://learn.microsoft.com/en-us/windows/privacy/required-diagnostic-events-fields-windows-11-24h2) -- 24H2 telemetry field documentation

### Secondary (MEDIUM confidence)
- [Win11Debloat (Raphire/Win11Debloat)](https://github.com/Raphire/Win11Debloat) -- Registry files for Disable_Telemetry.reg, Disable_Lockscreen_Tips.reg, Disable_Desktop_Spotlight.reg, Disable_Delivery_Optimization.reg, Disable_Location_Services.reg. Verified against official docs.
- [Sophia Script (farag2/Sophia-Script-for-Windows)](https://github.com/farag2/Sophia-Script-for-Windows) -- v7.1.0 telemetry task list, AllowTelemetry per-SKU logic, scheduled task names/paths
- [ElevenForum: Enable or Disable Tailored Experiences](https://www.elevenforum.com/t/enable-or-disable-tailored-experiences-in-windows-11.7554/) -- HKCU registry paths for Tailored Experiences
- [ElevenForum: Enable or Disable Online Speech Recognition](https://www.elevenforum.com/t/enable-or-disable-online-speech-recognition-in-windows-11.7552/) -- HasAccepted registry path
- [ElevenForum: Enable or Disable Find My Device](https://www.elevenforum.com/t/enable-or-disable-find-my-device-in-windows-11.3861/) -- AllowFindMyDevice registry path
- [ElevenForum: Enable or Disable Location Services](https://www.elevenforum.com/t/enable-or-disable-location-services-in-windows-11.3003/) -- HKLM vs HKCU location control
- [ElevenForum: Delivery Optimization](https://www.elevenforum.com/t/turn-on-or-off-windows-update-delivery-optimization-in-windows-11.3136/) -- DODownloadMode registry path confirmation

### Tertiary (LOW confidence)
- [XDA: 5 Windows 11 background services](https://www.xda-developers.com/i-disabled-these-5-windows-11-background-services-and-saw-zero-downsides/) -- Service disable recommendations (non-telemetry focused, used only to confirm no additional telemetry services recommended)

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH -- all PowerShell built-in cmdlets, project patterns well established
- Architecture: HIGH -- follows exact patterns from debloat.psm1 and existing privacy.psm1
- Registry paths: HIGH -- cross-verified between Microsoft CSP docs, Win11Debloat, and Sophia Script
- Scheduled tasks: MEDIUM -- task existence varies by Windows edition/version; defensive coding required
- Pitfalls: HIGH -- enterprise-vs-consumer edition traps well documented in official CSP docs

**Research date:** 2026-02-23
**Valid until:** 2026-04-23 (60 days -- Windows registry paths are stable across minor updates)
