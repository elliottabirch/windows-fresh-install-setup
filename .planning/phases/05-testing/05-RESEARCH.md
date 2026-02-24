# Phase 5: Program Installation - Research

**Researched:** 2026-02-24
**Domain:** WinGet package management, PowerShell automation, driver/prerequisite checklists
**Confidence:** HIGH

## Summary

Phase 5 implements bulk program installation on a fresh Windows 11 system using winget as the package manager. The core challenge is threefold: (1) bootstrapping winget itself, since it may not be immediately available after first login; (2) driving sequential, interactive (non-silent) installs from a version-controlled package list with dependency ordering and failure recovery; (3) creating interactive checklists for drivers and prerequisites that lack winget IDs.

The research confirms that winget provides robust CLI tooling for all needed operations. The bootstrap path is well-documented by Microsoft using the `Microsoft.WinGet.Client` PowerShell module and `Repair-WinGetPackageManager` cmdlet. The native `winget import` JSON format (schema v2.0) could theoretically be used for the package list, but it lacks support for categories, dependency declarations between packages, and interactive mode -- making a custom `config/packages.json` with per-package `winget install` calls the correct approach, as decided by the user.

**Primary recommendation:** Use a custom `config/packages.json` with categorized groups and `depends_on` fields. The install module reads this JSON, resolves topological install order, calls `winget install --id <ID> --exact --accept-source-agreements` per package (no `--silent` flag per user decision), and handles failures with continue-and-retry semantics. Bootstrap winget via `Repair-WinGetPackageManager` before any installs.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- Single JSON file (`config/packages.json`) with categorized groups (browsers, dev-tools, communication, etc.)
- Same pattern as `config/debloat.json` -- version-controlled, easily editable
- Each package entry includes a winget ID and can declare explicit dependencies via `depends_on`
- Categories are ordered logically but the dependency graph drives actual install order
- Interactive mode -- let each installer show its own UI (no `--silent` flag)
- Do NOT auto-accept license agreements -- let winget prompt for each
- Sequential installation -- one package at a time, no parallelism
- Explicit dependency resolution -- packages can declare `depends_on` pointing to other package IDs; script resolves topological order
- On failure: log the error, show FAIL status, continue to next package
- If a dependency fails, skip all packages that depend on it
- After all packages: list failures and prompt "Retry these N packages?"
- Module is idempotent -- rerunning skips already-installed packages
- Both: Markdown reference docs in repo AND an interactive PowerShell script for checklists
- Interactive script reads from the markdown docs
- For each checklist step: auto-download the installer where a direct URL exists, then walk through running each with confirmation
- Separate checklists for: drivers, dev prerequisites, peripheral software (exact contents determined by user's program-discovery.md markings)

### Claude's Discretion
- Winget bootstrap implementation details (App Installer detection, fallback approach)
- Exact JSON schema for packages.json (as long as it supports categories, winget IDs, and depends_on)
- How to detect if a package is already installed (winget list parsing vs exit codes)
- Checklist markdown structure and interactive script UX details

### Deferred Ideas (OUT OF SCOPE)
- E: drive portable app registration (PATH, Defender exclusions, startup entries) -- Phase 6
- Gaming optimization and GPU settings -- Phase 7
- Config backup/restore from E: drive -- Phase 8
- Peripheral software detailed configuration (Logitech profiles, Razer profiles) -- Phase 8 checklists
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| INST-01 | Script bootstraps winget if not immediately available on fresh install | WinGet bootstrap via `Repair-WinGetPackageManager` with `Microsoft.WinGet.Client` module; fallback via `Add-AppxPackage -RegisterByFamilyName`; detection via `Test-CommandExists "winget"` (already in common.psm1) |
| INST-02 | Repo contains version-controlled winget package list (JSON) of all C:-installed programs | Custom `config/packages.json` with schema supporting categories, winget IDs, `depends_on`, and optional metadata; user marks Y/C/N/E in program-discovery.md determine contents |
| INST-03 | Script performs bulk install of all packages from the winget list | Sequential `winget install --id <ID> --exact --accept-source-agreements` per package in topological order; idempotent via `winget list --id <ID> --exact` check (exit code 0 = installed); failure handling with skip-dependents and retry prompt |
| INST-04 | Repo contains driver installation checklist with direct download URLs | Markdown checklist in repo root with AMD chipset, NVIDIA GPU, Focusrite, Creative Sound Blaster download URLs and recommended install order |
| MANL-01 | Repo contains checklist for driver installation with download URLs and install order | Same as INST-04; driver checklist covers download URLs, install order (chipset first, GPU second, audio last), and verification steps |
| MANL-05 | Repo contains checklist for WoW development prerequisites | Markdown checklist covering: DEVCOM.Lua (winget), AutoHotkey.AutoHotkey (winget), Volta.Volta (winget) for Node.js, Python via winget, Microsoft.VisualStudio.2022.BuildTools with C++ workload via --override |
</phase_requirements>

## Standard Stack

### Core

| Tool | Version | Purpose | Why Standard |
|------|---------|---------|--------------|
| winget CLI | Latest (ships with App Installer) | Package manager for Windows programs | Official Microsoft tool; only supported CLI package manager for Windows |
| Microsoft.WinGet.Client | Latest from PSGallery | PowerShell module for winget bootstrap | Official Microsoft module; provides `Repair-WinGetPackageManager` cmdlet |
| PowerShell 5.1+ | Ships with Windows 11 | Script execution runtime | Already required by all other modules in this project |

### Supporting

| Tool | Purpose | When to Use |
|------|---------|-------------|
| `winget list --id <ID> --exact` | Check if package already installed | Before every install attempt (idempotency) |
| `winget install --id <ID> --exact` | Install a specific package | Core install operation |
| `Add-AppxPackage -RegisterByFamilyName` | Trigger App Installer registration | Fallback if `Repair-WinGetPackageManager` fails |
| `ConvertFrom-Json` / `Get-Content` | Parse packages.json | Load package list at module entry (same pattern as debloat.psm1) |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Custom packages.json + per-package install | `winget import` with native JSON | Native format lacks categories, `depends_on`, interactive mode control. User decided custom format. |
| `winget list` exit code check | `Microsoft.WinGet.Client` Find-WinGetPackage | PowerShell module returns objects but adds dependency; exit code approach is simpler and proven (already used in common.psm1 `Test-AppInstalled`) |
| Topological sort from PSGallery module | Hand-rolled Kahn's algorithm | Dependency graph is small (< 100 packages, < 10 edges); Kahn's algorithm is ~30 lines of PowerShell; no external dependency needed |

## Architecture Patterns

### Recommended Project Structure

```
config/
  packages.json          # Categorized winget package list (NEW)
modules/
  install.psm1           # Main install module (REPLACE stub)
checklists/
  drivers.md             # Driver installation checklist (NEW)
  wow-dev-prereqs.md     # WoW dev prerequisites checklist (NEW)
```

### Pattern 1: Config-Driven Module (established pattern)

**What:** Module reads a JSON config file at entry, iterates over entries, applies actions idempotently.
**When to use:** Every module in this project follows this pattern (debloat.psm1 reads debloat.json).
**Example:**

```powershell
# Source: existing pattern from modules/debloat.psm1
function Get-InstallConfig {
    $configPath = Join-Path $PSScriptRoot "..\config\packages.json"
    if (-not (Test-Path $configPath)) {
        Write-Status -Status "FAIL" -Message "Package config not found" -Detail $configPath
        return $null
    }
    return (Get-Content -Path $configPath -Raw | ConvertFrom-Json)
}
```

### Pattern 2: WinGet Bootstrap with Fallback

**What:** Multi-layer approach to ensure winget is available before installs begin.
**When to use:** At the start of `Invoke-Install`, before any package operations.
**Example:**

```powershell
# Source: https://learn.microsoft.com/en-us/windows/package-manager/winget/
function Initialize-WinGet {
    # Layer 1: Check if winget already works
    if (Test-CommandExists "winget") {
        $ver = winget --version 2>&1 | Select-Object -First 1
        Write-Status -Status "DONE" -Message "WinGet available" -Detail $ver
        return $true
    }

    Write-Status -Status "INFO" -Message "Bootstrapping WinGet..."

    # Layer 2: Try Repair-WinGetPackageManager (official Microsoft approach)
    try {
        $progressPreference = 'SilentlyContinue'
        Install-PackageProvider -Name NuGet -Force -ErrorAction Stop | Out-Null
        Install-Module -Name Microsoft.WinGet.Client -Force -Repository PSGallery -ErrorAction Stop | Out-Null
        Repair-WinGetPackageManager -AllUsers -ErrorAction Stop
        Write-Status -Status "DONE" -Message "WinGet bootstrapped" -Detail "via Repair-WinGetPackageManager"
        return $true
    }
    catch {
        Write-Status -Status "FAIL" -Message "Repair-WinGetPackageManager failed" -Detail $_.Exception.Message
    }

    # Layer 3: Fallback -- trigger App Installer registration
    try {
        Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction Stop
        Start-Sleep -Seconds 5
        if (Test-CommandExists "winget") {
            Write-Status -Status "DONE" -Message "WinGet bootstrapped" -Detail "via App Installer registration"
            return $true
        }
    }
    catch {
        Write-Status -Status "FAIL" -Message "App Installer registration failed" -Detail $_.Exception.Message
    }

    Write-Status -Status "FAIL" -Message "WinGet bootstrap failed" -Detail "All methods exhausted"
    return $false
}
```

### Pattern 3: Topological Sort for Dependency Order

**What:** Kahn's algorithm to resolve install order from `depends_on` declarations.
**When to use:** Before iterating packages, to ensure dependencies install first.
**Example:**

```powershell
# Kahn's algorithm for topological sort (DAG)
function Get-InstallOrder {
    param([array]$Packages)

    $byId = @{}
    $inDegree = @{}
    $adj = @{}

    foreach ($pkg in $Packages) {
        $byId[$pkg.id] = $pkg
        $inDegree[$pkg.id] = 0
        $adj[$pkg.id] = @()
    }

    foreach ($pkg in $Packages) {
        if ($pkg.depends_on) {
            foreach ($dep in $pkg.depends_on) {
                if ($adj.ContainsKey($dep)) {
                    $adj[$dep] += $pkg.id
                    $inDegree[$pkg.id]++
                }
            }
        }
    }

    $queue = [System.Collections.Queue]::new()
    foreach ($id in $inDegree.Keys) {
        if ($inDegree[$id] -eq 0) { $queue.Enqueue($id) }
    }

    $ordered = @()
    while ($queue.Count -gt 0) {
        $current = $queue.Dequeue()
        $ordered += $byId[$current]
        foreach ($neighbor in $adj[$current]) {
            $inDegree[$neighbor]--
            if ($inDegree[$neighbor] -eq 0) { $queue.Enqueue($neighbor) }
        }
    }

    return $ordered
}
```

### Pattern 4: Install with Skip-Already-Installed (Idempotency)

**What:** Use existing `Test-AppInstalled` from common.psm1 to skip already-installed packages.
**When to use:** Before every `winget install` call.
**Example:**

```powershell
# Source: existing lib/common.psm1 Test-AppInstalled uses winget list --id <ID> --exact
# Exit code 0 = installed, non-zero = not installed
function Install-WinGetPackage {
    param(
        [string]$PackageId,
        [string]$DisplayName
    )

    if (Test-AppInstalled -PackageId $PackageId) {
        Write-Status -Status "SKIP" -Message "Install $DisplayName" -Detail "Already installed"
        return "SKIP"
    }

    Write-Status -Status "RUN" -Message "Installing $DisplayName" -Detail $PackageId

    # Interactive mode: no --silent, no --accept-package-agreements
    # --accept-source-agreements avoids the source EULA prompt only
    $result = winget install --id $PackageId --exact --accept-source-agreements 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Status -Status "DONE" -Message "Install $DisplayName"
        return "DONE"
    }
    elseif ($LASTEXITCODE -eq -1978335135) {
        # APPINSTALLER_CLI_ERROR_PACKAGE_ALREADY_INSTALLED
        Write-Status -Status "SKIP" -Message "Install $DisplayName" -Detail "Already installed (winget confirmed)"
        return "SKIP"
    }
    else {
        Write-Status -Status "FAIL" -Message "Install $DisplayName" -Detail "Exit code: $LASTEXITCODE"
        return "FAIL"
    }
}
```

### Anti-Patterns to Avoid

- **Using `winget import` for this use case:** The native import format does not support categories, custom dependency ordering, or interactive mode. It also installs silently by default and cannot selectively skip packages.
- **Parsing winget text output:** Never parse `winget list` table output for install detection. Use exit codes (`$LASTEXITCODE -eq 0` after `winget list --id <ID> --exact`) which is what `Test-AppInstalled` already does.
- **Installing runtimes directly:** VC++ Redistributables, .NET runtimes, DirectX, etc. are typically pulled as winget dependencies automatically. Do not list them as explicit install targets unless a specific version is needed.
- **Hardcoding download URLs in scripts:** Driver/checklist URLs change frequently. Keep them in markdown docs that are easy to update, not embedded in PowerShell.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| WinGet bootstrap | Manual msixbundle download + dependency resolution | `Repair-WinGetPackageManager` from Microsoft.WinGet.Client | Microsoft maintains the bootstrap logic; handles VCLibs, UI.Xaml dependencies automatically |
| Package already-installed check | Custom registry scanning or ARP parsing | `Test-AppInstalled` (existing in common.psm1, uses `winget list --id --exact`) | Exit code approach is authoritative and already proven in the codebase |
| Topological sort | External PSGallery module | Inline Kahn's algorithm (~30 lines) | Dependency graph is tiny; avoids runtime PSGallery dependency on a fresh machine |
| Download file from URL | Custom `Invoke-WebRequest` with retry logic | PowerShell `Start-BitsTransfer` or `Invoke-WebRequest -OutFile` | One-time downloads for checklist items; no need for retry complexity |

**Key insight:** The install module's complexity is in orchestration (bootstrap, order, failure handling, retry), not in individual install operations. Each `winget install` call is simple; the module's value is in the wrapper logic.

## Common Pitfalls

### Pitfall 1: WinGet Not Available After First Login

**What goes wrong:** On a fresh Windows 11 install, `winget` may not be on PATH for 10-15 minutes after first user login. The App Installer package registers asynchronously via Microsoft Store.
**Why it happens:** Windows 11 ships with App Installer but the async Store update must complete before winget CLI is on PATH.
**How to avoid:** Always run `Initialize-WinGet` at module start. Use `Repair-WinGetPackageManager` as primary bootstrap; `Add-AppxPackage -RegisterByFamilyName` as fallback.
**Warning signs:** `winget : The term 'winget' is not recognized` error on fresh install.

### Pitfall 2: Interactive Install Hangs Without Visible Window

**What goes wrong:** Some installers (especially EXE-based) spawn a GUI window that may be behind the PowerShell console, appearing to hang.
**Why it happens:** `winget install` without `--silent` launches the installer's UI, but window focus may not transfer.
**How to avoid:** Document in the module's INFO message that users should check for installer windows. Consider adding a `Write-Status -Status "INFO"` message before each install reminding the user to look for the installer UI.
**Warning signs:** Install appears stuck with no progress for extended time.

### Pitfall 3: Exit Code Misinterpretation

**What goes wrong:** winget returns large negative numbers (e.g., -1978335135 for ALREADY_INSTALLED) that PowerShell may represent differently depending on context.
**Why it happens:** winget uses HRESULT-style error codes (0x8A15xxxx range). PowerShell's `$LASTEXITCODE` stores them as signed 32-bit integers.
**How to avoid:** Test for specific known codes: 0 (success), -1978335135 (already installed), -1978335212 (not found). Treat all other non-zero as failure.
**Warning signs:** Packages reported as FAIL that are actually already installed.

### Pitfall 4: Source Agreements Prompt Blocks Automation

**What goes wrong:** First run of `winget install` on a fresh machine prompts "Do you agree to all the source agreements?" which blocks script execution.
**Why it happens:** winget requires one-time acceptance of source agreements (msstore, winget community repo).
**How to avoid:** Always pass `--accept-source-agreements` flag on every `winget install` and `winget list` call.
**Warning signs:** Script appears to hang waiting for input at the first package.

### Pitfall 5: Dependency Failure Cascade

**What goes wrong:** If a dependency package (e.g., Visual Studio Build Tools) fails to install, all packages depending on it should be skipped, but a naive loop installs them anyway.
**Why it happens:** Simple foreach loop does not track which packages had failed dependencies.
**How to avoid:** Maintain a `$failedPackages` set. Before installing each package, check if any of its `depends_on` entries are in `$failedPackages`. If so, skip it and add it to the failed set.
**Warning signs:** Cascading failures where multiple packages fail with dependency errors.

### Pitfall 6: Repair-WinGetPackageManager Requires NuGet Provider

**What goes wrong:** `Install-Module Microsoft.WinGet.Client` fails because NuGet package provider is not installed on a fresh Windows 11 system.
**Why it happens:** PowerShell 5.1 ships without NuGet provider. PSGallery requires it.
**How to avoid:** Always run `Install-PackageProvider -Name NuGet -Force` before `Install-Module`. This is shown in the official Microsoft bootstrap example.
**Warning signs:** "No match was found for the specified search criteria" or "The provider is not trustworthy" errors.

## Code Examples

### packages.json Schema

```json
{
  "$schema": "https://raw.githubusercontent.com/user/repo/main/config/packages.schema.json",
  "version": 1,
  "categories": [
    {
      "name": "Browsers",
      "packages": [
        {
          "id": "Google.Chrome.EXE",
          "name": "Google Chrome"
        }
      ]
    },
    {
      "name": "Dev Tools",
      "packages": [
        {
          "id": "Microsoft.VisualStudioCode",
          "name": "Visual Studio Code"
        },
        {
          "id": "Microsoft.VisualStudio.2022.BuildTools",
          "name": "Visual Studio Build Tools 2022",
          "override": "--passive --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
        }
      ]
    },
    {
      "name": "Communication",
      "packages": [
        {
          "id": "SlackTechnologies.Slack",
          "name": "Slack"
        }
      ]
    }
  ]
}
```

**Schema notes:**
- `id`: winget package ID (used with `--id --exact`)
- `name`: human-readable display name (for status output)
- `depends_on`: optional array of other package `id` values that must install first
- `override`: optional string passed to `winget install --override` (for VS Build Tools workload selection)
- Categories are for human readability and JSON organization only; install order is determined by dependency graph

### Failure Tracking and Retry Pattern

```powershell
# Source: Pattern derived from user's failure handling decision
function Invoke-BulkInstall {
    param([array]$OrderedPackages)

    $failed = @{}       # id -> error message
    $skippedDeps = @{}  # id -> failed dependency id

    foreach ($pkg in $OrderedPackages) {
        # Check if any dependency failed
        $blockedBy = $null
        if ($pkg.depends_on) {
            foreach ($dep in $pkg.depends_on) {
                if ($failed.ContainsKey($dep) -or $skippedDeps.ContainsKey($dep)) {
                    $blockedBy = $dep
                    break
                }
            }
        }

        if ($blockedBy) {
            $skippedDeps[$pkg.id] = $blockedBy
            Write-Status -Status "SKIP" -Message "Install $($pkg.name)" -Detail "Dependency '$blockedBy' failed"
            continue
        }

        $result = Install-WinGetPackage -PackageId $pkg.id -DisplayName $pkg.name
        if ($result -eq "FAIL") {
            $failed[$pkg.id] = "Exit code: $LASTEXITCODE"
        }
    }

    # Summary and retry prompt
    $totalFailed = $failed.Count + $skippedDeps.Count
    if ($totalFailed -gt 0) {
        Write-Host ""
        Write-Status -Status "INFO" -Message "Installation complete with $totalFailed failures"
        foreach ($id in $failed.Keys) {
            Write-Status -Status "FAIL" -Message $id -Detail $failed[$id]
        }
        foreach ($id in $skippedDeps.Keys) {
            Write-Status -Status "SKIP" -Message $id -Detail "Blocked by $($skippedDeps[$id])"
        }

        $retryIds = @($failed.Keys)
        if ($retryIds.Count -gt 0) {
            $response = Read-Host "Retry $($retryIds.Count) failed packages? (y/n)"
            if ($response -eq "y") {
                foreach ($id in $retryIds) {
                    $pkg = $OrderedPackages | Where-Object { $_.id -eq $id }
                    Install-WinGetPackage -PackageId $pkg.id -DisplayName $pkg.name
                }
            }
        }
    }
}
```

### VS Build Tools with C++ Workload Override

```powershell
# Source: https://gist.github.com/robotdad/83041ccfe1bea895ffa0739192771732
# Visual Studio Build Tools requires --override to specify workloads
# The --wait flag is critical: without it, winget returns immediately
# while VS installer continues in background
winget install --id Microsoft.VisualStudio.2022.BuildTools --exact --accept-source-agreements `
    --override "--passive --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Manual msixbundle download for winget bootstrap | `Repair-WinGetPackageManager` from PSGallery module | 2023+ | Simpler bootstrap; Microsoft-maintained dependency resolution |
| `winget import` with exported JSON | Custom JSON + per-package `winget install` | N/A (design choice) | Enables categories, dependencies, interactive mode, and override flags |
| Silent install only (`--silent`) | Interactive mode (no `--silent` flag) | N/A (user preference) | Each installer shows its own UI; user controls install locations and options |

**Deprecated/outdated:**
- Direct GitHub release download of winget msixbundle: Still works but `Repair-WinGetPackageManager` is the recommended approach per Microsoft docs.
- `winget export/import` for machine provisioning: Being superseded by WinGet DSC (Desired State Configuration) for enterprise use, but DSC is deferred to v2 per project requirements.

## Driver Installation Research

### Recommended Install Order (HIGH confidence)

Based on community consensus and manufacturer recommendations:

1. **AMD Chipset Drivers** (first -- controls bus communication for all other hardware)
2. **NVIDIA GPU Drivers** (second -- depends on chipset/PCIe being properly initialized)
3. **Focusrite Audio Interface** (third -- USB audio; chipset USB support must be in place)
4. **Creative Sound Blaster** (fourth -- PCIe/USB audio card; after chipset)

### Download URLs

| Driver | Official URL | Notes |
|--------|-------------|-------|
| AMD Chipset | https://www.amd.com/en/support/download/drivers.html | Select chipset model (AM5/B650/X670E/X870E); auto-detect tool also available |
| NVIDIA GeForce | https://www.nvidia.com/en-us/geforce/drivers/ | Select GPU model; or use NVIDIA App for auto-detection |
| Focusrite | https://downloads.focusrite.com/focusrite | Select Scarlett model; includes Focusrite Control software |
| Creative Sound Blaster | https://support.creative.com/ | Select specific Sound Blaster model; includes Creative App |

### Checklist Auto-Download Feasibility

- AMD: Direct download URL changes per version; auto-detect tool is a small EXE at a stable URL. Best to link to the download page.
- NVIDIA: Same situation; download URL is dynamic. NVIDIA App is the recommended approach for driver management post-install.
- Focusrite: Downloads page is per-product. Direct download URL for the installer is accessible.
- Creative: Support portal requires product selection. Direct links are version-specific and change frequently.

**Recommendation:** Checklist should link to the download pages (stable URLs) rather than direct installer links (change with every release). The interactive script can open the browser to each URL.

## WoW Development Prerequisites Research

### Prerequisites with WinGet IDs

| Prerequisite | WinGet ID | Notes |
|-------------|-----------|-------|
| Lua runtime | `DEVCOM.Lua` | Latest is 5.4.6; installs lua.exe and headers |
| AutoHotkey v2 | `AutoHotkey.AutoHotkey` | Installs v2 by default; known issue with install location prompt (fixed in v2.0.3+) |
| Node.js (via Volta) | `Volta.Volta` | Per CLAUDE.md convention: use Volta, not direct Node install. After winget install, run `volta install node` separately |
| Python | `Python.Python.3.12` | Windows-side Python; WSL2 Python uses pyenv separately |
| Python Launcher | `Python.Launcher` | `py` command for version switching on Windows |
| C++ Build Tools | `Microsoft.VisualStudio.2022.BuildTools` | Requires `--override` with VCTools workload (see code example above) |

### Prerequisites Without WinGet IDs

None -- all WoW dev prerequisites have winget IDs or are handled via other tools (Volta for Node.js management).

### Post-Install Steps (checklist items, not automated)

- After Volta installs: run `volta install node` to install latest LTS Node.js
- After VS Build Tools: verify with `cl.exe` or `msbuild --version`
- After Python: verify with `py --list` to see installed versions
- After Lua: verify with `lua -v`

## Open Questions

1. **Program discovery markings not yet complete**
   - What we know: `program-discovery.md` lists all programs from current machine with winget IDs
   - What's unclear: User has not yet marked items as Y/C/N/E
   - Recommendation: Planner should assume markings will be provided before implementation begins. The packages.json will be populated based on Y-marked items; C-marked items go to checklists; N and E items are excluded from this phase.

2. **Checklist interactive script scope**
   - What we know: User wants both markdown reference docs AND an interactive PowerShell script
   - What's unclear: Should the interactive script be a standalone script or integrated into the module system (callable from menu)?
   - Recommendation: Make it a separate script (e.g., `scripts/Invoke-DriverChecklist.ps1`) callable standalone or from the menu. The install module itself only handles winget packages; checklists are supplementary.

3. **VS Build Tools --override in packages.json**
   - What we know: Build Tools requires `--override` flag to specify workloads
   - What's unclear: Should `override` be a first-class field in packages.json schema or handled as a special case?
   - Recommendation: Add an `override` field to the package JSON schema. The install function checks for it and appends `--override <value>` to the winget command. This keeps the logic generic.

## Sources

### Primary (HIGH confidence)
- [Microsoft Learn: WinGet install command](https://learn.microsoft.com/en-us/windows/package-manager/winget/install) - Full flag reference, interactive mode behavior
- [Microsoft Learn: WinGet overview](https://learn.microsoft.com/en-us/windows/package-manager/winget/) - Bootstrap instructions, `Repair-WinGetPackageManager` approach
- [Microsoft Learn: WinGet list command](https://learn.microsoft.com/en-us/windows/package-manager/winget/list) - Package detection via `--id --exact`
- [Microsoft Learn: WinGet import command](https://learn.microsoft.com/en-us/windows/package-manager/winget/import) - Native JSON format and flags
- [Microsoft Learn: WinGet export command](https://learn.microsoft.com/en-us/windows/package-manager/winget/export) - Export JSON schema reference
- [WinGet CLI return codes](https://github.com/microsoft/winget-cli/blob/master/doc/windows/package-manager/winget/returnCodes.md) - Exit codes: 0 (success), -1978335135 (already installed), -1978335212 (not found)
- [WinGet packages schema v2.0](https://raw.githubusercontent.com/microsoft/winget-cli/master/schemas/JSON/packages/packages.schema.2.0.json) - Official JSON schema for import/export
- [Existing codebase: lib/common.psm1](../../../lib/common.psm1) - `Test-AppInstalled`, `Write-Status`, `Test-CommandExists` functions
- [Existing codebase: modules/debloat.psm1](../../../modules/debloat.psm1) - Config-driven module pattern with `Get-DebloatConfig`

### Secondary (MEDIUM confidence)
- [VS Build Tools C++ workload install via winget](https://gist.github.com/robotdad/83041ccfe1bea895ffa0739192771732) - `--override` pattern for workload selection
- [AMD Drivers](https://www.amd.com/en/support/download/drivers.html) - Official AMD chipset driver download page
- [NVIDIA GeForce Drivers](https://www.nvidia.com/en-us/geforce/drivers/) - Official NVIDIA driver download page
- [Focusrite Downloads](https://downloads.focusrite.com/focusrite) - Official Focusrite driver/software download page
- [Creative Support](https://support.creative.com/) - Official Creative driver/software download page
- [DEVCOM.Lua on winget](https://winget.ragerworks.com/package/DEVCOM.Lua) - Confirmed winget ID for Lua runtime
- [Volta.Volta on winstall](https://winstall.app/apps/Volta.Volta) - Confirmed winget ID for Volta
- [AutoHotkey.AutoHotkey on winstall](https://winstall.app/apps/AutoHotkey.AutoHotkey) - Confirmed winget ID for AutoHotkey

### Tertiary (LOW confidence)
- [Driver install order community guidance](https://forums.tomshardware.com/threads/what-is-the-correct-way-sequence-to-install-the-chipset-and-video-card-drivers.3553914/) - Chipset-first recommendation from community consensus (AMD/NVIDIA say order does not matter, but best practice is chipset first)

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - winget CLI and PowerShell are well-documented by Microsoft; all patterns verified against official docs
- Architecture: HIGH - follows established config-driven module pattern already proven in phases 2-4 of this project
- Pitfalls: HIGH - bootstrap issues and exit codes verified against official Microsoft documentation and return codes reference
- Driver URLs: MEDIUM - URLs are stable landing pages but specific installer links change with each driver release
- WoW prerequisites winget IDs: MEDIUM - verified against winstall/winget community repos but IDs can change

**Research date:** 2026-02-24
**Valid until:** 2026-03-24 (stable domain; winget CLI changes slowly)
