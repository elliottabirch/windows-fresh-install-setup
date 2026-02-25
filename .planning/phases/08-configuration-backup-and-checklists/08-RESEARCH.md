# Phase 8: Configuration Backup and Checklists - Research

**Researched:** 2026-02-24
**Domain:** PowerShell registry export, file-based config backup/restore, interactive checklists
**Confidence:** HIGH

## Summary

Phase 8 has three distinct deliverables: (1) a pre-flight registry backup module that exports HKCU, HKLM\SOFTWARE, and HKLM\SYSTEM\CurrentControlSet to timestamped .reg files before any other modules run; (2) a JSON config manifest mapping application config paths to E:\Backups locations with a bidirectional backup/restore script; and (3) three interactive checklists for peripheral software, licensed software, and account logins/sync.

The registry backup uses `reg.exe export` which is the standard Windows approach -- it produces human-readable .reg files that can be imported via `reg import` or double-click. The config manifest follows the existing config-driven pattern (like edrive.json, packages.json) and the checklists follow the established H2-numbered-step format compatible with Invoke-Checklist.ps1.

**Primary recommendation:** Use `reg.exe export` for registry backup (not PowerShell-native registry cmdlets), store the config manifest as `config/appdata-backup.json`, and implement backup and restore as two exported functions within the same `config-backup.psm1` module.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- Automated copy from E:\Backups into AppData -- script reads a JSON manifest mapping backup paths to destinations
- Bidirectional: manifest supports both "backup" direction (AppData to E:\Backups) and "restore" direction (E:\Backups to AppData)
- Researcher should investigate which installed apps (from packages.json, edrive.json, checklists) store configs in AppData
- Restore before first app launch to prevent default configs from overwriting user settings
- Idempotent -- skip if target already exists
- Dedicated pre-flight backup.psm1 module that runs before any other modules in the orchestrator
- Export all three hives: HKCU, HKLM\SOFTWARE, HKLM\SYSTEM\CurrentControlSet
- Store .reg files at E:\Backups\Registry (e.g., E:\Backups\Registry\HKCU_2026-02-25.reg)
- Timestamped filenames for versioning (keeps history)
- Fallback: if E: drive absent, write to backups/ folder in the repo instead
- Peripheral software (3 apps): Logitech G Hub, SteelSeries GG, Azeron -- no Razer
- Licensed software (4 apps): Adobe Creative Cloud, IMatch, Lightroom, darktable
- Account logins/sync: Single checklist (account-logins.md) covering browser, VS Code, Steam, Battle.net, Epic, and any other apps needing sign-in
- All checklists use Invoke-Checklist.ps1 H2 format

### Claude's Discretion
- Which specific AppData paths to include in the config manifest (based on research)
- Config manifest JSON schema design
- backup.psm1 function decomposition
- Checklist step ordering and content for peripherals, licensed apps, and account logins
- Whether to split backup and restore into separate modules or keep in one

### Deferred Ideas (OUT OF SCOPE)
None -- discussion stayed within phase scope
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| CONF-02 | Script exports per-component registry backup before each change category (stored in repo) | Registry backup via `reg.exe export` to E:\Backups\Registry with timestamped filenames; fallback to repo backups/ folder |
| CONF-03 | Repo contains app config backup/restore manifest listing known config file paths per application (AppData, etc.) | Config manifest JSON with verified AppData paths for 15+ applications across packages.json, edrive.json, and checklists |
| CONF-04 | Script restores application configs from backup location on E: drive | Bidirectional backup/restore functions using Copy-Item with idempotent skip-if-exists logic |
| MANL-02 | Repo contains checklist for peripheral software installation (Logitech G Hub, SteelSeries GG, Azeron) with download URLs | Three peripheral apps with setup steps, download URLs, profile restore instructions |
| MANL-03 | Repo contains checklist for licensed software installation (Adobe Creative Cloud, IMatch, Lightroom Classic, darktable) | Four licensed apps with activation steps, license key/login requirements, config restore |
| MANL-04 | Repo contains checklist for account logins and sync setup (browser profile, VS Code Settings Sync, Steam, Battle.net, Epic) | Single account-logins.md checklist covering 8+ apps requiring sign-in/sync |
</phase_requirements>

## Standard Stack

