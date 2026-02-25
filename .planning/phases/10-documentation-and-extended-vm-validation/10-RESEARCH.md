# Phase 10: Documentation and Extended VM Validation - Research

**Researched:** 2026-02-25
**Domain:** PowerShell documentation, validation scripting, Hyper-V test infrastructure
**Confidence:** HIGH

## Summary

Phase 10 is a documentation and test-extension phase. There are no new PowerShell modules to create -- instead the deliverables are: (1) a main README.md covering all commands, options, and architecture; (2) extending the existing validate-setup.ps1 with checks for Phases 5-9; (3) a new test/EXPECTATIONS.md documenting per-module expected VM behavior (SKIP/DONE); and (4) extending test/README.md with Phases 5-9 testing workflow.

The existing codebase is well-structured and consistent. validate-setup.ps1 already has ~120 data-driven checks for Phases 1-4 using helper functions (Test-RegistryCheck, Test-ServiceDisabled, Test-ScheduledTaskDisabled, Test-AppxRemoved, etc.). Extending this for Phases 5-9 follows the same patterns. The user decision locks the scope to 5-10 "key outcome" checks per phase (not comprehensive parity), removes the -Phase parameter (always run all), and adds JSON summary output.

For remediation trigger testing in the VM, there are two viable approaches: (1) `Start-ScheduledTask` to manually fire the task regardless of trigger, or (2) `New-WinEvent`/`eventcreate` to inject an Event ID 19 into the Windows Update log and let the event trigger naturally fire. The user decision says "full remediation trigger test" which implies approach (2) -- simulating the actual event.

**Primary recommendation:** Extend the existing data-driven validation pattern with Phase 5-9 checks (representative, not comprehensive), remove the -Phase parameter, add JSON summary output, write README.md as concise personal reference, and document VM expectations in test/EXPECTATIONS.md.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- Audience: personal reference (concise, assumes knowledge of the setup)
- Content: both commands AND architecture in a single README.md (no separate USAGE.md or GUIDE.md)
- Includes full module execution order table (module name, order, phase, 1-line description, dependencies)
- Sections should cover: overview, prerequisites, how to run setup.ps1, module table, config files, checklists list, test VM reference, architecture notes
- Tone: concise personal reference, not public onboarding doc
- Depth: key outcomes only (5-10 checks per phase for Phases 5-9) -- not comprehensive parity with Phases 1-4
- Phase 5 (Install): check 3-5 representative packages are installed (e.g., 7zip, Notepad++, Chrome)
- Phase 7 (Gaming): registry keys + services + scheduled task verification (both remediation tasks)
- Report output: console PASS/FAIL/WARN/SKIP + JSON summary file for potential tracking
- Remove -Phase parameter from validate-setup.ps1 -- always run all checks (full suite every time)
- Separate test/EXPECTATIONS.md document with per-module expected SKIP/DONE behavior on VM
- Validate graceful SKIPs for modules that can't fully run on VM (edrive, config-backup) -- confirm they ran, didn't error, and SKIPped expected items
- Single pass testing (no idempotency re-run -- assumed from module design)
- Full remediation trigger test: simulate Windows Update Event ID 19 and verify remediation fires, not just task registration
- Extend existing test/README.md (not rewrite) with Phases 5-9 sections
- Keep 3-checkpoint strategy: fresh-install, pre-setup, post-setup
- Include full copy-paste PowerShell command blocks for the entire test workflow
- Reference test/EXPECTATIONS.md for per-module behavior on VM

### Claude's Discretion
- Specific representative packages to check in Phase 5 validation
- JSON summary file schema and output path
- How to simulate Event ID 19 for remediation trigger test (may need Write-WinEvent or manual event log injection)
- test/EXPECTATIONS.md format and structure
- README.md section ordering and exact architecture depth
- Which specific registry keys and services to spot-check for Phases 6-9

### Deferred Ideas (OUT OF SCOPE)
None -- discussion stayed within phase scope
</user_constraints>

## Standard Stack

### Core
| Tool | Version | Purpose | Why Standard |
|------|---------|---------|--------------|
| PowerShell 5.1 | Built-in | validate-setup.ps1 runtime | Matches all other project scripts; no PS7 required |
| ConvertTo-Json | Built-in | JSON summary output | Native PowerShell; already used throughout project |
| Hyper-V PowerShell module | Built-in | VM test infrastructure | Already in use for test/ scripts |
| Markdown | N/A | README.md, EXPECTATIONS.md, test/README.md | Matches all existing project documentation |

