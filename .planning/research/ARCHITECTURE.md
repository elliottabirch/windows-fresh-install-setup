# Architecture Research

**Domain:** Windows fresh install setup automation
**Researched:** 2026-02-22
**Confidence:** HIGH

## Standard Architecture

### System Overview

```
+------------------------------------------------------------------+
|                     ENTRY POINT LAYER                            |
|  +-----------+  +-------------+  +-----------+  +-------------+ |
|  | setup.ps1 |  | Machine     |  | Config    |  | .winget     | |
|  | (runner)  |  | Detection   |  | Loader    |  | DSC file    | |
|  +-----+-----+  +------+------+  +-----+-----+  +------+------+ |
|        |               |               |                |        |
+--------+---------------+---------------+----------------+--------+
|                     SCRIPT MODULE LAYER                          |
|  +----------+ +----------+ +-----------+ +-----------+           |
|  | 01-Debloat| | 02-System| | 03-Install| | 04-E-Drive|          |
|  | Module   | | Tweaks   | | Programs  | | Re-reg   |           |
|  +----------+ +----------+ +-----------+ +-----------+           |
|  +-----------+ +-----------+ +-----------+                       |
|  | 05-Drivers| | 06-Gaming | | 07-Dev    |                       |
|  | & Periph  | | Optimize  | | Prereqs   |                       |
|  +-----------+ +-----------+ +-----------+                       |
+------------------------------------------------------------------+
|                     SHARED UTILITIES LAYER                       |
|  +-------------+ +-------------+ +-----------+ +--------------+ |
|  | Registry    | | Idempotency | | Logging   | | Machine      | |
|  | Helpers     | | Guards      | | & Output  | | Profile      | |
|  +-------------+ +-------------+ +-----------+ +--------------+ |
+------------------------------------------------------------------+
|                     CONFIGURATION LAYER                          |
|  +-------------+ +---------------+ +---------------------------+ |
|  | config/     | | config/       | | config/                   | |
|  | shared.json | | machines/     | | packages.json             | |
|  |             | | main-rig.json | | (winget IDs + categories) | |
|  |             | | portable.json | |                           | |
|  +-------------+ +---------------+ +---------------------------+ |
+------------------------------------------------------------------+
|                     DATA / REFERENCE LAYER                       |
|  +------------------+ +------------------+ +-------------------+ |
|  | checklists/      | | registry-backups/| | e-drive-manifest/ | |
|  | manual-steps.md  | | *.reg exports    | | app-registry.json | |
|  +------------------+ +------------------+ +-------------------+ |
+------------------------------------------------------------------+
```

### Component Responsibilities

| Component | Responsibility | Typical Implementation |
|-----------|----------------|------------------------|
| **Entry Point (setup.ps1)** | Orchestrates execution order, loads machine profile, runs modules in sequence | Single PowerShell script with `-Phase` parameter for selective execution |
| **Machine Detection** | Identifies which PC is running (main rig vs portable) and loads appropriate config | Hostname check via `[Environment]::MachineName` against known names |
| **Config Loader** | Merges shared config with machine-specific overrides | JSON files loaded with `ConvertFrom-Json`, deep-merge function |
| **Debloat Module** | Removes UWP bloatware, disables telemetry, strips Cortana/Copilot/Widgets | PowerShell `Get-AppxPackage` + registry tweaks + scheduled task removal |
| **System Tweaks Module** | Applies registry tweaks for power user UX (context menus, Explorer, taskbar) | Registry `Set-ItemProperty` calls with idempotency guards |
| **Install Programs Module** | Installs C:-based programs via winget | `winget install --id` with pre-check via `winget list` |
| **E: Drive Re-registration Module** | Re-registers portable apps from E:\Utilities into Windows | PATH entries, App Paths registry, file associations, Start Menu shortcuts |
| **Drivers & Peripherals Module** | Installs or guides driver installation | Mix of winget installs and checklist generation for manual steps |
| **Gaming Optimization Module** | Power plan, GPU settings, Game Mode configuration | Registry tweaks + `powercfg` commands |
| **Dev Prerequisites Module** | Installs WoW dev toolchain prerequisites | winget installs for Node.js, Python, Lua, AHK v2, C++ build tools |
| **Registry Helpers** | Wraps common registry operations with safety checks | `Set-RegistryValue` function with Test-Path guard |
| **Idempotency Guards** | Ensures every operation checks current state before modifying | Test-then-set pattern in every helper function |
| **Logging & Output** | Consistent progress reporting and error tracking | Write-Host with color coding, optional transcript logging |
| **Machine Profile** | Stores hardware-specific config (hostname, peripherals, GPU model) | JSON files in `config/machines/` directory |

