# Phase 6: E: Drive Re-Registration - Research

**Researched:** 2026-02-24
**Domain:** Windows portable app registration (Start Menu shortcuts, Defender exclusions, startup entries, uninstall registry)
**Confidence:** HIGH

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- Config file approach (JSON, like packages.json) -- single source of truth for all E: drive apps
- E:\Utilities is organized in nested subfolders -- config specifies relative path per app
- Registration flags per app: M (Start Menu shortcut), S (Startup), D (Defender exclusion), U (Uninstall registry)
- P (PATH) flag removed -- user doesn't need CLI tools on PATH from E: drive
- Start Menu shortcuts: `.lnk` files in `C:\ProgramData\Microsoft\Windows\Start Menu\Programs\` for system-wide searchability
- Uninstall registry entries: `HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\{AppName}` for Add/Remove Programs visibility
- Discovery list in `edrive-discovery.md` -- user marks Y/N and flags per app, then config is built from it
- ~27 active apps identified from E:\Utilities, ~10 old/skip items (17 active marked Y)
- Apps that exist on E:\Utilities are removed from packages.json and manual-installs.md (todo captured)
- E: drive versions take priority over winget installs for: DBeaver, VS Code, darktable, DupeGuru
- E: drive versions take priority over checklists for: VLC, OBS, FanControl, MSI Afterburner, RTSS, Core Temp, IMatch, Creative Sound Blaster Connect 2
- Fallback built into E: drive module itself -- no separate checklist
- Each app config entry has optional `fallback` field with `winget` ID or `url`
- When E:\Utilities (or specific app folder) doesn't exist, collect into "missing" list
- After processing all apps, print summary with winget install commands and download URLs
- All registration types (M, S, D, U) skip if app folder missing -- consistent behavior
- Startup entries via Registry Run key: `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Run`
- Plain app name as registry value name (e.g., "FanControl" = "E:\Utilities\FanControl\FanControl.exe")
- Defender exclusions: folder path exclusions only (not process exclusions)
- Defender exclusions cover the entire app folder (exe + driver/DLL files)
- Only create exclusions if the app folder exists on disk
- Defender exclusions limited to: Core Temp, FanControl, HWiNFO64, MSI Afterburner, RTSS

### Claude's Discretion
- Config JSON schema design (field names, nesting structure)
- Module internal architecture (function decomposition)
- Exe discovery within app subfolders (how to locate the main executable)
- Start Menu shortcut creation method (COM WshShell vs New-Object)
- Uninstall registry entry fields (DisplayName, InstallLocation, Publisher, etc.)

### Deferred Ideas (OUT OF SCOPE)
None -- discussion stayed within phase scope
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| EDRV-01 | Script restores PATH environment variable entries for all E:\Utilities programs from a config manifest | **Superseded by CONTEXT.md**: P flag removed per user decision. EDRV-01 requirement text references PATH but the user explicitly decided no CLI tools need PATH from E: drive. The config manifest and module architecture satisfy the spirit of this requirement -- apps are registered via M/S/D/U flags instead. |
| EDRV-02 | Script adds Windows Defender exclusions for flagged E:\Utilities programs (FanControl/Winring0, etc.) | Covered by D flag. `Add-MpPreference -ExclusionPath` cmdlet adds folder exclusions. Requires admin elevation (already guaranteed by orchestrator). Works with Tamper Protection enabled. 5 apps flagged: Core Temp, FanControl, HWiNFO64, MSI Afterburner, RTSS. |
| EDRV-03 | Script creates startup entries (registry Run keys or Task Scheduler) for E:\Utilities programs that need auto-start | Covered by S flag. `HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run` registry entries. FanControl is the primary S-flagged app. Set-RegistryTweak from lib/registry.psm1 provides idempotent registry writes. |
</phase_requirements>

## Summary

This phase registers portable applications from `E:\Utilities` on a fresh Windows install so they appear in Start Menu search, show in Settings > Apps, auto-start on boot, and have Defender exclusions. The implementation is config-driven: a JSON manifest (`config/edrive.json`) lists each app with its registration flags, and the module iterates through the list applying each flag's operation.

All four registration operations use well-documented, stable Windows APIs available through PowerShell: WScript.Shell COM object for `.lnk` shortcut creation, `Add-MpPreference` for Defender exclusions, `Set-RegistryTweak` (existing project helper) for startup Run keys, and direct registry writes for uninstall entries. The module requires admin elevation (already enforced by the orchestrator) and follows the established config-driven module pattern from debloat.psm1 and install.psm1.

The fallback mechanism when `E:\Utilities` is absent collects all missing apps into a summary report with actionable winget install commands and download URLs. This is built into the main module loop -- not a separate codepath.

**Primary recommendation:** Implement as a single module (`modules/edrive.psm1`) reading `config/edrive.json`, with one private function per registration type (shortcuts, startup, defender, uninstall) plus a fallback reporter. Follow the Get-DebloatConfig / Get-InstallConfig pattern for config loading.

## Standard Stack

### Core
| Tool/API | Version | Purpose | Why Standard |
|----------|---------|---------|--------------|
| WScript.Shell COM | N/A (built-in) | Create `.lnk` Start Menu shortcuts | Only reliable way to create Windows shortcuts from PowerShell; used across all deployment tools |
| Add-MpPreference | Defender module (built-in) | Add folder exclusions to Windows Defender | Official Microsoft cmdlet; documented on MS Learn; works with Tamper Protection enabled |
| Set-RegistryTweak | lib/registry.psm1 (project) | Idempotent registry writes for Run keys and uninstall entries | Already in the project; handles key creation, idempotency checks, and status output |
| Set-ItemProperty | PowerShell 5.1+ (built-in) | Direct registry writes where Set-RegistryTweak doesn't apply (string values in uninstall key) | Standard PowerShell cmdlet for registry manipulation |

### Supporting
| Tool/API | Version | Purpose | When to Use |
|----------|---------|---------|-------------|
| Get-MpPreference | Defender module (built-in) | Check existing Defender exclusions for idempotency | Before calling Add-MpPreference to avoid duplicate entries |
| Test-Path | PowerShell 5.1+ | Verify app folder exists before registration | Gate every registration operation on folder existence |
| ConvertFrom-Json | PowerShell 5.1+ | Parse edrive.json config | Config loading pattern from existing modules |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| WScript.Shell COM | `New-Shortcut` (custom function) | COM approach is standard, well-documented, and battle-tested. No advantage to custom code. |
| HKCU Run key | Task Scheduler | Task Scheduler is more powerful but overkill for simple "run on login" entries. Run key is simpler, more visible, and matches user's decision. |
| `Add-MpPreference` | Direct registry exclusion writes | Registry approach is fragile and may conflict with Tamper Protection. Cmdlet is the supported API. |

## Architecture Patterns

### Recommended Config Schema (`config/edrive.json`)
```json
{
  "version": 1,
  "base_path": "E:\\Utilities",
  "apps": [
    {
      "name": "FanControl",
      "path": "FanControl",
      "exe": "FanControl.exe",
      "flags": ["M", "S", "D"],
      "fallback": { "url": "https://getfancontrol.com/" }
    },
    {
      "name": "DBeaver",
      "path": "DBeaver",
      "exe": "dbeaver.exe",
      "flags": ["M"],
      "fallback": { "winget": "DBeaver.DBeaver.Community" }
    }
  ]
}
```

**Schema design rationale:**
- `base_path`: Single root for all portable apps; checked once at module start
- `path`: Relative subfolder under base_path (handles nested structures like `MSI Afterburner/MSI Afterburner.exe`)
- `exe`: Main executable filename (explicit -- avoids fragile auto-discovery)
- `flags`: Array of registration types to apply (M/S/D/U)
- `fallback`: Optional object with either `winget` (package ID) or `url` (download page)
- Flat array (no categories) -- simpler than packages.json since there's no dependency ordering needed

### Recommended Module Structure
```
modules/edrive.psm1
  Get-EDriveConfig          # Private: reads config/edrive.json (same pattern as Get-DebloatConfig)
  New-StartMenuShortcut     # Private: creates .lnk in ProgramData Start Menu
  New-StartupEntry          # Private: creates HKCU Run key via Set-RegistryTweak
  Add-DefenderExclusion     # Private: adds folder exclusion via Add-MpPreference
  New-UninstallEntry        # Private: creates HKLM Uninstall registry key
  Remove-StaleRegistration  # Private: cleans up shortcuts/keys for missing apps (optional, Claude's discretion)
  Show-FallbackSummary      # Private: prints missing-app report with install commands
  Invoke-EDrive             # Exported: main entry point, iterates apps and dispatches
