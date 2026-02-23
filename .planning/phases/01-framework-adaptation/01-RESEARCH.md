# Phase 1: Framework Adaptation - Research

**Researched:** 2026-02-22
**Domain:** PowerShell orchestrator framework, module system, idempotency patterns, system restore points
**Confidence:** HIGH

## Summary

Phase 1 transforms the pulled `windows-dev-setup` codebase into a standalone orchestrator for this repo. The existing code is well-structured and provides about 80% of the framework needed. The main work is: (1) flatten the repo directory structure from `windows/` to root, (2) split the monolithic `hardening.psm1` into three phase-aligned modules plus stubs for future modules, (3) extract `Set-RegistryTweak` and `Test-RegistryValue` into a shared `lib/registry.psm1`, (4) redesign `modules.json` with dependency ordering and all modules registered, (5) add "Run All" as the primary flow with phase banners and dependency enforcement, (6) move the restore point from inside the hardening module to the orchestrator level (before any module runs), and (7) strip all `windows-dev-setup` references.

The existing code uses Windows PowerShell 5.1 exclusively, which is correct for a fresh Windows 11 install (no PS7 available). The `Checkpoint-Computer` cmdlet is only available in PS 5.1 and works on Windows 11 24H2. The existing idempotency pattern (check-act-report via `Write-Status`) is sound and should be preserved as-is. The `Set-RegistryTweak` function wrapping `Test-RegistryValue` is the workhorse pattern -- every module uses it, so extracting it to shared lib is the highest-priority structural change.

**Primary recommendation:** Restructure the repo layout and module registry first (directory flatten + modules.json redesign), then split hardening.psm1, then extract shared helpers, then update the orchestrator. This ordering prevents broken imports during intermediate steps.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- Split `hardening.psm1` into 3 modules aligned with roadmap phases:
  - `debloat.psm1` -- bloatware removal, OneDrive removal, Copilot, Widgets, Cortana, Bing, silent app installs, notification suppression (Phase 2 + NOTF requirements)
  - `privacy.psm1` -- telemetry, DiagTrack, advertising ID, activity history, location tracking, speech/inking, Spotlight, Delivery Optimization, telemetry scheduled tasks (Phase 3)
  - `ui-tweaks.psm1` -- context menu, Explorer defaults, Start menu, taskbar, Edge suppression, dark mode (Phase 4)
- Split happens during Phase 1 -- code is reorganized but NOT extended yet (extensions happen in their respective phases)
- Create stub modules for ALL new modules that will be built in later phases (install.psm1, edrive.psm1, gaming.psm1, config-backup.psm1, remediation.psm1)
- Each stub exports its `Invoke-<Name>` function with a placeholder body that outputs `[INFO] Not yet implemented`
- All stubs registered in `modules.json` from day one so the menu shows the full module list
- Extract `Set-RegistryTweak` and `Test-RegistryValue` from hardening.psm1 into a new `lib/registry.psm1` shared helper module
- Keep interactive menu as secondary path for running individual modules
- Add "Run All" option as the primary path -- executes all modules in prescribed order
- Enforce execution order: modules declare dependencies, orchestrator blocks a module from running if its prerequisites haven't completed in the current session
- Add phase banners between module groups during run-all (e.g., `=== Phase 2: Debloating ===`) for visual grouping
- Keep existing `[DONE]`/`[SKIP]`/`[FAIL]`/`[INFO]` per-action output format from `Write-Status`
- Keep `Write-ModuleSummary` post-module summary
- Flatten directory structure: move from `windows/` prefix to repo root (`windows/setup.ps1` -> `setup.ps1`, `windows/lib/` -> `lib/`, `windows/modules/` -> `modules/`)
- Config lives per-module: each module's data lives next to the module or in a `config/` directory with clear naming
- Checklists are markdown files at repo root (e.g., `CHECKLIST-DRIVERS.md`, `CHECKLIST-PERIPHERALS.md`)
- Keep `setup.cmd` as the user-facing entry point (double-click to run)
- Remove `windows/` directory entirely after flattening
- Full cleanup of all pulled code: rename title strings, remove "dev setup" references, update to "Windows Fresh Install Setup"
- Remove all macOS references and cross-platform conditionals
- Remove `setup.sh` entirely (bash setup script for macOS)
- Remove `stub.psm1` once real stubs exist for all modules
- Remove `stub-macos` and `stub-windows` entries from modules.json
- Xbox Game Bar: KEEP in the bloatware removal list
- Existing bloatware app list in hardening.psm1 is kept as-is during the split (completeness review happens in Phase 2)