## Recommended Project Structure

```
windows-fresh-install-setup/
+-- setup.ps1                    # Main entry point / orchestrator
+-- README.md                    # Usage instructions
+-- config/
|   +-- shared.json              # Settings common to both machines
|   +-- packages.json            # All winget package IDs by category
|   +-- e-drive-apps.json        # E:\Utilities apps + their registration needs
|   +-- machines/
|   |   +-- main-rig.json        # DESKTOP-MAIN hostname, specific peripherals
|   |   +-- portable-rig.json    # DESKTOP-PORT hostname, specific peripherals
+-- modules/
|   +-- 01-Debloat.ps1           # UWP removal, telemetry, bloatware
|   +-- 02-SystemTweaks.ps1      # Registry tweaks, Explorer, taskbar, context menu
|   +-- 03-InstallPrograms.ps1   # Winget-based package installation
|   +-- 04-EDriveReregister.ps1  # Re-register E:\Utilities into Windows
|   +-- 05-DriversPeripherals.ps1 # Driver installs and peripheral setup
|   +-- 06-GamingOptimize.ps1    # Power plan, GPU, Game Mode
|   +-- 07-DevPrerequisites.ps1  # Dev toolchain: Node, Python, Lua, AHK, C++
|   +-- 08-AppConfig.ps1         # Restore app configs (VS Code settings, etc.)
+-- lib/
|   +-- Common.ps1               # Shared utility functions
|   +-- Registry.ps1             # Registry helper functions
|   +-- FileAssociation.ps1      # File association management
|   +-- PathManager.ps1          # PATH and App Paths management
|   +-- MachineProfile.ps1       # Machine detection and config loading
+-- checklists/
|   +-- manual-steps.md          # Things that cannot be automated
|   +-- post-setup-verify.md     # Verification checklist after scripts run
|   +-- driver-install.md        # Driver-specific manual steps
+-- registry-backups/
|   +-- README.md                # How to export/import registry snapshots
|   +-- context-menu-tweaks.reg  # Exportable registry tweaks
+-- .planning/                   # Project planning (not part of setup)
```

### Structure Rationale

- **`modules/` with numeric prefixes:** Enforces execution order visually. Each module is self-contained and can run independently. Numbering reflects dependency order (debloat before installs, installs before config).
- **`lib/` for shared code:** Avoids duplication across modules. Every module dot-sources `lib/Common.ps1` to get registry helpers, logging, and idempotency patterns.
- **`config/` with machine overrides:** Shared config handles 95% of settings. Machine-specific JSON files override only what differs (hostname, specific peripherals, GPU model). No hardcoded machine names in scripts.
- **`checklists/` for manual steps:** Honest separation between automatable and manual. Generated or static markdown files that serve as the "last 10%" checklist.
- **`registry-backups/` for `.reg` exports:** Some registry state is easier to capture as exports than to script from scratch. These serve as reference and backup.

## Architectural Patterns

### Pattern 1: Numbered Module Pipeline

**What:** Scripts in `modules/` are numbered `01-` through `08-` and executed in sequence by the orchestrator. Each module is independently runnable.
**When to use:** Always -- this is the core execution model.
**Trade-offs:** Simple to understand and debug. Slight overhead from dot-sourcing shared libs in each module. Worth it for clarity.