```

### Pattern 1: Config-Driven Module (from existing codebase)
**What:** Module reads a JSON config file at entry, iterates items, applies operations per item.
**When to use:** Every registration operation in this phase.
**Example:**
```powershell
# Source: modules/debloat.psm1 Get-DebloatConfig pattern
function Get-EDriveConfig {
    $configPath = Join-Path $PSScriptRoot "..\config\edrive.json"
    if (-not (Test-Path $configPath)) {
        Write-Status -Status "FAIL" -Message "E: drive config not found" -Detail $configPath
        return $null
    }
    return (Get-Content -Path $configPath -Raw | ConvertFrom-Json)
}
```

### Pattern 2: Guard-Before-Act (idempotent registration)
**What:** Check if the registration already exists before creating it. Skip with SKIP status if present.
**When to use:** Every registration type -- shortcuts, Run keys, Defender exclusions, uninstall keys.
**Example:**
```powershell
# Shortcut: check if .lnk already exists
$shortcutPath = "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\$($app.name).lnk"
if (Test-Path $shortcutPath) {
    Write-Status -Status "SKIP" -Message "Start Menu shortcut: $($app.name)" -Detail "Already exists"
    return
}

# Defender: check if path already excluded
$existing = (Get-MpPreference).ExclusionPath
if ($existing -and ($appFolder -in $existing)) {
    Write-Status -Status "SKIP" -Message "Defender exclusion: $($app.name)" -Detail "Already excluded"
    return
}