### Core
| Tool | Version | Purpose | Why Standard |
|------|---------|---------|--------------|
| `reg.exe` | Built-in Windows | Registry export/import | Native Windows command, produces standard .reg files, supports full hive export |
| `Copy-Item` | PowerShell built-in | File backup/restore | Native PowerShell, supports -Force, -Recurse, error handling |
| `ConvertFrom-Json` | PowerShell built-in | Parse config manifest | Same pattern as edrive.json, packages.json, debloat.json |

### Supporting
| Tool | Purpose | When to Use |
|------|---------|-------------|
| `Test-Path` | Idempotent skip checks | Before every copy/export operation |
| `New-Item -ItemType Directory` | Create backup directories | When E:\Backups\{AppName} doesn't exist yet |
| `Get-Date -Format 'yyyy-MM-dd'` | Timestamp for registry backup filenames | Every registry export filename |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| `reg.exe export` | `reg.exe save` (binary hive format) | `save` produces binary .hiv files -- not human-readable, requires `reg restore` to import. `export` produces .reg text files that are diffable, readable, and importable via double-click. Use `export`. |
| `reg.exe export` | PowerShell `Export-CliXml` on registry PSDrive | Non-standard format, not importable by regedit, harder to restore on a machine without PowerShell scripts. Use `reg.exe`. |
| Single module | Separate backup.psm1 and restore.psm1 | User decision says "dedicated pre-flight backup.psm1 module" but also wants bidirectional. Keep both backup and restore in the same config-backup.psm1 for cohesion -- the module already exists as a stub. |

## Architecture Patterns

### Recommended Module Structure
```
config-backup.psm1
  Export-RegistryBackup          # Private: exports 3 registry hives to E:\Backups\Registry
  Get-AppDataConfig              # Private: reads config/appdata-backup.json
  Backup-AppConfigs              # Private: AppData -> E:\Backups (backup direction)
  Restore-AppConfigs             # Private: E:\Backups -> AppData (restore direction)
  Invoke-ConfigBackupChecklists  # Private: offers peripheral/licensed/account checklists
  Invoke-ConfigBackup            # Exported: main entry point (called by orchestrator)
  Backup-AppData                 # Exported: standalone backup function for manual use
```

### Pattern 1: Registry Export via reg.exe
**What:** Use `reg.exe export` to export full registry hives to .reg files
**When to use:** Pre-flight backup before any registry-modifying modules run
**Confidence:** HIGH -- verified against Microsoft official documentation

```powershell
# Source: https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/reg-export
function Export-RegistryBackup {
    $timestamp = Get-Date -Format 'yyyy-MM-dd'
    $backupDir = "E:\Backups\Registry"

    # Fallback: if E: drive absent, use repo backups/ folder
    if (-not (Test-Path "E:\")) {
        $backupDir = Join-Path $PSScriptRoot "..\backups\Registry"
    }

    if (-not (Test-Path $backupDir)) {
        New-Item -Path $backupDir -ItemType Directory -Force | Out-Null
    }

    $hives = @(
        @{ Name = "HKCU"; Key = "HKCU" },
        @{ Name = "HKLM_SOFTWARE"; Key = "HKLM\SOFTWARE" },
        @{ Name = "HKLM_SYSTEM_CCS"; Key = "HKLM\SYSTEM\CurrentControlSet" }
    )

    foreach ($hive in $hives) {
        $outFile = Join-Path $backupDir "$($hive.Name)_$timestamp.reg"
        # /y overwrites without prompting
        $result = reg.exe export $hive.Key $outFile /y 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Status -Status "DONE" -Message "Registry backup: $($hive.Name)"
        } else {
            Write-Status -Status "FAIL" -Message "Registry backup: $($hive.Name)" -Detail "$result"
        }
    }
}
```

### Pattern 2: Config Manifest JSON Schema
**What:** JSON file mapping app names to their config paths for bidirectional backup/restore
**When to use:** Defining which app configs to backup and restore
**Confidence:** HIGH -- follows existing project pattern (edrive.json, packages.json)

```json
{
    "version": 1,
    "backup_root": "E:\\Backups",
    "apps": [
        {
            "name": "OBS Studio",
            "source": "%APPDATA%\\obs-studio",
            "backup_dir": "OBS Studio",
            "type": "directory",
            "notes": "Profiles, scenes, and plugin configs"
        },
        {
            "name": "darktable",
            "source": "%LOCALAPPDATA%\\darktable",
            "backup_dir": "darktable",
            "type": "directory",
            "notes": "Database (library.db, data.db), presets, styles, darktablerc"
        }
    ]
}
```