### Claude's Discretion
- Exact reboot checkpoint placement (which modules need reboots between them)
- Internal code organization within each split module (helper function naming, ordering)
- Exact dependency declaration format in modules.json (could be a `depends` array or `order` integer)
- Whether to keep checkpoint.psm1 as-is or simplify it for this repo's needs

### Deferred Ideas (OUT OF SCOPE)
- None -- discussion stayed within phase scope
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| FRMW-01 | Pull orchestrator framework from windows-dev-setup (setup.ps1, lib/common.psm1, lib/menu.psm1, lib/checkpoint.psm1, config/modules.json) and adapt for this repo | Already pulled. Research covers: directory flattening, path reference updates in setup.ps1/setup.cmd/checkpoint.psm1, title/branding changes, platform filter removal from menu.psm1 |
| FRMW-02 | Module registry (modules.json) updated with all new modules for this repo | Research covers: new modules.json schema with `depends` array, `phase` field, and `order` field; full module list with 8 modules (3 split + 5 stubs) |
| FRMW-03 | All modules follow existing patterns: self-elevating, idempotent, status output via Write-Status, Set-RegistryTweak for registry changes | Research covers: extraction of Set-RegistryTweak to lib/registry.psm1, Import-Module dependency chain, stub module pattern, check-act-report contract preserved |
| CONF-01 | Script creates automatic system restore point before any modifications begin | Research covers: moving restore point from inside hardening module to orchestrator (setup.ps1), Checkpoint-Computer usage on PS 5.1, SystemRestorePointCreationFrequency bypass, Enable-ComputerRestore prerequisite |
| UPDT-03 | All scripts are designed to be idempotent (check current state before applying, safe to re-run) | Research covers: existing idempotency via Test-RegistryValue/Set-RegistryTweak pattern, Test-CommandExists, Test-AppInstalled; stub modules are inherently idempotent; split modules preserve existing idempotent code |
</phase_requirements>

## Standard Stack

### Core

| Library/Tool | Version | Purpose | Why Standard |
|-------------|---------|---------|--------------|
| Windows PowerShell 5.1 | 5.1.x (ships with Windows 11) | Scripting language for all modules | Zero dependencies on fresh install. `Checkpoint-Computer` only works in PS 5.1, not PS 7. All existing code targets 5.1. |
| `Checkpoint-Computer` cmdlet | PS 5.1 built-in | System restore point creation | Native cmdlet, works on Windows 11 including 24H2. Existing code already uses it. |
| `ConvertFrom-Json` / `ConvertTo-Json` | PS 5.1 built-in | modules.json parsing | Native JSON support, no external dependencies. |
| `setup.cmd` batch wrapper | N/A | User-facing entry point | Double-click to run, passes through to `powershell.exe -ExecutionPolicy Bypass`. |

### Supporting

| Library/Tool | Version | Purpose | When to Use |
|-------------|---------|---------|-------------|
| `Enable-ComputerRestore` | PS 5.1 built-in | Enables System Restore on C: drive | Must call before `Checkpoint-Computer` if System Restore is not already enabled. |
| `Start-Transcript` | PS 5.1 built-in | Session logging | Already used in setup.ps1 for full session transcript. |
| `Import-Module -Force` | PS 5.1 built-in | Load .psm1 module files | Used by orchestrator to load lib/ helpers and module scripts. The `-Force` flag ensures re-import on subsequent runs. |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| `depends` array in modules.json | Numeric `order` integer | `order` integer is simpler to implement (just sort by number) but cannot express complex dependency graphs. A `depends` array is more expressive but requires topological sort. For 8 modules with mostly linear dependencies, `order` integer is sufficient and simpler. **Recommendation: Use `order` integer as primary sort key with optional `depends` array for validation.** |
| Module manifests (.psd1) for nested modules | Direct `Import-Module` calls | .psd1 manifests are the "proper" PowerShell way but add complexity. Direct `Import-Module` calls in setup.ps1 are simpler and match the existing pattern. The orchestrator already handles module loading -- no need to change this. |
| PowerShell 7 | Windows PowerShell 5.1 | PS 7 lacks `Checkpoint-Computer`. Fresh Windows 11 only has PS 5.1 installed. No benefit for this use case. |