**Example:**
```powershell
# setup.ps1 - The orchestrator
param(
    [string[]]$Phase = @("all"),  # Run specific phases: "debloat", "install", etc.
    [switch]$DryRun               # Show what would happen without doing it
)

# Load shared libraries
. "$PSScriptRoot\lib\Common.ps1"
. "$PSScriptRoot\lib\MachineProfile.ps1"

# Detect machine and load config
$MachineConfig = Get-MachineProfile -ConfigPath "$PSScriptRoot\config"

# Define module pipeline
$modules = @(
    @{ Name = "debloat";     Script = "01-Debloat.ps1" }
    @{ Name = "tweaks";      Script = "02-SystemTweaks.ps1" }
    @{ Name = "install";     Script = "03-InstallPrograms.ps1" }
    @{ Name = "edrive";      Script = "04-EDriveReregister.ps1" }
    @{ Name = "drivers";     Script = "05-DriversPeripherals.ps1" }
    @{ Name = "gaming";      Script = "06-GamingOptimize.ps1" }
    @{ Name = "dev";         Script = "07-DevPrerequisites.ps1" }
    @{ Name = "appconfig";   Script = "08-AppConfig.ps1" }
)

foreach ($mod in $modules) {
    if ($Phase -contains "all" -or $Phase -contains $mod.Name) {
        Write-StepHeader "Running: $($mod.Name)"
        & "$PSScriptRoot\modules\$($mod.Script)" -Config $MachineConfig -DryRun:$DryRun
    }
}
```

### Pattern 2: Idempotent Test-Then-Set

**What:** Every state-changing operation first checks current state. Only modifies if current state differs from desired state. Logs whether it changed or skipped.
**When to use:** Every registry write, every PATH addition, every package install, every app removal.
**Trade-offs:** More verbose code per operation. Absolutely necessary -- scripts MUST be safe to re-run.

**Example:**
```powershell
# lib/Registry.ps1
function Set-RegistryValue {
    param(
        [string]$Path,
        [string]$Name,
        [object]$Value,
        [string]$Type = "DWord",
        [switch]$DryRun
    )

    # Ensure key exists
    if (-not (Test-Path $Path)) {
        if ($DryRun) {
            Write-DryRun "Would create registry key: $Path"
        } else {
            New-Item -Path $Path -Force | Out-Null
            Write-Changed "Created registry key: $Path"
        }
    }

    # Check current value
    $current = Get-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue
    if ($null -ne $current -and $current.$Name -eq $Value) {
        Write-Skipped "$Path\$Name already set to $Value"
        return
    }

    if ($DryRun) {
        Write-DryRun "Would set $Path\$Name = $Value ($Type)"
    } else {
        Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type $Type -Force
        Write-Changed "Set $Path\$Name = $Value"
    }
}
```

### Pattern 3: Machine Profile Config Merging

**What:** A shared JSON config contains defaults. Per-machine JSON files override specific keys. Scripts receive the merged config object.
**When to use:** Whenever behavior differs between the two desktops (peripherals, GPU, hostname-specific settings).
**Trade-offs:** Adds a config-loading layer. Prevents hardcoded machine names in scripts, which is critical for the two-machine requirement.

**Example:**
```powershell
# lib/MachineProfile.ps1
function Get-MachineProfile {
    param([string]$ConfigPath)

    $shared = Get-Content "$ConfigPath\shared.json" | ConvertFrom-Json
    $hostname = [Environment]::MachineName

    # Find machine-specific config
    $machineFiles = Get-ChildItem "$ConfigPath\machines\*.json"
    $machineConfig = $null
    foreach ($file in $machineFiles) {
        $cfg = Get-Content $file.FullName | ConvertFrom-Json
        if ($cfg.hostname -eq $hostname) {
            $machineConfig = $cfg
            break
        }
    }

    if (-not $machineConfig) {
        Write-Warning "No machine profile found for '$hostname'. Using shared config only."
        return $shared
    }

    # Merge: machine-specific overrides shared
    return Merge-Config -Base $shared -Override $machineConfig
}
```