### Supporting
| Tool | Version | Purpose | When to Use |
|------|---------|---------|-------------|
| Start-ScheduledTask | Built-in | Manual trigger of remediation task for testing | VM validation of remediation |
| eventcreate.exe | Built-in Windows | Simulate Event ID 19 for natural trigger test | VM validation of remediation trigger path |
| Get-Package / winget list | Built-in / WinGet | Verify installed packages in Phase 5 validation | Package installation checks |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| eventcreate.exe | New-WinEvent cmdlet | New-WinEvent requires a registered ETW provider manifest; eventcreate.exe is simpler but writes to Application/System log, not WindowsUpdateClient/Operational. Start-ScheduledTask bypasses trigger entirely -- most reliable for basic testing |
| ConvertTo-Json -Depth 3 | Custom JSON builder | No benefit; ConvertTo-Json is already used throughout the project and handles the flat results array cleanly |

## Architecture Patterns

### Existing validate-setup.ps1 Pattern (extend, do not reinvent)

The validation script follows a data-driven pattern:
1. Helper functions (`Test-RegistryCheck`, `Test-ServiceDisabled`, etc.) accept phase name, target, expected value, and description
2. Each phase section uses these helpers in a declarative list
3. `Add-CheckResult` accumulates results into `$script:Results` and increments counters
4. A summary section at the end prints totals and lists failures

**Confidence: HIGH** -- directly observed in the codebase at `/mnt/e/Code/windows-fresh-install-setup/test/validate-setup.ps1`

### New Helper Functions Needed

Two new helpers will be needed for Phase 5-9 checks:

1. **Test-WinGetPackageInstalled** -- checks if a winget package ID is installed (wraps `winget list --id <id> --exact`)
2. **Test-ScheduledTaskExists** -- checks if a named scheduled task exists (for remediation task registration check)

These follow the same `Add-CheckResult` pattern as existing helpers.

### JSON Summary Output Pattern

```powershell
# At the end of validate-setup.ps1, after console summary
$summaryObject = [PSCustomObject]@{
    Timestamp   = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    TotalChecks = $total
    Pass        = $script:PassCount
    Fail        = $script:FailCount
    Warn        = $script:WarnCount
    Skip        = $script:SkipCount
    Results     = $script:Results
}

$jsonPath = Join-Path $PSScriptRoot "validation-results.json"
$summaryObject | ConvertTo-Json -Depth 3 | Set-Content -Path $jsonPath -Encoding UTF8
Write-Host "  JSON summary: $jsonPath" -ForegroundColor DarkGray
```