# Startup: handled by Set-RegistryTweak's built-in idempotency check
# Uninstall: check if registry key already exists
```

### Pattern 3: Fallback Collection and Report
**What:** Collect all missing apps during iteration, then print a single summary at the end.
**When to use:** When E:\Utilities base path or individual app folders don't exist.
**Example:**
```powershell
$missing = @()
foreach ($app in $config.apps) {
    $appFolder = Join-Path $config.base_path $app.path
    if (-not (Test-Path $appFolder)) {
        $missing += $app
        continue
    }
    # ... registration logic ...
}
if ($missing.Count -gt 0) {
    Show-FallbackSummary -MissingApps $missing
}
```

### Anti-Patterns to Avoid
- **Auto-discovering executables by scanning folders:** Fragile -- multiple .exe files in a folder (e.g., updater, helper processes). Config should specify the exact exe name.
- **Creating Defender exclusions for all apps:** Only hardware monitoring tools need exclusions (D flag). Over-exclusion weakens security.
- **Using HKLM Run key for startup:** HKCU is correct for user-level auto-start. HKLM runs for ALL users and is unnecessary for a personal machine.
- **Modifying system PATH variable:** User explicitly removed P flag. E: drive apps don't need PATH entries.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| .lnk shortcut creation | Binary .lnk file writer | `WScript.Shell` COM CreateShortcut | .lnk format is undocumented binary; COM object handles it correctly |
| Defender exclusion management | Direct registry writes to Defender config | `Add-MpPreference` / `Get-MpPreference` cmdlets | Registry structure is internal and changes between versions; cmdlet is the supported API |
| Idempotent registry writes | Custom check-then-set logic | `Set-RegistryTweak` from lib/registry.psm1 | Already built, tested, handles key creation + idempotency + status output |
| JSON config parsing | Manual string parsing | `ConvertFrom-Json` (built-in) | Standard PowerShell JSON support, already used in debloat.json and packages.json |

**Key insight:** Every registration operation in this phase has an existing Windows API or project helper. The only new code needed is the glue: reading config, iterating apps, dispatching to the right registration function, and collecting fallback reports.

## Common Pitfalls

### Pitfall 1: WinRing0 Driver Quarantine by Defender
**What goes wrong:** Windows Defender flags WinRing0x64.sys (used by FanControl, HWiNFO, MSI Afterburner, Core Temp) as `HackTool:Win32/Winring0` or `Trojan:Win32/Vigorf.A`. Defender quarantines the driver, causing fan control apps to fail (fans ramp to 100%).
**Why it happens:** WinRing0 has a legitimate CVE (CVE-2020-14979) -- it's a real vulnerability in the driver, but hardware monitoring apps need ring-0 access to read sensors. Microsoft began actively flagging this in late 2024/early 2025.
**How to avoid:** Create Defender folder exclusions BEFORE the first app launch. The D flag in config must be processed before S (startup) flag. Module should process D-flagged apps' exclusions first, or process all flags for each app in D -> S -> M -> U order.
**Warning signs:** FanControl logs showing "driver not found" or "access denied"; fans running at 100% after fresh install.

### Pitfall 2: Add-MpPreference Duplicate Exclusions
**What goes wrong:** Calling `Add-MpPreference -ExclusionPath` multiple times for the same path may add duplicate entries to the exclusion list. While functionally harmless, it clutters the Defender UI.
**Why it happens:** `Add-MpPreference` is an append operation -- the documentation does not guarantee deduplication.
**How to avoid:** Check `(Get-MpPreference).ExclusionPath` before adding. If the path is already in the list, skip with SKIP status.
**Warning signs:** Multiple identical entries visible in Windows Security > Virus & Threat Protection > Exclusions.

### Pitfall 3: Start Menu Shortcut Icon Resolution
**What goes wrong:** Shortcut shows generic icon instead of the app's actual icon.
**Why it happens:** IconLocation property not set, or set to a path that doesn't exist. For portable apps, the exe itself usually contains the icon.
**How to avoid:** Set `IconLocation` to `"$exePath,0"` (first icon resource in the executable). This works for virtually all portable apps. Don't try to find .ico files separately.
**Warning signs:** Generic white-page icon in Start Menu search results.

### Pitfall 4: Uninstall Registry Key Naming Collisions
**What goes wrong:** Creating an uninstall key with a name that conflicts with an existing winget-installed or MSI-installed version of the same app.
**Why it happens:** If the user later installs the app via winget (or had a previous install), both entries appear in Add/Remove Programs.
**How to avoid:** Use a distinctive subkey name with a prefix, e.g., `EDrive_FanControl` rather than just `FanControl`. This avoids collisions with official installer keys while remaining identifiable.
**Warning signs:** Duplicate entries in Settings > Apps > Installed Apps.

### Pitfall 5: Shortcut WorkingDirectory Not Set
**What goes wrong:** Portable app launches but can't find its config files, plugins, or dependencies.
**Why it happens:** Without WorkingDirectory set on the .lnk, the app starts with the system default working directory (usually System32 or the user's home).
**How to avoid:** Always set `$shortcut.WorkingDirectory` to the app's folder (same as the folder containing the exe).
**Warning signs:** App launches but reports "file not found" errors for configs or crashes on startup.

### Pitfall 6: Registry Run Key Value Exceeds 260 Characters
**What goes wrong:** Startup entry silently fails -- app doesn't auto-start.
**Why it happens:** Microsoft documentation states Run key command line values must not exceed 260 characters. Deep nested paths in E:\Utilities could approach this limit.
**How to avoid:** Paths under `E:\Utilities\` are unlikely to exceed 260 chars given the typical folder structure, but validate path length before writing. Warn if approaching limit.
**Warning signs:** App missing from startup after reboot; no error displayed.

## Code Examples

Verified patterns from official sources:

### Creating a Start Menu Shortcut (.lnk)
```powershell
# Source: Microsoft Learn - Create a desktop shortcut with Windows Script Host
# https://learn.microsoft.com/en-us/troubleshoot/windows-client/admin-development/create-desktop-shortcut-with-wsh
function New-StartMenuShortcut {
    param(
        [string]$AppName,
        [string]$ExePath,
        [string]$WorkingDir
    )
    $shortcutDir = "C:\ProgramData\Microsoft\Windows\Start Menu\Programs"
    $shortcutPath = Join-Path $shortcutDir "$AppName.lnk"

    if (Test-Path $shortcutPath) {
        Write-Status -Status "SKIP" -Message "Start Menu shortcut: $AppName" -Detail "Already exists"
        return
    }

    try {
        $wshShell = New-Object -ComObject WScript.Shell
        $shortcut = $wshShell.CreateShortcut($shortcutPath)
        $shortcut.TargetPath = $ExePath
        $shortcut.WorkingDirectory = $WorkingDir
        $shortcut.IconLocation = "$ExePath,0"
        $shortcut.Description = $AppName
        $shortcut.Save()
        Write-Status -Status "DONE" -Message "Start Menu shortcut: $AppName"
    }
    catch {
        Write-Status -Status "FAIL" -Message "Start Menu shortcut: $AppName" -Detail $_.Exception.Message
    }
    finally {
        if ($null -ne $wshShell) {
            [System.Runtime.Interopservices.Marshal]::ReleaseComObject($wshShell) | Out-Null
        }
    }
}
```

### Adding a Defender Folder Exclusion (Idempotent)
```powershell
# Source: Microsoft Learn - Add-MpPreference
# https://learn.microsoft.com/en-us/powershell/module/defender/add-mppreference
function Add-DefenderExclusion {
    param(
        [string]$AppName,
        [string]$FolderPath
    )
    $existing = (Get-MpPreference).ExclusionPath
    if ($existing -and ($FolderPath -in $existing)) {
        Write-Status -Status "SKIP" -Message "Defender exclusion: $AppName" -Detail "Already excluded"
        return
    }

    try {
        Add-MpPreference -ExclusionPath $FolderPath -Force -ErrorAction Stop
        Write-Status -Status "DONE" -Message "Defender exclusion: $AppName" -Detail $FolderPath
    }
    catch {
        Write-Status -Status "FAIL" -Message "Defender exclusion: $AppName" -Detail $_.Exception.Message
    }
}
```

### Creating a Startup Registry Entry
```powershell
# Source: Microsoft Learn - Run and RunOnce Registry Keys
# https://learn.microsoft.com/en-us/windows/win32/setupapi/run-and-runonce-registry-keys
# Uses project's Set-RegistryTweak for idempotency
function New-StartupEntry {
    param(
        [string]$AppName,
        [string]$ExePath
    )
    $runKeyPath = "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run"
    # Set-RegistryTweak handles idempotency (checks current value, skips if matching)
    Set-RegistryTweak -Path $runKeyPath -Name $AppName -Value "`"$ExePath`"" `
        -Type "String" -Description "Startup entry: $AppName"
}
```

### Creating an Uninstall Registry Entry
```powershell
# Source: Microsoft Learn - Uninstall Registry Key
# https://learn.microsoft.com/en-us/windows/win32/msi/uninstall-registry-key
function New-UninstallEntry {
    param(
        [string]$AppName,
        [string]$InstallLocation,
        [string]$ExePath
    )
    $keyPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\EDrive_$AppName"

    if (Test-Path $keyPath) {
        Write-Status -Status "SKIP" -Message "Uninstall entry: $AppName" -Detail "Already registered"
        return
    }

    try {
        New-Item -Path $keyPath -Force | Out-Null
        # Required fields
        Set-ItemProperty -Path $keyPath -Name "DisplayName" -Value $AppName -Type String -Force
        Set-ItemProperty -Path $keyPath -Name "InstallLocation" -Value $InstallLocation -Type String -Force
        # Recommended fields
        Set-ItemProperty -Path $keyPath -Name "DisplayIcon" -Value "$ExePath,0" -Type String -Force
        Set-ItemProperty -Path $keyPath -Name "NoModify" -Value 1 -Type DWord -Force
        Set-ItemProperty -Path $keyPath -Name "NoRepair" -Value 1 -Type DWord -Force
        # Mark as portable (no uninstaller -- just shows location)
        Set-ItemProperty -Path $keyPath -Name "UninstallString" -Value "" -Type String -Force
        Write-Status -Status "DONE" -Message "Uninstall entry: $AppName"
    }
    catch {
        Write-Status -Status "FAIL" -Message "Uninstall entry: $AppName" -Detail $_.Exception.Message
    }
}
```

### Fallback Summary Report
```powershell
function Show-FallbackSummary {
    param(
        [array]$MissingApps
    )
    Write-Host ""
    Write-Status -Status "INFO" -Message "Missing E: drive apps" -Detail "$($MissingApps.Count) app(s) not found"

    $wingetApps = $MissingApps | Where-Object { $_.fallback.winget }
    $urlApps = $MissingApps | Where-Object { $_.fallback.url -and -not $_.fallback.winget }
    $noFallback = $MissingApps | Where-Object { -not $_.fallback }

    if ($wingetApps.Count -gt 0) {
        Write-Host ""
        Write-Host "  Install via winget:" -ForegroundColor Cyan
        foreach ($app in $wingetApps) {
            Write-Host "    winget install --id $($app.fallback.winget) --exact" -ForegroundColor White
        }
    }

    if ($urlApps.Count -gt 0) {
        Write-Host ""
        Write-Host "  Download manually:" -ForegroundColor Cyan
        foreach ($app in $urlApps) {
            Write-Host "    $($app.name): $($app.fallback.url)" -ForegroundColor White
        }
    }

    if ($noFallback.Count -gt 0) {
        Write-Host ""
        Write-Host "  No fallback available:" -ForegroundColor Yellow
        foreach ($app in $noFallback) {
            Write-Host "    $($app.name)" -ForegroundColor Yellow
        }
    }
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| WinRing0 ignored by Defender | WinRing0 actively flagged as HackTool/Trojan | Late 2024 - early 2025 | Defender folder exclusions are mandatory for hardware monitoring tools BEFORE first launch |
| `setx PATH` for CLI tools | PATH flag removed per user decision | Phase 6 discussion (2026-02-25) | No PATH manipulation needed; simplifies module |
| Task Scheduler for startup | Registry Run key | User decision | Simpler, more transparent, easier to audit |

**Deprecated/outdated:**
- Process-level Defender exclusions: User decided folder-level only; folder exclusions cover all files including drivers/DLLs
- HKLM Run keys: HKCU is correct for single-user personal machine; HKLM would run for all users unnecessarily

## Open Questions

1. **Exact exe filenames for each app**
   - What we know: The discovery list names 17 active apps with their folder names
   - What's unclear: The exact .exe filename within each subfolder (e.g., is it `FanControl.exe`, `FanControl64.exe`, `FanControl_x64.exe`?)
   - Recommendation: The config should specify the exe name per app. User populates this when building edrive.json from the discovery list. Planner should include a task to create the config with real data (similar to how packages.json was populated in Phase 5 Plan 3).

2. **MSI Afterburner + RTSS startup relationship**
   - What we know: MSI Afterburner typically auto-starts RTSS as a companion. Both are flagged as S in the discovery list.
   - What's unclear: Whether adding both to Run keys causes duplicate RTSS instances or conflicts
   - Recommendation: Add both as separate Run key entries. RTSS has its own standalone mode and won't conflict. If MSI Afterburner's internal "start with Windows" setting was previously configured, the Run key entry is additive but harmless.

3. **UninstallString for portable apps**
   - What we know: The Uninstall registry key requires UninstallString, but portable apps have no uninstaller
   - What's unclear: Whether an empty UninstallString causes issues in Settings > Apps
   - Recommendation: Set UninstallString to empty string. Windows handles this gracefully -- the app appears in the list but the "Uninstall" button either does nothing or is grayed out. This is acceptable for portable apps where the user knows to just delete the folder.

## Sources

### Primary (HIGH confidence)
- [Microsoft Learn - Add-MpPreference](https://learn.microsoft.com/en-us/powershell/module/defender/add-mppreference?view=windowsserver2025-ps) - ExclusionPath parameter, syntax, elevation requirements
- [Microsoft Learn - Run and RunOnce Registry Keys](https://learn.microsoft.com/en-us/windows/win32/setupapi/run-and-runonce-registry-keys) - Run key paths, 260 char limit, HKCU vs HKLM behavior
- [Microsoft Learn - Uninstall Registry Key](https://learn.microsoft.com/en-us/windows/win32/msi/uninstall-registry-key) - Registry value names, required fields
- [Microsoft Learn - Create desktop shortcut with WSH](https://learn.microsoft.com/en-us/troubleshoot/windows-client/admin-development/create-desktop-shortcut-with-wsh) - WScript.Shell COM shortcut creation
- [NSIS - Add uninstall information to Add/Remove Programs](https://nsis.sourceforge.io/Add_uninstall_information_to_Add/Remove_Programs) - Comprehensive list of uninstall registry values (DisplayName, NoModify, NoRepair, EstimatedSize, etc.)

### Secondary (MEDIUM confidence)
- [Microsoft Support - WinRing0 alert](https://support.microsoft.com/en-us/windows/microsoft-defender-antivirus-alert-vulnerabledriver-winnt-winring0-eb057830-d77b-41a2-9a34-015a5d203c42) - Official Microsoft advisory confirming WinRing0 detection is intentional
- [PCWorld - WinRing0 flagging](https://www.pcworld.com/article/2912435/if-windows-defender-flags-winring0-on-your-gaming-pc-pay-attention.html) - Confirms affected apps list and timeline (March 2025)
- [GitHub FanControl Issue #3016](https://github.com/Rem0o/FanControl.Releases/issues/3016) - FanControl tracked as virus by Windows Defender

### Tertiary (LOW confidence)
- Add-MpPreference duplicate behavior: No authoritative source confirms whether Add-MpPreference deduplicates automatically. Research recommends defensive check via Get-MpPreference before adding.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - All APIs are built-in Windows/PowerShell, documented on Microsoft Learn, well-established
- Architecture: HIGH - Follows existing project patterns (config-driven modules from debloat/install), JSON config schema matches project conventions
- Pitfalls: HIGH - WinRing0 issue is well-documented with multiple primary sources; shortcut/registry pitfalls are well-known in deployment tooling

**Research date:** 2026-02-24
**Valid until:** 2026-03-24 (stable domain -- Windows APIs don't change frequently)