**Config file example (config/machines/main-rig.json):**
```json
{
    "hostname": "DESKTOP-MAIN",
    "gpu": "nvidia",
    "gpu_model": "RTX 4090",
    "audio_interface": "focusrite",
    "peripherals": {
        "logitech_ghub": true,
        "razer_synapse": true,
        "steelseries_gg": true,
        "azeron": true
    },
    "monitors": 3
}
```

### Pattern 4: E: Drive App Manifest

**What:** A JSON manifest describes each E:\Utilities app and what registration it needs (PATH, App Paths, file associations, Start Menu shortcut). The re-registration module reads this manifest and applies each entry idempotently.
**When to use:** For every program on E:\Utilities that needs to be "visible" to Windows after a C: reinstall.
**Trade-offs:** Requires upfront effort to document each app's needs. Pays off massively on every reinstall -- the core value proposition of this project.

**Example:**
```json
// config/e-drive-apps.json
{
    "apps": [
        {
            "name": "VS Code",
            "exe_path": "E:\\Utilities\\Microsoft VS Code\\Code.exe",
            "registration": {
                "path_entries": ["E:\\Utilities\\Microsoft VS Code\\bin"],
                "app_paths": { "Code.exe": "E:\\Utilities\\Microsoft VS Code\\Code.exe" },
                "file_associations": [],
                "start_menu_shortcut": true,
                "context_menu": "open_with_code"
            }
        },
        {
            "name": "VLC",
            "exe_path": "E:\\Utilities\\VLC\\vlc.exe",
            "registration": {
                "path_entries": ["E:\\Utilities\\VLC"],
                "app_paths": { "vlc.exe": "E:\\Utilities\\VLC\\vlc.exe" },
                "file_associations": [".mp4", ".mkv", ".avi", ".mp3", ".flac"],
                "start_menu_shortcut": true,
                "context_menu": null
            }
        },
        {
            "name": "OBS Studio",
            "exe_path": "E:\\Utilities\\OBS Studio\\bin\\64bit\\obs64.exe",
            "registration": {
                "path_entries": [],
                "app_paths": { "obs64.exe": "E:\\Utilities\\OBS Studio\\bin\\64bit\\obs64.exe" },
                "file_associations": [],
                "start_menu_shortcut": true,
                "context_menu": null
            }
        }
    ]
}
```

### Pattern 5: DryRun Mode

**What:** Every module accepts a `-DryRun` switch. When set, scripts log what they would do without modifying anything. Uses color-coded output (green = changed, yellow = skipped, cyan = dry-run).
**When to use:** First run on a new machine, or when testing changes to scripts.
**Trade-offs:** Every helper function needs DryRun awareness. Small development overhead, huge safety benefit.

## Data Flow

### Fresh Install Execution Flow

```
[Fresh Windows Install Complete]
    |
    v
[User runs setup.ps1 as Administrator]
    |
    v
[Machine Detection] --> reads [Environment]::MachineName
    |                       |
    v                       v
[Config Loader] <-- config/shared.json + config/machines/{hostname}.json
    |
    v
[Phase 1: Debloat] --> Removes UWP apps (Get-AppxPackage | Remove-AppxPackage)
    |                --> Disables telemetry (registry + scheduled tasks)
    |                --> Removes Copilot, Widgets, Cortana (registry + appx)
    |
    v
[Phase 2: System Tweaks] --> Classic context menu (registry)
    |                     --> Explorer settings (registry)
    |                     --> Taskbar cleanup (registry)
    |                     --> Privacy hardening (registry + group policy)
    |
    v
[Phase 3: Install Programs] --> Reads config/packages.json
    |                        --> winget install --id for each package
    |                        --> Skips already-installed (winget list check)
    |
    v
[Phase 4: E: Drive Re-registration] --> Reads config/e-drive-apps.json
    |   |                            --> For each app:
    |   +--> Add to PATH (System or User level)
    |   +--> Register in App Paths (HKLM registry)
    |   +--> Create Start Menu shortcuts (.lnk files)
    |   +--> Set file associations (where possible)
    |
    v
[Phase 5: Drivers & Peripherals] --> winget for available drivers
    |                             --> Generates manual checklist for others
    |                             --> Machine-specific peripheral software
    |
    v
[Phase 6: Gaming Optimization] --> High Performance power plan
    |                           --> Game Mode registry tweaks
    |                           --> GPU-specific settings
    |
    v
[Phase 7: Dev Prerequisites] --> winget: Node.js, Python, Lua, AHK v2
    |                         --> VS Code extensions list
    |                         --> C++ Build Tools
    |
    v
[Phase 8: App Config Restore] --> Symlink/copy VS Code settings
    |                          --> Browser profile guidance
    |                          --> App-specific config restoration
    |
    v
[Generate Post-Setup Checklist] --> Outputs remaining manual steps
                                --> License activations
                                --> Login steps
                                --> Adobe Creative Cloud install
```