## Architecture Patterns

### Recommended Project Structure (Post-Flatten)

```
windows-fresh-install-setup/
+-- setup.cmd              # Double-click entry point (batch wrapper)
+-- setup.ps1              # Main orchestrator (self-elevation, module menu, dispatch)
+-- lib/
|   +-- common.psm1       # Write-Status, Write-ModuleSummary, Test-CommandExists, etc.
|   +-- registry.psm1     # Set-RegistryTweak, Test-RegistryValue (extracted from hardening)
|   +-- menu.psm1         # Show-Menu, Get-ModuleSelection
|   +-- checkpoint.psm1   # Reboot checkpoint/resume logic
+-- modules/
|   +-- debloat.psm1      # Split from hardening: bloatware, OneDrive, Copilot, etc.
|   +-- privacy.psm1      # Split from hardening: telemetry, DiagTrack, ads
|   +-- ui-tweaks.psm1    # Split from hardening: Explorer, taskbar, Edge, dark mode
|   +-- install.psm1      # STUB: winget program installation (Phase 5)
|   +-- edrive.psm1       # STUB: E: drive re-registration (Phase 6)
|   +-- gaming.psm1       # STUB: gaming optimization (Phase 7)
|   +-- config-backup.psm1 # STUB: config backup/restore (Phase 8)
|   +-- remediation.psm1  # STUB: post-update remediation (Phase 9)
+-- config/
|   +-- modules.json       # Module registry with all 8 modules
+-- logs/                  # Created at runtime for transcripts
+-- .planning/             # Project planning docs (not shipped)
```

### Pattern 1: Module Dependency via `order` + `depends` in modules.json

**What:** Each module entry in modules.json gets an `order` integer (primary execution sort key) and an optional `depends` array (module IDs that must complete first in the current session).

**When to use:** During "Run All" and when validating individual module selection.

**Example:**
```json
{
    "version": 2,
    "modules": [
        {
            "id": "debloat",
            "name": "Debloating",
            "group": "System",
            "phase": 2,
            "order": 10,
            "depends": [],
            "script": "modules/debloat.psm1",
            "function": "Invoke-Debloat",
            "requiresAdmin": true
        },
        {
            "id": "privacy",
            "name": "Privacy & Telemetry",
            "group": "System",
            "phase": 3,
            "order": 20,
            "depends": [],
            "script": "modules/privacy.psm1",
            "function": "Invoke-Privacy",
            "requiresAdmin": true
        },
        {
            "id": "ui-tweaks",
            "name": "UI & Quality of Life",
            "group": "System",
            "phase": 4,
            "order": 30,
            "depends": ["debloat"],
            "script": "modules/ui-tweaks.psm1",
            "function": "Invoke-UITweaks",
            "requiresAdmin": true
        },
        {
            "id": "install",
            "name": "Program Installation",
            "group": "Setup",
            "phase": 5,
            "order": 40,
            "depends": ["debloat"],
            "script": "modules/install.psm1",
            "function": "Invoke-Install",
            "requiresAdmin": true
        },
        {
            "id": "edrive",
            "name": "E: Drive Re-Registration",
            "group": "Setup",
            "phase": 6,
            "order": 50,
            "depends": ["install"],
            "script": "modules/edrive.psm1",
            "function": "Invoke-EDrive",
            "requiresAdmin": true
        },
        {
            "id": "gaming",
            "name": "Gaming Optimization",
            "group": "Performance",
            "phase": 7,
            "order": 60,
            "depends": ["install"],
            "script": "modules/gaming.psm1",
            "function": "Invoke-Gaming",
            "requiresAdmin": true
        },
        {
            "id": "config-backup",
            "name": "Configuration Backup & Restore",
            "group": "Configuration",
            "phase": 8,
            "order": 70,
            "depends": ["install"],
            "script": "modules/config-backup.psm1",
            "function": "Invoke-ConfigBackup",
            "requiresAdmin": false
        },
        {
            "id": "remediation",
            "name": "Post-Update Remediation",
            "group": "Maintenance",
            "phase": 9,
            "order": 80,
            "depends": ["debloat", "privacy", "ui-tweaks"],
            "script": "modules/remediation.psm1",
            "function": "Invoke-Remediation",
            "requiresAdmin": true
        }
    ]
}
```