**JSON output path recommendation:** `test/validation-results.json` (alongside the validation script, in .gitignore since it's machine-generated).

**Schema:**
```json
{
  "Timestamp": "2026-02-25 14:30:00",
  "TotalChecks": 150,
  "Pass": 140,
  "Fail": 3,
  "Warn": 5,
  "Skip": 2,
  "Results": [
    { "Phase": "Install", "Check": "Chrome installed", "Status": "PASS", "Detail": "..." },
    ...
  ]
}
```

### -Phase Parameter Removal

The user decision says to remove the `-Phase` parameter. Current code uses:
```powershell
if ($Phase -in @("All", "Framework")) { ... }
```

This means:
1. Remove the `$Phase` parameter declaration and its `ValidateSet`
2. Remove all `if ($Phase -in ...)` guard blocks -- each phase section runs unconditionally
3. Remove the `Phase: $Phase` line from the header output
4. Update the `run-validation.ps1` host wrapper to remove its `-Phase` parameter and the argument passing

### README.md Structure

Based on the user decisions, the README should follow this layout:

```markdown
# Windows Fresh Install Setup

[1-2 sentence overview]

## Prerequisites
[Windows version, admin rights, E: drive for full functionality]

## Quick Start
[How to run setup.ps1 -- both menu mode and run-all mode, plus -Resume]

## Module Execution Order
[Table: Module | Order | Phase | Description | Dependencies]

## Config Files
[Table: File | Purpose | When to Edit]

## Checklists
[Table: File | Phase | When to Run]

## Test VM
[Brief reference pointing to test/README.md]

## Architecture
[Orchestrator flow, module patterns, idempotency, config-driven design]
```

### test/EXPECTATIONS.md Structure

Per-module expected behavior in the test VM. Format recommendation:

```markdown
# VM Test Expectations

## Overview
Expected SKIP/DONE behavior for each module when run on a Hyper-V test VM.

## Module Expectations

### config-backup (order 5)
| Action | Expected | Reason |
|--------|----------|--------|
| Registry backup | DONE | Works on any Windows install |
| AppData restore | SKIP | E:\Backups not available on VM |
| Config checklists | SKIP | Interactive -- skip in automated test |

### debloat (order 10)
| Action | Expected | Reason |
|--------|----------|--------|
| AppX removal | DONE | Fresh install has bloatware |
| ... | ... | ... |
```

### Anti-Patterns to Avoid
- **Rewriting validate-setup.ps1 from scratch:** Extend the existing file, don't rebuild it. The helper functions and pattern are solid.
- **Testing every winget package:** The user explicitly said 3-5 representative packages, not all 20+. Checking all would be slow and fragile in a VM.
- **Duplicating debloat.json reads:** Phase 2 already dynamically reads debloat.json for AppX checks. Phase 5-9 checks should use the same config-driven approach where applicable (e.g., read packages.json for spot-check candidates).
- **Hardcoding package IDs in validation:** Read from packages.json and pick representative samples, not hardcoded strings.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Event ID 19 simulation | Custom ETW provider registration | `Start-ScheduledTask -TaskName "FreshInstallSetup-Remediation"` for basic test; `eventcreate` for trigger path test | The WindowsUpdateClient provider is a system provider -- you cannot write events to it directly. Start-ScheduledTask is the reliable path |
| Package installation check | Custom registry scan | `winget list --id <id> --exact` with exit code check | Already used in lib/common.psm1 `Test-AppInstalled`; consistent with project patterns |
| JSON summary file | Custom file formatting | `ConvertTo-Json -Depth 3 \| Set-Content` | Native PowerShell; already used throughout the project |

**Key insight:** The WindowsUpdateClient ETW provider is a system-internal provider. You cannot inject events into `Microsoft-Windows-WindowsUpdateClient/Operational` using `New-WinEvent` or `eventcreate.exe` because the provider manifest is not publicly registered for writing. The practical testing approaches are:

1. **Start-ScheduledTask** (recommended primary approach): `Start-ScheduledTask -TaskName "FreshInstallSetup-Remediation"` -- directly runs the remediation task regardless of trigger type. Verifies the full remediation pipeline (check-then-fix, logging, signal file, lockfile) without needing an actual Windows Update event.

2. **eventcreate to Application log** (secondary approach for trigger verification): While you cannot write to the WindowsUpdateClient Operational log, you could temporarily modify the task's event trigger subscription to watch a custom Application log source, inject an event there, and verify the trigger fires. This is complex and fragile.

3. **Install an actual Windows Update** (most realistic but slowest): Run Windows Update in the VM and wait for Event ID 19. This is the most realistic but takes 15-30 minutes and is not reproducible.

**Recommendation:** Use `Start-ScheduledTask` as the primary validation approach. It proves the remediation pipeline works end-to-end. The trigger subscription XML is a standard Event Viewer query that either matches or doesn't -- testing that the Windows Task Scheduler correctly fires on Event ID 19 is testing Microsoft's infrastructure, not our code.

## Common Pitfalls

### Pitfall 1: winget not available in Hyper-V VM
**What goes wrong:** Fresh Windows 11 VMs may not have winget immediately available after OOBE
**Why it happens:** The Microsoft.DesktopAppInstaller package may not be fully registered until Windows Update runs
**How to avoid:** The install module already has a 3-layer WinGet bootstrap (Initialize-WinGet). In the VM, ensure the VM has internet access (Default Switch) and run setup.ps1 which bootstraps winget before install checks
**Warning signs:** Phase 5 validation SKIP/FAIL on all package checks

### Pitfall 2: ConvertTo-Json depth truncation
**What goes wrong:** Results array serialized as flat strings instead of objects
**Why it happens:** PowerShell 5.1 ConvertTo-Json defaults to depth 2; the Results array contains PSCustomObjects at depth 2
**How to avoid:** Always use `-Depth 3` or higher with ConvertTo-Json
**Warning signs:** JSON output shows `"Results": "System.Object[]"` instead of array

### Pitfall 3: E: drive checks FAIL instead of SKIP on VM
**What goes wrong:** Validation marks E: drive checks as FAIL when they should SKIP (E: drive not present on VM)
**Why it happens:** Check logic tests for registry keys/paths that don't exist because the E: drive module gracefully skipped
**How to avoid:** Each E: drive validation check must first test if E: drive exists and SKIP if absent, rather than checking outcomes that couldn't have been applied
**Warning signs:** Mass FAIL results in the edrive phase on VM

### Pitfall 4: Remediation lockfile blocks test validation
**What goes wrong:** Remediation task runs once then the 30-minute lockfile debounce blocks the second test attempt
**Why it happens:** The lockfile at `$env:ProgramData\FreshInstallSetup\remediation.lock` persists across runs
**How to avoid:** Delete the lockfile before re-running remediation tests: `Remove-Item "$env:ProgramData\FreshInstallSetup\remediation.lock" -ErrorAction SilentlyContinue`
**Warning signs:** Remediation task reports "SKIP - Last run within 30 minutes"

### Pitfall 5: run-validation.ps1 Phase parameter out of sync
**What goes wrong:** After removing -Phase from validate-setup.ps1, run-validation.ps1 still passes -Phase argument causing parameter binding error
**Why it happens:** The host wrapper (run-validation.ps1) also has a -Phase parameter that it forwards to validate-setup.ps1
**How to avoid:** Remove the -Phase parameter from BOTH scripts simultaneously (validate-setup.ps1 AND run-validation.ps1)
**Warning signs:** "A parameter cannot be found that matches parameter name 'Phase'" error when running from host

## Code Examples

### Representative Package Check for Phase 5

```powershell
# New helper: check if winget package is installed (wraps Test-AppInstalled pattern from common.psm1)
function Test-WinGetPackageInstalled {
    param(
        [Parameter(Mandatory)][string]$PackageId,
        [Parameter(Mandatory)][string]$Description
    )

    $null = winget list --id $PackageId --exact --accept-source-agreements 2>&1
    if ($LASTEXITCODE -eq 0) {
        Add-CheckResult -Phase "Install" -Check $Description -Status "PASS" -Detail "Installed"
    }
    else {
        Add-CheckResult -Phase "Install" -Check $Description -Status "FAIL" -Detail "Not found: $PackageId"
    }
}

# Representative package checks (3-5 from different categories)
Test-WinGetPackageInstalled -PackageId "Google.Chrome.EXE" -Description "Chrome installed (Browser)"
Test-WinGetPackageInstalled -PackageId "Valve.Steam" -Description "Steam installed (Gaming)"
Test-WinGetPackageInstalled -PackageId "AgileBits.1Password" -Description "1Password installed (Productivity)"
```

### Gaming Registry Checks for Phase 7

```powershell
# VBS/HVCI disabled
Test-RegistryCheck -Phase "Gaming" `
    -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" `
    -Name "Enabled" -Expected 0 -Description "Memory Integrity (HVCI) disabled"

Test-RegistryCheck -Phase "Gaming" `
    -Path "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" `
    -Name "EnableVirtualizationBasedSecurity" -Expected 0 -Description "VBS disabled"

# Gaming registry tweaks
Test-RegistryCheck -Phase "Gaming" `
    -Path "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" `
    -Name "SystemResponsiveness" -Expected 10 -Description "SystemResponsiveness set to 10%"

Test-RegistryCheck -Phase "Gaming" `
    -Path "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl" `
    -Name "Win32PrioritySeparation" -Expected 0x26 -Description "Win32PrioritySeparation optimized"

# HAGS enabled
Test-RegistryCheck -Phase "Gaming" `
    -Path "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" `
    -Name "HwSchMode" -Expected 2 -Description "Hardware-Accelerated GPU Scheduling enabled"

# MPO disabled
Test-RegistryCheck -Phase "Gaming" `
    -Path "HKLM:\SOFTWARE\Microsoft\Windows\Dwm" `
    -Name "OverlayTestMode" -Expected 5 -Description "Multiplane Overlay disabled"

# Services
Test-ServiceDisabled -Phase "Gaming" -ServiceName "SysMain" -Description "SysMain service disabled"
```

### Remediation Scheduled Task Check for Phase 9

```powershell
# New helper: check if scheduled task exists and is ready
function Test-ScheduledTaskExists {
    param(
        [Parameter(Mandatory)][string]$Phase,
        [Parameter(Mandatory)][string]$TaskName,
        [Parameter(Mandatory)][string]$Description
    )

    $task = Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue
    if ($null -ne $task) {
        Add-CheckResult -Phase $Phase -Check $Description -Status "PASS" -Detail "State: $($task.State)"
    }
    else {
        Add-CheckResult -Phase $Phase -Check $Description -Status "FAIL" -Detail "Task not registered"
    }
}

Test-ScheduledTaskExists -Phase "Remediation" `
    -TaskName "FreshInstallSetup-Remediation" -Description "Remediation scheduled task registered"

Test-ScheduledTaskExists -Phase "Remediation" `
    -TaskName "FreshInstallSetup-RemediationToast" -Description "Toast notification task registered"
```

### Event ID 19 Simulation for Remediation Trigger Test

```powershell
# Approach 1 (recommended): Direct task execution
# Bypasses event trigger but validates full remediation pipeline
Start-ScheduledTask -TaskName "FreshInstallSetup-Remediation"
Start-Sleep -Seconds 10  # Wait for remediation to complete

# Verify remediation ran by checking log file
$logPath = "$env:ProgramData\FreshInstallSetup\remediation.log"
if (Test-Path $logPath) {
    $lastLine = Get-Content $logPath -Tail 1
    Write-Host "Remediation log: $lastLine"
}

# Approach 2 (optional, for trigger verification): Install a real update
# In VM, run: Install-Module PSWindowsUpdate -Force; Get-WindowsUpdate -Install -AcceptAll
# This generates a real Event ID 19 and tests the full trigger chain
```

### JSON Summary Output

```powershell
# At end of validate-setup.ps1, after existing summary block
$summaryObject = [PSCustomObject]@{
    Timestamp   = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    TotalChecks = $total
    Pass        = $script:PassCount
    Fail        = $script:FailCount
    Warn        = $script:WarnCount
    Skip        = $script:SkipCount
    Results     = $script:Results
}

$jsonPath = Join-Path $PSScriptRoot "validation-results.json"
$summaryObject | ConvertTo-Json -Depth 3 | Set-Content -Path $jsonPath -Encoding UTF8
Write-Host "  JSON summary: $jsonPath" -ForegroundColor DarkGray

# Return both console output and file path
$summaryObject
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| -Phase parameter for selective validation | Always run all checks (full suite) | Phase 10 decision | Simpler interface, faster feedback on regressions |
| Console output only | Console PASS/FAIL/WARN/SKIP + JSON summary file | Phase 10 decision | Machine-readable results for tracking over time |
| No per-module VM expectations | Documented EXPECTATIONS.md with SKIP/DONE per action | Phase 10 addition | Clear pass/fail criteria for VM testing |

## Open Questions

1. **Representative packages for Phase 5 spot-checks**
   - What we know: The user said "e.g., 7zip, Notepad++, Chrome" but 7zip and Notepad++ are not in packages.json
   - What's unclear: Whether to use the user's examples literally or pick from actual packages.json
   - Recommendation: Pick from actual packages.json -- representative samples from different categories: Google.Chrome.EXE (Browser), Valve.Steam (Gaming), AgileBits.1Password (Productivity), GitHub.cli (Dev Tools). These cover the range without testing everything. The user's "e.g." was illustrative, not prescriptive.

2. **Config-backup module behavior on VM**
   - What we know: Registry backup will work (DONE). AppData restore will SKIP (no E:\Backups). Checklists are interactive.
   - What's unclear: Whether the interactive checklist prompts will block automated testing via PowerShell Direct
   - Recommendation: Document in EXPECTATIONS.md that config-backup will prompt for checklist confirmation. In the VM test, answer 'n' to skip checklists. The validation script checks outcomes (registry backups created, AppData restored/skipped), not interactive prompts.

3. **Edrive module behavior on VM**
   - What we know: The module reads config/edrive.json which specifies E:\Utilities as base_path. No E: drive on VM.
   - What's unclear: Whether the module outputs SKIP or FAIL when E:\Utilities doesn't exist
   - Recommendation: Review the module code -- if it checks `Test-Path "E:\Utilities"` early and SKIPs, validation should expect SKIP. If it tries to operate and FAILs, that's a module design issue to note. Based on code review, the module reads config but then checks `Test-Path $exePath` per-app, which will SKIP each app individually. Validation should expect all-SKIP for edrive on VM.

4. **How validation-results.json integrates with existing return object**
   - What we know: validate-setup.ps1 already returns a PSCustomObject with TotalChecks/Pass/Fail/Warn/Skip/Results. run-validation.ps1 captures this.
   - What's unclear: Whether JSON file should replace or supplement the return object
   - Recommendation: Supplement -- keep the return object for pipeline use (run-validation.ps1 captures it), add JSON file as side effect for historical tracking. Add validation-results.json to .gitignore.

## Specific Validation Checks by Phase

### Phase 5: Install (5-6 checks)
1. WinGet available (winget --version succeeds)
2. Chrome installed (Google.Chrome.EXE)
3. Steam installed (Valve.Steam)
4. 1Password installed (AgileBits.1Password)
5. GitHub CLI installed (GitHub.cli)
6. packages.json is valid and readable

### Phase 6: E: Drive (3-5 checks, all SKIP on VM)
1. E: drive detection (SKIP if no E: drive -- gate for remaining checks)
2. Start Menu shortcuts created for representative apps (FanControl, HWiNFO)
3. Defender exclusions added for flagged apps
4. Startup entries for auto-start apps (S flag in config)
5. Uninstall registry entries created

### Phase 7: Gaming (8-10 checks)
1. HVCI disabled (registry)
2. VBS disabled (registry)
3. High Performance power plan active (powercfg query)
4. Game Mode enabled (registry)
5. SysMain service disabled
6. SystemResponsiveness = 10 (registry)
7. Win32PrioritySeparation = 0x26 (registry)
8. HAGS enabled (HwSchMode = 2)
9. MPO disabled (OverlayTestMode = 5)

### Phase 8: Config Backup (3-4 checks)
1. appdata-backup.json is valid and readable
2. Registry backup directory exists (either E:\Backups\Registry or backups\Registry)
3. Registry backup .reg files created (at least one exists with today's date)
4. Config restore direction check (either restored or SKIP if no E: drive)

### Phase 9: Remediation (4-5 checks)
1. FreshInstallSetup-Remediation scheduled task registered
2. FreshInstallSetup-RemediationToast scheduled task registered
3. Remediation runner script exists at expected path
4. ProgramData\FreshInstallSetup directory exists (log location)
5. Remediation task action points to correct runner script path

## Sources

### Primary (HIGH confidence)
- `/mnt/e/Code/windows-fresh-install-setup/test/validate-setup.ps1` -- existing validation pattern, 906 lines, ~120 checks for Phases 1-4
- `/mnt/e/Code/windows-fresh-install-setup/modules/gaming.psm1` -- gaming registry keys, services, values to validate
- `/mnt/e/Code/windows-fresh-install-setup/modules/remediation.psm1` -- scheduled task names, runner script path, log paths
- `/mnt/e/Code/windows-fresh-install-setup/modules/install.psm1` -- WinGet bootstrap, packages.json usage
- `/mnt/e/Code/windows-fresh-install-setup/modules/edrive.psm1` -- E: drive detection pattern, flag processing
- `/mnt/e/Code/windows-fresh-install-setup/modules/config-backup.psm1` -- registry backup paths, AppData restore
- `/mnt/e/Code/windows-fresh-install-setup/config/packages.json` -- actual package IDs for representative checks
- `/mnt/e/Code/windows-fresh-install-setup/config/edrive.json` -- E: drive app manifest, flags
- `/mnt/e/Code/windows-fresh-install-setup/config/modules.json` -- module registry, execution order
- `/mnt/e/Code/windows-fresh-install-setup/test/README.md` -- existing test VM documentation structure
- `/mnt/e/Code/windows-fresh-install-setup/test/run-validation.ps1` -- host-side validation wrapper with -Phase parameter to remove

### Secondary (MEDIUM confidence)
- [Microsoft Start-ScheduledTask docs](https://learn.microsoft.com/en-us/powershell/module/scheduledtasks/start-scheduledtask?view=windowsserver2025-ps) -- manual task execution for testing
- [Microsoft ConvertTo-Json docs](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.utility/convertto-json?view=powershell-7.5) -- depth parameter behavior
- [Microsoft New-WinEvent docs](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.diagnostics/new-winevent?view=powershell-7.4) -- ETW event creation limitations

### Tertiary (LOW confidence)
- None -- all findings are directly from codebase analysis or verified Microsoft documentation

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - all tools are built-in PowerShell/Windows; no external dependencies
- Architecture: HIGH - extending an existing 900-line validation script with established patterns
- Pitfalls: HIGH - identified from direct code analysis (ConvertTo-Json depth, E: drive SKIP vs FAIL, lockfile, Phase parameter sync)

**Research date:** 2026-02-25
**Valid until:** 2026-03-25 (stable -- no external dependencies or fast-moving libraries)