### Configuration Data Flow

```
config/shared.json ----+
                       |--> [Merge-Config] --> $MachineConfig object
config/machines/*.json +        |
                                v
                         [Passed to every module as -Config parameter]
                                |
            +-------------------+-------------------+
            |                   |                   |
            v                   v                   v
    [packages.json]     [e-drive-apps.json]    [Module logic]
    (what to install)   (what to register)     (uses config for
                                                machine-specific
                                                decisions)
```

### Registry Data Flow

```
[Script Module]
    |
    v
[Set-RegistryValue helper]
    |
    +--> Test-Path (does key exist?)
    |       |
    |       +--> NO: New-Item (create key)
    |       +--> YES: continue
    |
    +--> Get-ItemProperty (read current value)
    |       |
    |       +--> Matches desired: Write-Skipped, return
    |       +--> Differs: continue
    |
    +--> Set-ItemProperty (write new value)
    |
    +--> Write-Changed (log the modification)
```

### E: Drive Re-Registration Data Flow

```
[e-drive-apps.json manifest]
    |
    v
[04-EDriveReregister.ps1]
    |
    +--> For each app:
         |
         +--> [Verify exe exists at path] --> SKIP if missing (app uninstalled)
         |
         +--> [PATH Registration]
         |    Uses: [Environment]::SetEnvironmentVariable("PATH", ..., Machine)
         |    Guard: Check if path already in current PATH string
         |
         +--> [App Paths Registration]
         |    Key: HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\{exe}
         |    Sets: (Default) = full exe path, Path = parent directory
         |    Guard: Test-Path + value comparison
         |
         +--> [Start Menu Shortcut]
         |    Location: $env:ProgramData\Microsoft\Windows\Start Menu\Programs\
         |    Creates: .lnk file via WScript.Shell COM object
         |    Guard: Test-Path on .lnk file
         |
         +--> [File Associations] (LIMITED -- see note below)
              For non-protected types: registry-based association
              For protected types (http, https, pdf): skip, add to manual checklist
              Note: Windows UCPD driver blocks programmatic UserChoice changes
                    for protected protocols since Feb 2024
```

## Scaling Considerations

Scaling here means "more machines" or "more apps" rather than user load.

| Scale | Architecture Adjustments |
|-------|--------------------------|
| 2 machines (current) | Machine profile JSON files, hostname detection. Simple and sufficient. |
| 5-10 machines | Same pattern works. Add more JSON files in `config/machines/`. Consider "profile tags" (gaming, workstation, dev) instead of per-hostname files. |
| 20+ machines | Consider WinGet Configuration (.winget DSC YAML) for the package installation portion. Consider PowerShell DSC v3 for registry state. Current architecture becomes maintenance burden at this scale. |

### Scaling Priorities

1. **First bottleneck:** Adding new E:\Utilities apps requires manual JSON editing. Mitigate with a helper script: `Add-EDriveApp.ps1 -Name "AppName" -ExePath "E:\Utilities\App\app.exe"` that scans the exe and generates manifest entries.
2. **Second bottleneck:** Package list drift between machines. Mitigate with `packages.json` categories and machine profile selectors for which categories to install.

## Anti-Patterns

### Anti-Pattern 1: Monolithic God Script