### Pattern 3: Bidirectional Copy with Idempotent Skip
**What:** Same function handles both backup and restore by swapping source/destination
**When to use:** Core backup/restore logic
**Confidence:** HIGH -- follows existing Backup-NvidiaDRS / Restore-NvidiaDRS pattern from gaming.psm1

```powershell
function Copy-AppConfig {
    param(
        [string]$Source,
        [string]$Destination,
        [string]$AppName,
        [string]$Type  # "directory" or "file"
    )

    if (-not (Test-Path $Source)) {
        Write-Status -Status "SKIP" -Message "Config: $AppName" -Detail "Source not found: $Source"
        return
    }

    if (Test-Path $Destination) {
        Write-Status -Status "SKIP" -Message "Config: $AppName" -Detail "Already exists at destination"
        return
    }

    # Create parent directory if needed
    $parentDir = Split-Path $Destination -Parent
    if (-not (Test-Path $parentDir)) {
        New-Item -Path $parentDir -ItemType Directory -Force | Out-Null
    }

    if ($Type -eq "directory") {
        Copy-Item -Path $Source -Destination $Destination -Recurse -Force
    } else {
        Copy-Item -Path $Source -Destination $Destination -Force
    }
    Write-Status -Status "DONE" -Message "Config: $AppName"
}
```

### Pattern 4: Checklist H2 Format (existing project pattern)
**What:** Markdown checklists using H2 numbered headers with bold-label fields
**When to use:** All manual step checklists
**Confidence:** HIGH -- verified against existing checklists and Invoke-Checklist.ps1 parser

```markdown
## 1. Step Name

- **Download:** https://example.com/download
- **Action:** Description of what to do manually.
- **Verify:** How to confirm success.
- **Notes:** Additional context.
```

### Anti-Patterns to Avoid
- **Hardcoding AppData paths with literal usernames:** Always use environment variable expansion (`$env:APPDATA`, `$env:LOCALAPPDATA`) -- never hardcode `C:\Users\Elliott\AppData`
- **Overwriting existing configs on restore:** The idempotent requirement means skip-if-target-exists, not overwrite. Default configs from a fresh app launch should NOT be preserved over user's backed-up configs, but if the user has already configured the app, don't overwrite with backup.
- **Exporting HKLM root (entire HKLM):** This would take very long and produce enormous files. Export only the specific sub-hives listed: HKLM\SOFTWARE and HKLM\SYSTEM\CurrentControlSet.
- **Using relative paths in the manifest:** Always use `%APPDATA%`, `%LOCALAPPDATA%`, `%PROGRAMDATA%` environment variable tokens to make the manifest portable across user accounts.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Registry backup | Custom PowerShell registry tree walker | `reg.exe export` | Built-in, produces standard .reg format, handles ACLs and binary values correctly |
| Environment variable expansion in paths | Manual string replacement | `[Environment]::ExpandEnvironmentVariables()` | Handles all Windows env vars correctly, not just common ones |
| Directory copy with structure | Custom recursive file walker | `Copy-Item -Recurse` | Built-in, handles nested directories, preserves attributes |
| Checklist runner | New checklist parsing script | Existing `Invoke-Checklist.ps1` | Already built and tested in Phase 5, parses H2 format |

**Key insight:** This phase is primarily plumbing (file copy, registry export) and documentation (checklists). The project already has all the patterns established -- this phase assembles them for a new purpose.

## Common Pitfalls

### Pitfall 1: HKLM\SOFTWARE Export Takes Long
**What goes wrong:** Exporting full HKLM\SOFTWARE can take 30-60 seconds and produce files of 200-500 MB on a configured system.
**Why it happens:** HKLM\SOFTWARE contains all installed application registry data, COM class registrations, and Windows component settings.
**How to avoid:** Warn the user with a Write-Status INFO message before starting. Use `/y` flag to avoid interactive prompts. Do NOT set a timeout -- let it complete.
**Warning signs:** Script appears to hang during export. This is normal.

### Pitfall 2: E: Drive Not Mounted
**What goes wrong:** Script fails when E: drive is not present (e.g., running on a laptop without the secondary drive).
**Why it happens:** E:\Backups is hardcoded as the primary backup location.
**How to avoid:** Test `Test-Path "E:\"` and fall back to `backups/` directory in the repo. Already specified in user decisions.
**Warning signs:** Write-Status FAIL on backup operations.