Source: Custom design based on the roadmap dependency graph in ROADMAP.md. The `order` field provides a simple numeric sort. The `depends` array mirrors the phase dependency relationships. `phase` is metadata for banner grouping.

### Pattern 2: Restore Point at Orchestrator Level

**What:** Move restore point creation from inside `hardening.psm1` (which currently calls `New-HardeningRestorePoint` at the start of `Invoke-Hardening`) to `setup.ps1` before any module is dispatched. This satisfies CONF-01 ("before any modifications begin").

**When to use:** Always -- runs once when the orchestrator starts, before any module execution.

**Example:**
```powershell
# In setup.ps1, after system check and before module dispatch:
function New-SetupRestorePoint {
    try {
        Enable-ComputerRestore -Drive "C:\" -ErrorAction SilentlyContinue

        # Bypass 24-hour creation frequency limit
        $regPath = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore"
        Set-ItemProperty -Path $regPath -Name "SystemRestorePointCreationFrequency" -Value 0 -Type DWord -Force

        Checkpoint-Computer -Description "Pre-WindowsFreshInstallSetup" -RestorePointType MODIFY_SETTINGS
        Write-Status -Status "DONE" -Message "System restore point created" -Detail "Pre-WindowsFreshInstallSetup"
    }
    catch {
        Write-Status -Status "FAIL" -Message "System restore point" -Detail $_.Exception.Message
    }
}

# Call before module dispatch loop
New-SetupRestorePoint
```