**What people do:** Put everything in a single 2000-line PowerShell script.
**Why it's wrong:** Impossible to re-run individual phases. Hard to debug. Cannot test pieces in isolation. Merge conflicts when editing.
**Do this instead:** Numbered module files in `modules/` directory. Each module is independently runnable. Orchestrator calls them in sequence.

### Anti-Pattern 2: Hardcoded Machine Names in Scripts

**What people do:** `if ($env:COMPUTERNAME -eq "DESKTOP-ABC") { ... }` scattered throughout script logic.
**Why it's wrong:** Every new machine or hostname change requires editing multiple files. Business logic and configuration are tangled.
**Do this instead:** Machine profile JSON files. Scripts receive a merged config object and never reference hostnames directly.

### Anti-Pattern 3: Registry Writes Without Guards

**What people do:** Unconditional `Set-ItemProperty` or `New-ItemProperty` calls.
**Why it's wrong:** `New-ItemProperty` errors if property exists. Unconditional writes make logs useless (cannot tell what actually changed). Re-running scripts produces errors or unnecessary writes.
**Do this instead:** Always test current state before writing. Use the `Set-RegistryValue` helper pattern that checks existence and value before modifying.

### Anti-Pattern 4: Ignoring the File Association Protection

**What people do:** Try to programmatically set default browser, PDF reader, or other protected file associations via registry.
**Why it's wrong:** Since Windows 10 1511, Microsoft requires a UserChoice hash for file associations. Since February 2024, the UCPD driver actively blocks writes to protected protocol associations (http, https, .pdf). Scripts that attempt this will silently fail or be reverted.
**Do this instead:** For protected associations, add them to the manual checklist. For non-protected file types (.lua, .mkv, .mp4, etc.), registry-based association works fine. Use SetUserFTA utility as a possible workaround for some types, but test thoroughly.

### Anti-Pattern 5: Running Debloat After Application Install

**What people do:** Install programs first, then debloat Windows.
**Why it's wrong:** Some debloat operations remove Windows Store components or disable services that installers depend on. Some bloatware removal also strips app tiles and shortcuts that were just created. Order matters.
**Do this instead:** Always debloat first, then install programs. The numbered module ordering (01-Debloat before 03-Install) enforces this.

### Anti-Pattern 6: Modifying D: or E: Drive Contents

**What people do:** Scripts that "clean up" or "reorganize" files on data drives during setup.
**Why it's wrong:** Data drives survive reinstall intentionally. Any modification risks data loss. The constraint is explicit: scripts must never modify D: or E: drive contents.
**Do this instead:** Only READ from E: drive (to verify app existence). Only WRITE to C: drive, registry, and environment variables. Re-registration points to E: paths but never modifies them.

## Integration Points

### External Services / Tools

| Service | Integration Pattern | Notes |
|---------|---------------------|-------|
| **winget** | CLI invocation via `winget install --id` | Built into Windows 11. Check version with `winget --version`. May need bootstrapping on fresh Windows 10. |
| **Windows Registry** | PowerShell `*-ItemProperty` cmdlets | Always use HKLM: / HKCU: PSDrive notation. Requires admin for HKLM writes. |
| **Windows Scheduled Tasks** | `Get-ScheduledTask` / `Disable-ScheduledTask` | Used by debloat module to disable telemetry tasks. |
| **Windows Services** | `Get-Service` / `Set-Service` | Used to disable unnecessary services. Always check current state first. |
| **WScript.Shell COM** | `New-Object -ComObject WScript.Shell` | Used to create .lnk shortcut files for Start Menu. |
| **Chris Titus WinUtil** | Optional: `irm christitus.com/win \| iex` | Can be invoked as a supplementary debloat tool. Consider whether to wrap or replace with own scripts. |

### Internal Boundaries