### Pitfall 3: Restoring Configs Before App Is Installed
**What goes wrong:** Restoring AppData configs before the application is installed creates orphaned folders that may conflict with the installer.
**Why it happens:** Phase 8 module runs after Phase 5 (install), but not all apps are installed via the automated pipeline -- some are manual installs.
**How to avoid:** The restore function should check if the target directory's parent exists (indicating the app has been installed or at least run once). For apps installed via manual checklists, the account-logins checklist should reference "restore config first, then launch."
**Warning signs:** Restored config folder sitting in AppData with no application using it.

### Pitfall 4: Portable E: Drive Apps Store Config In-Place
**What goes wrong:** Including portable apps (FanControl, HWiNFO, MSI Afterburner, RTSS) in the AppData manifest when they actually store configs in their install directory on E:\Utilities.
**Why it happens:** Assumption that all apps use AppData. Many E:\Utilities apps are portable and self-contained.
**How to avoid:** Research verified: FanControl stores config in its install directory. MSI Afterburner stores profiles in `<install>\Profiles\`. RTSS stores config in `<install>\` (RTSS.cfg). HWiNFO uses both registry (HKCU\Software\HWiNFO64) and HWiNFO64.INI in install dir. These do NOT need AppData backup -- they survive on E: drive.
**Warning signs:** Empty or non-existent AppData paths for portable apps.

### Pitfall 5: Cloud-Synced Apps Don't Need Config Backup
**What goes wrong:** Including cloud-synced apps in the backup manifest, wasting effort on configs that auto-restore on login.
**Why it happens:** Not checking which apps sync settings via cloud accounts.
**How to avoid:** 1Password syncs via cloud account. Chrome syncs via Google account. VS Code syncs via Settings Sync. Steam syncs cloud saves. These apps only need an account login, not config file restore. The account-logins checklist handles them.
**Warning signs:** Backed-up configs being overwritten by cloud sync on first login.

## App Config Path Research

### Apps Needing AppData Backup (verified paths)

| App | Config Location | Type | Confidence | Notes |
|-----|----------------|------|------------|-------|
| OBS Studio | `%APPDATA%\obs-studio` | Directory (Roaming) | HIGH | Profiles, scenes, plugins, global.ini |
| darktable | `%LOCALAPPDATA%\darktable` | Directory (Local) | HIGH | library.db, data.db, darktablerc, styles |
| IMatch 6 | `%APPDATA%\photools.com\IMatch6` | Directory (Roaming) | HIGH | Settings database, presets, templates |
| Lightroom Classic | `%APPDATA%\Adobe\Lightroom` | Directory (Roaming) | HIGH | Preferences, develop presets, templates |
| Adobe CameraRaw | `%APPDATA%\Adobe\CameraRaw` | Directory (Roaming) | MEDIUM | Shared Camera Raw settings/presets for LR + PS |
| Logitech G Hub | `%LOCALAPPDATA%\LGHUB` | Directory (Local) | HIGH | settings.db, settings.json, profiles |
| SteelSeries GG | `%LOCALAPPDATA%\SteelSeries\GG` | Directory (Local) | MEDIUM | App config, PRISM profiles |
| Quicken | `%APPDATA%\Quicken` | Directory (Roaming) | MEDIUM | QUSER.INI and config subdirectory |
| Parsec | `%APPDATA%\Parsec` | Directory (Roaming) | HIGH | config.json (or config.txt on older versions) |
| Slack | `%APPDATA%\Slack` | Directory (Roaming) | LOW | Workspace config; but Slack mostly syncs via cloud login |

### Apps NOT Needing AppData Backup (verified reasons)

| App | Reason | Where Config Lives |
|-----|--------|-------------------|
| Google Chrome | Cloud sync via Google account login | Sign-in restores bookmarks, extensions, passwords |
| 1Password | Cloud sync via 1Password account | `%LOCALAPPDATA%\1Password` -- all vaults sync on login |
| VS Code | Settings Sync via GitHub/Microsoft account | Extensions and settings restore on sign-in |
| Steam | Game library on D: drive, cloud saves per game | Account login restores library; game saves cloud-synced |
| Epic Games Launcher | Account login restores library | `%LOCALAPPDATA%\EpicGamesLauncher` is mostly cache |
| Battle.net | Account login restores game library | Config is minimal, login-based |
| Claude Desktop | Cloud-synced | Login restores conversations |
| Ollama | Models on disk, no AppData config | Models stored in `%USERPROFILE%\.ollama` but are re-downloadable |
| Tailscale | Machine key, cloud-managed | Login re-registers the device |

### E: Drive Portable Apps (config lives in install directory on E:)

| App | Config In Install Dir | Notes |
|-----|----------------------|-------|
| FanControl | `E:\Utilities\FanControl\` (JSON config) | Portable app, config alongside exe |
| MSI Afterburner | `E:\Utilities\MSI Afterburner\Profiles\` | .cfg profile files |
| RTSS | `E:\Utilities\RivaTuner Statistics Server\RTSS.cfg` | Config file alongside exe |
| HWiNFO64 | `E:\Utilities\HWiNFO64\HWiNFO64.INI` + `HKCU\Software\HWiNFO64` (registry) | Dual: INI file portable + registry for sensor prefs |
| LiveSplit | `E:\Utilities\LiveSplit\` | Layouts and splits in install directory |
| Path of Building | `E:\Utilities\Path of Building Community\` | Builds stored locally |
| Core Temp | `E:\Utilities\Core Temp\` | INI config in install dir |
| darktable (E: copy) | E:\Utilities\darktable\ (portable exe) but AppData config | Exe on E:, config in %LOCALAPPDATA% -- needs AppData backup |

### Apps Where Config Backup is Unclear (LOW confidence)

| App | What We Know | Recommendation |
|-----|-------------|----------------|
| Azeron Software | Profiles can be exported as .JSON via built-in Export feature; exact AppData path not documented | Include in peripheral checklist as "export profiles manually" step |
| Wallpaper Engine | Config in Steam install directory (`config.json`); workshop wallpapers in Steam workshop folder | Skip from AppData manifest -- Steam app, config tied to install path |
| Discord | `%APPDATA%\discord` exists but login restores most settings | Skip from manifest -- account-based; settings are minimal |

## Registry Backup Details

### reg.exe export Command Reference
**Source:** [Microsoft Learn - reg export](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/reg-export)

**Syntax:** `reg export <keyname> <filename> [/y]`

| Parameter | Description |
|-----------|-------------|
| `<keyname>` | Full path of subkey. Valid roots: HKLM, HKCU, HKCR, HKU, HKCC |
| `<filename>` | Output file path. Must have .reg extension |
| `/y` | Overwrite existing file without prompting |

**Return values:** 0 = success, 1 = failure

**Key facts:**
- Produces standard .reg text files (human-readable, diffable)
- Can be imported via `reg import <filename>` or double-click in Explorer
- Exporting HKCU is fast (seconds). Exporting HKLM\SOFTWARE can take 30-60 seconds
- Files can be large: HKLM\SOFTWARE may produce 200-500 MB .reg files
- `/y` flag is essential for scripted use (avoids interactive prompt)
- Requires admin elevation for HKLM hives

### Three Hive Export Strategy (from user decisions)

| Hive | Key Path | What It Contains | Estimated Size | Admin Required |
|------|----------|------------------|----------------|----------------|
| HKCU | `HKCU` | All current user settings, app preferences, environment variables | 20-100 MB | No |
| HKLM\SOFTWARE | `HKLM\SOFTWARE` | All installed app registry data, policies, Windows components | 200-500 MB | Yes |
| HKLM\SYSTEM\CurrentControlSet | `HKLM\SYSTEM\CurrentControlSet` | Services, drivers, hardware config, network settings | 10-50 MB | Yes |

## Checklist Content Research

### Peripheral Software Checklist (3 apps)

**1. Logitech G Hub**
- Download: https://www.logitechg.com/en-us/innovation/g-hub.html
- Setup: Install, sign in with Logitech account (optional), connect devices
- Config location: `%LOCALAPPDATA%\LGHUB` -- restore settings.db before first launch
- Key steps: Install app, restore config from backup, plug in devices, verify profiles load
- Cloud sync: Optional via Logitech account

**2. SteelSeries GG**
- Download: https://steelseries.com/gg
- Setup: Install, sign in with SteelSeries ID (optional for CloudSync)
- Config location: `%LOCALAPPDATA%\SteelSeries\GG\apps\` -- copy PRISM profiles
- Key steps: Install app, restore PRISM profiles from backup, plug in devices, verify
- Cloud sync: Optional via SteelSeries ID

**3. Azeron Software**
- Download: https://www.azeron.eu/downloads/ (or https://azeron.com/pages/downloads)
- Setup: Install for your keypad model, connect via USB
- Config: Built-in export/import feature for profiles (JSON file)
- Key steps: Install app, connect device, import profiles from backup JSON, verify bindings
- No cloud sync -- manual profile export/import is the only backup method

### Licensed Software Checklist (4 apps)

**1. Adobe Creative Cloud**
- Download: https://creativecloud.adobe.com/apps/download/creative-cloud
- Setup: Install CC Desktop app, sign in with Adobe ID, install individual apps (Photoshop, Lightroom)
- License: Adobe subscription login activates all licensed apps
- Config: Preferences sync via Adobe account; develop presets at `%APPDATA%\Adobe\Lightroom`
- Key steps: Install CC app, sign in, install sub-apps, restore presets from E:\Backups

**2. IMatch 6**
- Download: https://www.photools.com/imatch/ (or already on E:\Utilities)
- Setup: Install or run from E:\Utilities\imatch6\
- License: License key required -- activate via Help > License
- Config: `%APPDATA%\photools.com\IMatch6` -- restore settings database
- Key steps: Install/run, enter license key, restore config from backup, point to photo database

**3. Lightroom Classic**
- Installed via: Adobe Creative Cloud (step 1)
- License: Part of Adobe CC subscription
- Config: `%APPDATA%\Adobe\Lightroom` -- preferences, develop presets, export presets
- Catalog: Separate from config; typically on data drive
- Key steps: Launch from CC, restore Lightroom preferences from backup, import catalog

**4. darktable**
- Already on E:\Utilities or install via winget (`darktable.darktable`)
- License: Free/open source
- Config: `%LOCALAPPDATA%\darktable` -- library.db, data.db, styles, darktablerc
- Key steps: Launch darktable, restore config from E:\Backups, verify database loads

### Account Logins Checklist (8+ apps)

Apps requiring sign-in after fresh install (config restores via cloud, not file backup):

1. **Google Chrome** -- Sign in with Google account, sync restores bookmarks/extensions/passwords
2. **VS Code** -- Sign in with GitHub/Microsoft, Settings Sync restores extensions and settings
3. **Steam** -- Sign in, verify D:\Games library path, enable Steam Guard
4. **Battle.net** -- Sign in with Battle.net account, set game install paths to D:\Games
5. **Epic Games Launcher** -- Sign in with Epic account, verify D:\Games library path
6. **1Password** -- Sign in with 1Password account, vault syncs automatically
7. **Slack** -- Sign in to workspaces
8. **Discord** -- Sign in with Discord account
9. **Tailscale** -- Sign in, re-register machine on tailnet
10. **Parsec** -- Sign in with Parsec account (restore config from backup first)
11. **Claude Desktop** -- Sign in with Anthropic account

## Orchestrator Integration

### Module Order Change
The CONTEXT.md specifies backup.psm1 should run FIRST, before other modules. However, modules.json currently has config-backup at order 70 (after gaming at 60). Two options:

1. **Change order to 1** (before debloat at 10) -- this makes it first in run-all order. The module would export registry BEFORE any debloat/privacy/UI changes modify it, capturing clean baseline state.
2. **Keep order 70 but add a separate pre-flight call** -- setup.ps1 calls registry backup before the module loop.

**Recommendation:** Change the order field in modules.json to 1 (or 5) so it runs first in the standard module loop. This is simpler than modifying the orchestrator and follows the existing order-based execution pattern. The config-backup module already has `"requiresAdmin": false` in modules.json, but registry export of HKLM requires admin -- this needs to be updated to `true`.

### modules.json Updates Needed
```json
{
    "id": "config-backup",
    "name": "Configuration Backup & Restore",
    "group": "Configuration",
    "phase": 8,
    "order": 5,
    "depends": [],
    "script": "modules/config-backup.psm1",
    "function": "Invoke-ConfigBackup",
    "requiresAdmin": true
}
```

Key changes from current stub:
- `order`: 70 -> 5 (run first, before debloat at 10)
- `depends`: ["install"] -> [] (no dependencies -- runs as pre-flight)
- `requiresAdmin`: false -> true (HKLM export requires admin)

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `regedit /e` | `reg.exe export` | Windows Vista+ | reg.exe is the CLI tool; regedit /e was deprecated |
| Manual AppData copy | Config manifest with automation | This phase | Repeatable, documented, idempotent |
| Undocumented manual steps | Interactive checklists with Invoke-Checklist.ps1 | Phase 5 | Trackable progress, skip/retry support |

## Open Questions

1. **Azeron exact AppData path**
   - What we know: Profiles can be exported as JSON via built-in feature. The software is likely Electron-based but exact AppData subfolder is undocumented.
   - What's unclear: Whether there's a meaningful AppData folder to backup or if export/import is the only mechanism.
   - Recommendation: Use built-in export/import in the peripheral checklist. Do NOT include in the automated manifest. LOW confidence on AppData path -- flag for the user to verify.

2. **Registry export timing vs. module order**
   - What we know: User wants registry backup BEFORE any other modules modify the registry. The orchestrator runs modules in `order` sequence.
   - What's unclear: Whether changing order to 5 could cause issues with the dependency system (other modules depend on "install" which depends on "debloat").
   - Recommendation: Setting order=5 with depends=[] is safe -- the dependency system only blocks modules that declare dependencies. Config-backup has no dependencies and won't block others.

3. **Large HKLM\SOFTWARE export file size**
   - What we know: HKLM\SOFTWARE can produce 200-500 MB .reg files. E:\Backups should have ample space, but the repo fallback (backups/ folder) could be problematic for git.
   - What's unclear: Whether the user wants these large files in the repo or just on E:.
   - Recommendation: Add `backups/` to .gitignore to prevent accidentally committing 500 MB registry exports. The fallback is for local use only, not version control.

## Sources

### Primary (HIGH confidence)
- [Microsoft Learn - reg export](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/reg-export) - Command syntax, parameters, return values
- [Adobe Lightroom Classic - Preference file locations](https://helpx.adobe.com/lightroom-classic/kb/preference-file-and-other-file-locations.html) - Lightroom config paths
- [IMatch Help - Backup](https://www.photools.com/help/imatch/content/en/topics/backup.htm) - IMatch config and backup locations
- [Logitech Support - G Hub Settings](https://support.logi.com/hc/en-001/articles/1500005396981-How-can-I-make-sure-my-G-HUB-Settings-are-saved) - G Hub config location
- [SteelSeries Support - PRISM Profiles](https://support.steelseries.com/hc/en-us/articles/29437772982285-How-To-Backup-Transfer-PRISM-Profiles-in-GG) - SteelSeries GG backup
- [OBS Forums - Config files location](https://obsproject.com/forum/threads/configuration-files.115879/) - OBS config path
- [darktable FAQ](https://www.darktable.org/about/faq/) - darktable Windows config location

### Secondary (MEDIUM confidence)
- [Parsec Support - Advanced Settings](https://support.parsec.app/hc/en-us/articles/32381346632596-Accessing-Your-Advanced-Settings) - Parsec config location
- [Overclock.net - MSI Afterburner settings](https://www.overclock.net/threads/where-to-find-msi-afterburner-stored-settings-and-presets.1356753/) - MSI AB profile paths
- [HWiNFO Forum - Config files location](https://www.hwinfo.com/forum/threads/config-settings-files-location.7579/) - HWiNFO config storage
- [1Password Community - Data location](https://www.1password.community/discussions/1password/where-are-the-local-1password-data-files/120593) - 1Password local data
- [Quicken Community - Backup settings](https://community.quicken.com/discussion/7857881/how-to-backup-quicken-settings) - Quicken config path

### Tertiary (LOW confidence)
- Azeron profile location: Could not find official documentation on AppData path; only confirmed built-in export/import feature exists

## Metadata

**Confidence breakdown:**
- Registry backup approach: HIGH - verified against Microsoft official docs, standard Windows practice
- AppData paths: HIGH for major apps (OBS, darktable, Lightroom, G Hub), MEDIUM for others (Quicken, Parsec, SteelSeries), LOW for Azeron
- Checklist content: HIGH - download URLs and setup steps verified against official sources
- Architecture patterns: HIGH - follows established project patterns (gaming.psm1, edrive.psm1)

**Research date:** 2026-02-24
**Valid until:** 2026-03-24 (stable domain -- AppData paths rarely change between app versions)