Source: Existing `New-HardeningRestorePoint` in `hardening.psm1` lines 38-52, adapted. Registry bypass technique confirmed via [Microsoft Learn Checkpoint-Computer docs](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/checkpoint-computer?view=powershell-5.1) and [ElevenForum restore point guide](https://www.elevenforum.com/t/create-system-restore-point-in-windows-11.3602/).

### Pattern 3: Shared Library Import Chain

**What:** The orchestrator (`setup.ps1`) loads all shared libraries at startup. Modules do NOT import libraries themselves -- they rely on the orchestrator having already loaded them into the session.

**When to use:** Always. This is the existing pattern and should be preserved.

**Example:**
```powershell
# In setup.ps1 (after self-elevation and Set-Location):
Import-Module "$PSScriptRoot\lib\common.psm1" -Force
Import-Module "$PSScriptRoot\lib\registry.psm1" -Force    # NEW: extracted from hardening
Import-Module "$PSScriptRoot\lib\menu.psm1" -Force
Import-Module "$PSScriptRoot\lib\checkpoint.psm1" -Force
```

The key insight: `Set-RegistryTweak` calls `Test-RegistryValue` (from `common.psm1`). Since both are loaded by the orchestrator into the same session, `registry.psm1` can call `Test-RegistryValue` without importing `common.psm1` itself. However, to be safe against standalone module testing, `registry.psm1` should document this dependency in a comment header.

Source: Existing pattern in `setup.ps1` lines 20-22. Verified that PowerShell module functions loaded via `Import-Module` are available session-wide.

### Pattern 4: Phase Banners During Run-All

**What:** During "Run All" execution, insert phase banners between module groups using the `phase` field from modules.json.

**When to use:** Only during run-all flow (option 0).

**Example:**
```powershell
$currentPhase = 0
foreach ($mod in ($allModules | Sort-Object { $_.order })) {
    if ($mod.phase -ne $currentPhase) {
        $currentPhase = $mod.phase
        Write-Host ""
        Write-Host "  ========================================" -ForegroundColor Cyan
        Write-Host "    Phase $currentPhase: $($phaseNames[$currentPhase])" -ForegroundColor Cyan
        Write-Host "  ========================================" -ForegroundColor Cyan
        Write-Host ""
    }
    # ... module execution ...
}
```

### Pattern 5: Stub Module Template

**What:** Each future module gets a stub that exports its `Invoke-<Name>` function with a placeholder body.

**When to use:** For all modules not yet implemented (install, edrive, gaming, config-backup, remediation).

**Example:**
```powershell
# modules/install.psm1
# Program installation module: winget bootstrap, bulk silent install.
# STUB -- implementation in Phase 5.

function Invoke-Install {
    [CmdletBinding()]
    param()

    Write-Status -Status "INFO" -Message "Program Installation" -Detail "Not yet implemented"
}

Export-ModuleMember -Function Invoke-Install
```

Source: Based on user decision in CONTEXT.md. Follows existing `stub.psm1` pattern but with per-module naming.

### Pattern 6: Dependency Enforcement in Orchestrator

**What:** When running a single module from the menu, check if its `depends` prerequisites have completed in the current session. If not, warn the user.

**When to use:** Individual module selection (not Run All, which handles ordering automatically).

**Example:**
```powershell
# Before running selected module:
$unmetDeps = @()
foreach ($depId in $mod.depends) {
    if ($moduleStatus[$depId] -ne "DONE") {
        $unmetDeps += $depId
    }
}
if ($unmetDeps.Count -gt 0) {
    Write-Host "  WARNING: Unmet dependencies: $($unmetDeps -join ', ')" -ForegroundColor Yellow
    $response = Read-Host "  Continue anyway? (y/n)"
    if ($response -ne "y") { continue }
}
```

### Anti-Patterns to Avoid

- **Modules importing shared libraries themselves:** Each module should NOT call `Import-Module lib/common.psm1`. The orchestrator handles all imports. This prevents path resolution issues when the repo moves or when modules are tested individually.
- **Hardcoding repo root paths:** Always use `$PSScriptRoot` relative paths. The existing code correctly uses `Join-Path $PSScriptRoot "..."` patterns.
- **Checking for PS 7 features:** This repo runs on PS 5.1. Do not use PS 7 syntax like `??`, `?.`, ternary operators, or pipeline chain operators (`&&`).
- **Breaking the check-act-report pattern:** Every operation in a module must: (1) check if the desired state already exists, (2) perform the action only if needed, (3) report via `Write-Status`. Never skip the check.
- **Mixing concerns during split:** When splitting hardening.psm1, copy functions exactly -- no refactoring, no new features. Extensions happen in their respective phases.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| System restore points | Custom VSS API calls | `Checkpoint-Computer` + `Enable-ComputerRestore` | Battle-tested PS cmdlets. 24-hour bypass already documented. |
| Registry idempotency | New test-then-set logic | Existing `Test-RegistryValue` + `Set-RegistryTweak` | Already proven in 50+ registry tweaks in hardening.psm1. |
| Module loading | Custom module discovery | `Import-Module -Force` + modules.json registry | PowerShell's native import handles scope, caching, re-import. |
| Colored status output | Custom Write-Host wrappers | Existing `Write-Status` function | Already handles color coding, counter incrementing, detail lines. |
| Topological sort for dependencies | Full graph sort algorithm | `order` integer field + simple validation | Only 8 modules with near-linear dependencies. Full topo sort is overkill. |

**Key insight:** The existing codebase already solves most framework problems. This phase is about reorganization and restructuring, not building new systems. Resist the urge to over-engineer.

## Common Pitfalls

### Pitfall 1: Checkpoint-Computer Only Works in PowerShell 5.1
**What goes wrong:** If someone installs PS 7 and tries to run setup.ps1 with `pwsh`, `Checkpoint-Computer` throws "command not found."
**Why it happens:** `Checkpoint-Computer` was removed from PowerShell Core/7. It only exists in Windows PowerShell 5.1.
**How to avoid:** The `setup.cmd` entry point already uses `powershell.exe` (5.1), not `pwsh`. Keep it this way. Add a guard in `setup.ps1` that checks `$PSVersionTable.PSVersion.Major -eq 5` and warns if running under PS 7.
**Warning signs:** Module import errors, missing cmdlets at runtime.

Source: [PowerShell GitHub Issue #14487](https://github.com/PowerShell/PowerShell/issues/14487), [Microsoft Learn Checkpoint-Computer docs](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/checkpoint-computer?view=powershell-5.1)

### Pitfall 2: 24-Hour Restore Point Frequency Limit
**What goes wrong:** Running setup a second time within 24 hours silently fails to create a restore point (no error, but no restore point either).
**Why it happens:** Windows blocks more than one restore point per 24 hours by default.
**How to avoid:** Set `SystemRestorePointCreationFrequency` to `0` in registry before calling `Checkpoint-Computer`. The existing code in `hardening.psm1` already does this.
**Warning signs:** `Checkpoint-Computer` succeeds without error but `Get-ComputerRestorePoint` shows no new entry.

Source: [NinjaOne - Change System Restore Point Creation Frequency](https://www.ninjaone.com/blog/change-system-restore-point-creation-frequency-in-windows/), [ElevenForum restore point guide](https://www.elevenforum.com/t/create-system-restore-point-in-windows-11.3602/)

### Pitfall 3: System Restore Not Enabled on Fresh Install
**What goes wrong:** `Checkpoint-Computer` fails because System Restore is not enabled on C: drive.
**Why it happens:** System Restore is sometimes disabled by default on Windows 11, especially on NVMe drives where the OS tries to save space.
**How to avoid:** Always call `Enable-ComputerRestore -Drive "C:\"` before `Checkpoint-Computer`. The existing code already does this.
**Warning signs:** Error message mentioning "System Restore is turned off."

### Pitfall 4: Path References After Repo Restructure
**What goes wrong:** After flattening `windows/` to root, scripts reference old paths like `$PSScriptRoot\..\config\modules.json` which now resolve incorrectly.
**Why it happens:** The existing `setup.ps1` calculates `$repoRoot` as the parent of `$PSScriptRoot` (because it lives in `windows/`). After flattening, `$PSScriptRoot` IS the repo root.
**How to avoid:** Audit every `Join-Path`, `Resolve-Path`, and relative path in all files. Key changes:
  - `setup.ps1`: `$repoRoot` becomes `$PSScriptRoot` (no parent traversal)
  - `setup.cmd`: Change `"%~dp0windows\setup.ps1"` to `"%~dp0setup.ps1"`
  - `checkpoint.psm1`: The `$setupRoot` calculation uses double parent traversal -- must update
  - `modules.json`: Script paths change from `windows/modules/X.psm1` to `modules/X.psm1`
  - Log directory: Currently `Join-Path $PSScriptRoot "..\" "logs"` -- simplify to `Join-Path $PSScriptRoot "logs"`
**Warning signs:** FileNotFoundExceptions, "Module not found" errors immediately after restructuring.

### Pitfall 5: Import-Module Scope When Extracting Set-RegistryTweak
**What goes wrong:** After extracting `Set-RegistryTweak` to `lib/registry.psm1`, it can't find `Test-RegistryValue` because that function is in `common.psm1`.
**Why it happens:** Each `.psm1` file creates its own module scope. Functions from other modules aren't automatically visible.
**How to avoid:** The orchestrator loads both `common.psm1` and `registry.psm1` into the same session. Since `Import-Module` in PS 5.1 loads functions into the caller's scope (the session), and `Set-RegistryTweak` calls `Test-RegistryValue` at runtime (not at import time), this works as long as both are imported before any module runs. **Verify by testing: import registry.psm1 first, then common.psm1, and confirm Set-RegistryTweak still works.** Import order matters -- `common.psm1` should be imported BEFORE `registry.psm1`.
**Warning signs:** "The term 'Test-RegistryValue' is not recognized" errors when calling Set-RegistryTweak.

### Pitfall 6: Menu Numbering After Removing Platform Filter
**What goes wrong:** The current menu filters modules by `platform -eq "windows"`. After removing the platform concept, display indexing may break.
**Why it happens:** The menu code uses separate counters for display index vs array index, conditioned on platform matching.
**How to avoid:** Simplify `Show-Menu` and `Get-ModuleSelection` to iterate all modules directly (no platform filter). Verify the "0. Run all" option still works with the new count.
**Warning signs:** Selecting a menu number runs the wrong module.

### Pitfall 7: setup.cmd Loses Working Directory
**What goes wrong:** After double-clicking `setup.cmd`, the script can't find `setup.ps1` because the working directory is wrong.
**Why it happens:** `%~dp0` gives the directory of the batch file, but after flattening the repo, the relative path to `setup.ps1` changes.
**How to avoid:** Update `setup.cmd` to: `powershell.exe -ExecutionPolicy Bypass -NoProfile -File "%~dp0setup.ps1" %*`
**Warning signs:** "File not found" error immediately after double-clicking setup.cmd.

## Code Examples

### Complete Stub Module Template
```powershell
# modules/<name>.psm1
# <Description of what this module will do>.
# STUB -- implementation in Phase <N>.

function Invoke-<Name> {
    [CmdletBinding()]
    param()

    Write-Status -Status "INFO" -Message "<Display Name>" -Detail "Not yet implemented"
}

Export-ModuleMember -Function Invoke-<Name>
```

### Extracted registry.psm1
```powershell
# lib/registry.psm1
# Shared registry helpers used by all modules that apply registry tweaks.
# Depends on: lib/common.psm1 (Test-RegistryValue, Write-Status) -- loaded by orchestrator.

function Set-RegistryTweak {
    <#
    .SYNOPSIS
    Sets a registry value idempotently. Checks current value first, skips if already set.

    .PARAMETER Path
    Registry path (e.g., HKLM:\SOFTWARE\...).

    .PARAMETER Name
    Registry value name.

    .PARAMETER Value
    Desired value.

    .PARAMETER Type
    Registry value type. Default: DWord.

    .PARAMETER Description
    Human-readable description for status output.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path,

        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        $Value,

        [string]$Type = "DWord",

        [Parameter(Mandatory)]
        [string]$Description
    )

    if (Test-RegistryValue -Path $Path -Name $Name -ExpectedValue $Value) {
        Write-Status -Status "SKIP" -Message $Description -Detail "Already set"
        return
    }

    try {
        if (-not (Test-Path $Path)) {
            New-Item -Path $Path -Force | Out-Null
        }
        Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type $Type -Force -ErrorAction Stop
        Write-Status -Status "DONE" -Message $Description
    }
    catch {
        Write-Status -Status "FAIL" -Message $Description -Detail $_.Exception.Message
    }
}

Export-ModuleMember -Function Set-RegistryTweak
```

Source: Extracted from `windows/modules/hardening.psm1` lines 10-34. Added proper doc comments and made `Description` mandatory.

### Updated setup.cmd (Post-Flatten)
```batch
@echo off
powershell.exe -ExecutionPolicy Bypass -NoProfile -File "%~dp0setup.ps1" %*
pause
```

### Phase Banner Helper for Run-All
```powershell
# Phase display names for banners
$phaseNames = @{
    2 = "Debloating"
    3 = "Privacy & Telemetry"
    4 = "UI & Quality of Life"
    5 = "Program Installation"
    6 = "E: Drive Re-Registration"
    7 = "Gaming Optimization"
    8 = "Configuration Backup"
    9 = "Post-Update Remediation"
}

function Write-PhaseBanner {
    param(
        [int]$Phase,
        [string]$Name
    )
    Write-Host ""
    Write-Host "  ========================================" -ForegroundColor Cyan
    Write-Host "    Phase $Phase`: $Name" -ForegroundColor Cyan
    Write-Host "  ========================================" -ForegroundColor Cyan
    Write-Host ""
}
```

### Dependency Check Logic
```powershell
function Test-ModuleDependencies {
    param(
        [PSObject]$Module,
        [hashtable]$Status
    )

    $unmet = @()
    if ($Module.depends) {
        foreach ($depId in $Module.depends) {
            if ($Status[$depId] -ne "DONE") {
                $unmet += $depId
            }
        }
    }
    return $unmet
}
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Monolithic hardening.psm1 (single module) | Phase-aligned split modules (debloat, privacy, ui-tweaks) | This phase | Enables independent re-running per concern area; prepares for Phase 9 remediation |
| Restore point inside module | Restore point in orchestrator | This phase | Satisfies CONF-01 -- restore point exists before ANY changes |
| Platform-filtered module list (windows/macOS) | Single-platform module list (windows only) | This phase | Simplifies menu and orchestrator -- no cross-platform code needed |
| Set-RegistryTweak as private function in hardening | Set-RegistryTweak as shared lib | This phase | Every module can use it without copy-pasting |
| `windows/` directory prefix | Flat repo layout | This phase | Cleaner structure, simpler path resolution |

**Deprecated/outdated:**
- `stub.psm1`: Will be replaced by per-module stubs (install.psm1, edrive.psm1, etc.)
- `stub-macos` / `stub-windows` entries in modules.json: Removed entirely (single-platform repo)
- `setup.sh`: Removed entirely (no macOS support)
- "Dev Setup" branding: Replaced with "Windows Fresh Install Setup"

## Open Questions

1. **Reboot checkpoint placement**
   - What we know: The existing `checkpoint.psm1` supports reboot-and-resume via scheduled task. The hardening module did not previously require reboots.
   - What's unclear: Which of the new 8 modules will need reboots between them? The most likely candidate is the install module (Phase 5) if it installs something requiring a reboot, or gaming optimization (Phase 7) if VBS changes need a reboot.
   - Recommendation: Keep `checkpoint.psm1` as-is during Phase 1 -- it's functional and doesn't need changes yet. Reboot placement is a Phase 5/7 concern. The scheduled task name should be updated from "DevSetup-Resume" to "FreshInstallSetup-Resume" as part of branding cleanup.

2. **Test-RegistryValue location after extraction**
   - What we know: `Test-RegistryValue` is currently in `common.psm1`. `Set-RegistryTweak` (moving to `registry.psm1`) depends on it.
   - What's unclear: Should `Test-RegistryValue` stay in `common.psm1` or move to `registry.psm1` alongside `Set-RegistryTweak`?
   - Recommendation: Move `Test-RegistryValue` to `registry.psm1` as well. It is registry-specific, and keeping the pair together eliminates the cross-module dependency. `common.psm1` keeps `Write-Status`, `Write-ModuleSummary`, `Reset-StatusCounters`, `Test-CommandExists`, `Test-AppInstalled`, and `Invoke-ModuleWithErrorHandling`. The `registry.psm1` module would still depend on `common.psm1` for `Write-Status`, but that is a lighter coupling than the reverse.

3. **modules.json version bump**
   - What we know: Current modules.json has `"version": 1`. The new schema adds fields (`phase`, `order`, `depends`).
   - What's unclear: Whether existing code checks the version field.
   - Recommendation: Bump to `"version": 2`. The orchestrator doesn't currently validate the version field, but it's good practice for future compatibility.

## Sources

### Primary (HIGH confidence)
- [Microsoft Learn - Checkpoint-Computer](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.management/checkpoint-computer?view=powershell-5.1) -- Cmdlet documentation, limitations, PS 5.1 only
- [Microsoft Learn - Import-Module](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/import-module?view=powershell-7.5) -- Module loading behavior, scope, nested modules
- [Microsoft Learn - about_Module_Manifests](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_module_manifests?view=powershell-7.5) -- NestedModules, RequiredModules declarations
- Existing codebase: `windows/setup.ps1`, `windows/lib/*.psm1`, `windows/modules/hardening.psm1`, `config/modules.json` -- direct inspection of all files

### Secondary (MEDIUM confidence)
- [PowerShell GitHub Issue #14487](https://github.com/PowerShell/PowerShell/issues/14487) -- Checkpoint-Computer not available in PS 7, confirmed by multiple reporters
- [ElevenForum - Create System Restore Point in Windows 11](https://www.elevenforum.com/t/create-system-restore-point-in-windows-11.3602/) -- SystemRestorePointCreationFrequency bypass, community verified
- [NinjaOne - Change System Restore Point Creation Frequency](https://www.ninjaone.com/blog/change-system-restore-point-creation-frequency-in-windows/) -- Registry bypass technique with step-by-step

### Tertiary (LOW confidence)
- [PowerShellExplained.com - DependsOn Module](https://powershellexplained.com/2018-08-26-Powershell-DependsOn/) -- Dependency ordering patterns in PowerShell (used for design inspiration, not direct dependency)
- [Microsoft/Requirements GitHub](https://github.com/microsoft/Requirements) -- Declarative idempotent requirements framework (used for pattern validation, not direct dependency)

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH -- All technologies are PS 5.1 built-ins, no external dependencies, verified against official Microsoft docs
- Architecture: HIGH -- Direct inspection of existing codebase, all proposed changes are reorganization of proven code
- Pitfalls: HIGH -- Identified from actual code inspection (path references, import scope) and verified against official docs (PS 5.1 vs 7, restore point limits)

**Research date:** 2026-02-22
**Valid until:** 2026-04-22 (60 days -- stable domain, no expected changes to PS 5.1 or Windows 11 restore point behavior)