| Boundary | Communication | Notes |
|----------|---------------|-------|
| setup.ps1 <-> modules/*.ps1 | Parameter passing (-Config, -DryRun) | Orchestrator passes merged config to each module |
| modules/*.ps1 <-> lib/*.ps1 | Dot-sourcing (`. $PSScriptRoot\..\lib\Common.ps1`) | Modules import shared functions at load time |
| lib/*.ps1 <-> config/*.json | `Get-Content \| ConvertFrom-Json` | Config files are read-only data. Scripts never write to config. |
| modules/*.ps1 <-> checklists/*.md | File generation or static reference | Some modules generate dynamic checklists based on what they could not automate |

## Key Design Decisions

### Why Plain PowerShell Scripts Over WinGet DSC Configuration

WinGet Configuration (`.winget` YAML files using DSC) is the "official" Microsoft approach for declarative machine setup. However, for this project, plain PowerShell scripts are the better choice because:

1. **WinGet DSC handles package installation well but cannot do debloating**, registry tweaks, or E: drive re-registration. You would need scripts alongside DSC anyway.
2. **DSC v3 requires PowerShell 7.x** which is not present on a fresh Windows install. You would need a bootstrap step. Plain PowerShell 5.1 (Windows PowerShell) works immediately.
3. **The E: drive re-registration problem is inherently imperative** -- scan manifest, check existence, register. DSC's declarative model is awkward for this.
4. **Two machines is not enough scale to justify DSC complexity.** DSC shines at 20+ machines.

**Recommendation:** Use plain PowerShell scripts as the primary architecture. Consider a supplementary `.winget` configuration file for the package installation phase only, as a future enhancement.

### Why JSON Over YAML for Configuration

1. **PowerShell 5.1 has native JSON support** (`ConvertFrom-Json`). YAML requires the `powershell-yaml` module, which is an external dependency.
2. **Fresh Windows install has zero external modules.** JSON works out of the box.
3. **Config files are edited by the repo owner, not end users.** JSON's verbosity vs YAML's readability is a non-issue.

### Why Not PowerShell Modules (.psm1)

Formal PowerShell modules (with manifests, exported functions, etc.) add unnecessary ceremony for a personal setup repo. Dot-sourced `.ps1` files in `lib/` provide code reuse without module registration, versioning, or gallery publishing overhead. If the project grows beyond personal use, converting to proper modules is straightforward.

## Sources

- [Chris Titus WinUtil](https://github.com/ChrisTitusTech/winutil) - Architecture reference for modular PowerShell + JSON config approach (HIGH confidence)
- [Win10-Initial-Setup-Script](https://github.com/Disassembler0/Win10-Initial-Setup-Script) - Idempotent function-per-tweak pattern, preset files (HIGH confidence)
- [windows-debloat-automated](https://github.com/lotusflowr/windows-debloat-automated) - Numbered script pipeline pattern (MEDIUM confidence)
- [Microsoft WinGet Configuration docs](https://learn.microsoft.com/en-us/windows/package-manager/configuration/create) - Official DSC YAML format (HIGH confidence)
- [Microsoft Requirements framework](https://github.com/microsoft/Requirements) - Declarative idempotent pattern for PowerShell (MEDIUM confidence)
- [Microsoft App Paths documentation](https://learn.microsoft.com/en-us/windows/win32/shell/app-registration) - App Paths registry for program registration (HIGH confidence)
- [SetUserFTA - UserChoice hash](https://kolbi.cz/blog/2017/10/25/setuserfta-userchoice-hash-defeated-set-file-type-associations-per-user/) - File association limitations and workarounds (MEDIUM confidence)
- [UCPD driver protection (Binary Ninja)](https://binary.ninja/2025/03/25/default-browser-upcd.html) - Protected file associations since Feb 2024 (MEDIUM confidence)
- [Writing Idempotent PowerShell Scripts](https://robindadswell.github.io/blog/2019/10/14/writing-idempotent-powershell-scripts) - Idempotency patterns (MEDIUM confidence)
- [PowerShell and JSON Config Files](https://codeandkeep.com/PowerShell-And-JSON-Config-Files/) - JSON config pattern for PowerShell (MEDIUM confidence)
- [Nick Craver's Windows Customization Gist](https://gist.github.com/NickCraver/7ebf9efbfd0c3eab72e9) - Real-world registry tweak organization pattern (MEDIUM confidence)

---
*Architecture research for: Windows fresh install setup automation*
*Researched: 2026-02-22*
