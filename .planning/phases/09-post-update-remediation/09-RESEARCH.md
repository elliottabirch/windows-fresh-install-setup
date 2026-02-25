# Phase 9: Post-Update Remediation - Research

**Researched:** 2026-02-24
**Domain:** Windows scheduled tasks, event-driven automation, registry/service remediation, PowerShell module development
**Confidence:** HIGH

## Summary

Phase 9 creates a remediation module (`remediation.psm1`) that detects and re-applies settings reverted by Windows cumulative updates. The module follows the established project pattern (Write-Status, Set-RegistryTweak, orchestrator integration) and adds a scheduled task triggered by Windows Update success events (Event ID 19 in `Microsoft-Windows-WindowsUpdateClient/Operational`).

The core technical challenge is the event-trigger registration pattern -- `New-ScheduledTaskTrigger` does not support event triggers, so CIM class instantiation (`MSFT_TaskEventTrigger`) is required. The remediation logic itself is straightforward: the existing modules already contain all the registry keys, service names, and app lists. The remediation module re-checks and re-applies only the categories known to be reverted by Windows Update. Toast notifications to the user require BurntToast running in the user context (not SYSTEM), which demands a two-task architecture or an alternative lightweight approach.

**Primary recommendation:** Build a single `remediation.psm1` with check-then-fix functions for three categories (bloatware, telemetry/services, UI/registry), an event-triggered SYSTEM scheduled task with logon-deferred execution, lockfile debounce, append-only log to `E:\Backups\remediation.log`, and a toast notification via a companion user-context scheduled task.

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions
- Event log trigger: Windows Update success event (Event ID 19 in System log)
- Scheduled task runs at **next user logon** after the event fires (not immediately, not on a delay)
- Task runs as **SYSTEM** -- elevated automatically, works without active session, can modify HKLM
- **Lockfile debounce**: drop a timestamp lockfile on run; skip if last run was within 30 minutes (prevents duplicate runs from multiple update events)
- **Targeted categories only** -- not a full re-run of all modules. Only categories Windows Update is known to revert: bloatware reinstall, telemetry re-enable, UI setting resets
- New **remediation.psm1** module -- dedicated module with Invoke-Remediation export
- **Check-then-fix** approach for bloatware: query installed packages, only remove ones that reappeared
- Scheduled task registration lives **inside** remediation.psm1 -- auto-registers on first Invoke-Remediation call, idempotent (skips if task already exists)
- **Toast notification** when remediation runs and finds items to fix
- **Summary log** at E:\Backups\remediation.log -- timestamp, what was detected as reverted, what was re-applied, pass/fail
- Log file **appends forever** -- grows slowly (one entry per update), easy to grep history
- Fallback: if E: drive absent, researcher should determine fallback log path
- Manual trigger available via **orchestrator** menu and run-all -- same as any other module
- **Same check-first behavior** whether triggered manually or by scheduled task
- **Included in run-all** -- remediation runs last in module order. On fresh install it registers the task; on re-run it checks for reverts
- **Auto-registers** scheduled task on first run -- idempotent, skips if already exists

### Claude's Discretion
- Specific registry keys to check for reversion detection (researcher should identify known revert targets)
- Toast notification implementation (BurntToast module vs native PowerShell)
- Lockfile path and format
- Log entry format (structured vs plain text)
- Module order number in modules.json (should be highest/last)
- Which specific telemetry services and scheduled tasks to re-check (reference Phases 2, 3, 4 implementations)

### Deferred Ideas (OUT OF SCOPE)
None -- discussion stayed within phase scope.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|-----------------|
| UPDT-01 | Script or scheduled task detects when Windows Update has reverted debloating/privacy/UI changes | Event ID 19 trigger + CIM event subscription + check-then-fix detection functions |
| UPDT-02 | Remediation re-applies all registry tweaks, service disables, and bloatware removal idempotently | Reuse Set-RegistryTweak (already idempotent), service disable pattern, bloatware check-remove pattern |
</phase_requirements>

## Standard Stack

### Core
| Tool | Version | Purpose | Why Standard |
|------|---------|---------|--------------|
| PowerShell 5.1 | Built-in | Script execution, scheduled task registration | Project standard; all modules use PS 5.1 |
| Set-RegistryTweak | lib/registry.psm1 | Idempotent registry writes | Already checks current value before writing; SKIP if already set |
| Test-RegistryValue | lib/registry.psm1 | Registry value comparison | Returns bool for check-then-fix pattern |
| Register-ScheduledTask | Built-in cmdlet | Task registration | Standard Windows API for scheduled tasks |
| MSFT_TaskEventTrigger | CIM class | Event-based trigger | Only way to create event triggers via PowerShell (New-ScheduledTaskTrigger has no -OnEvent) |

### Supporting
| Tool | Version | Purpose | When to Use |
|------|---------|---------|-------------|
| BurntToast | 0.8.5+ (PSGallery) | Toast notifications | When remediation finds reverted items; requires user-context execution |
| Get-AppxPackage | Built-in | Bloatware detection | Check if removed apps have been reinstalled |

### Alternatives Considered
| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| BurntToast | Native .NET toast APIs (Windows.UI.Notifications) | BurntToast is simpler, well-tested, widely used. Native API requires AppId registration and more boilerplate. **Recommend BurntToast.** |
| Event ID 19 trigger | Startup trigger + "check if update happened since last run" | Event-driven is more precise, avoids unnecessary runs on every logon. **Stick with locked decision.** |
| CIM event trigger | schtasks.exe /create with XML | CIM approach is pure PowerShell, matches project patterns. schtasks.exe XML is harder to read/maintain. |

## Architecture Patterns

### Recommended Module Structure
```
modules/
  remediation.psm1          # Main module (Invoke-Remediation export)
config/
  debloat.json              # Existing -- used for bloatware check list
```

### Pattern 1: Check-Then-Fix Registry Remediation
**What:** For each registry key that Windows Update is known to revert, test current value and re-apply only if changed.
**When to use:** All registry-based settings (telemetry, ContentDeliveryManager, privacy toggles, UI tweaks, Edge policies).
**Example:**
```powershell
# Test-RegistryValue returns $false if value missing or different
if (-not (Test-RegistryValue -Path $path -Name $name -ExpectedValue $expected)) {
    Set-RegistryTweak -Path $path -Name $name -Value $expected -Description $desc
    $remediatedCount++
}
```
This pattern is already proven by every module in the project. Set-RegistryTweak internally does the same check, so calling it directly also works -- but wrapping with Test-RegistryValue first allows counting remediations vs skips separately for the log.

### Pattern 2: Check-Then-Fix Bloatware Remediation
**What:** Query installed AppX packages against the debloat.json remove list; remove only packages that reappeared.
**When to use:** Bloatware reinstall detection after Windows Update.
**Example:**
```powershell
$config = Get-Content (Join-Path $PSScriptRoot "..\config\debloat.json") -Raw | ConvertFrom-Json
$reinstalled = @()
foreach ($appName in $config.remove) {
    $pkg = Get-AppxPackage -Name $appName -AllUsers -ErrorAction SilentlyContinue
    if ($null -ne $pkg) {
        $reinstalled += $appName
        $pkg | Remove-AppxPackage -AllUsers -ErrorAction SilentlyContinue
        # Also re-deprovision
    }
}
```

### Pattern 3: Check-Then-Fix Service Remediation
**What:** Check if disabled services have been re-enabled; disable again if so.
**When to use:** DiagTrack, dmwappushservice, WerSvc, SysMain, Xbox services.
**Example:**
```powershell
foreach ($svcName in $servicesToCheck) {
    $svc = Get-Service -Name $svcName -ErrorAction SilentlyContinue
    if ($null -eq $svc) { continue }
    if ($svc.StartType -ne 'Disabled') {
        if ($svc.Status -eq 'Running') { Stop-Service -Name $svcName -Force }
        Set-Service -Name $svcName -StartupType Disabled
        $remediatedCount++
    }
}
```

### Pattern 4: CIM Event Trigger Registration
**What:** Create a scheduled task with an event log trigger using CIM class instantiation.
**When to use:** Registering the Windows Update event trigger (Event ID 19).
**Example:**
```powershell
# Source: https://xplantefeve.io/posts/SchdTskOnEvent (verified pattern)
$triggerClass = Get-CimClass -ClassName MSFT_TaskEventTrigger -Namespace Root/Microsoft/Windows/TaskScheduler
$trigger = $triggerClass | New-CimInstance -ClientOnly
$trigger.Enabled = $true
$trigger.Subscription = @"
<QueryList>
  <Query Id="0" Path="Microsoft-Windows-WindowsUpdateClient/Operational">
    <Select Path="Microsoft-Windows-WindowsUpdateClient/Operational">
      *[System[Provider[@Name='Microsoft-Windows-WindowsUpdateClient'] and EventID=19]]
    </Select>
  </Query>
</QueryList>
"@

$action = New-ScheduledTaskAction -Execute "PowerShell.exe" `
    -Argument '-ExecutionPolicy Bypass -NoProfile -File "C:\path\to\remediation-runner.ps1"'
$principal = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount
$settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

Register-ScheduledTask -TaskName "FreshInstallSetup-Remediation" `
    -Action $action -Principal $principal -Settings $settings -Trigger $trigger `
    -Description "Re-apply debloating/privacy/UI settings after Windows Update" -Force
```

### Pattern 5: Two-Task Architecture for Toast + SYSTEM Execution
**What:** Toast notifications cannot be displayed from SYSTEM context. Use two scheduled tasks: (1) SYSTEM task for remediation logic, (2) user-context task for toast notification triggered by the remediation script writing a signal file.
**When to use:** When SYSTEM-context remediation needs to notify the user.
**Example approach:**
```powershell
# In SYSTEM remediation script: write results to a signal file
$signalPath = "$env:ProgramData\FreshInstallSetup\remediation-signal.json"
@{ Timestamp = (Get-Date).ToString("o"); Items = $remediatedItems } |
    ConvertTo-Json | Set-Content -Path $signalPath

# Separate user-context logon task checks for signal file and shows toast
# Registered alongside the main SYSTEM task
$toastTrigger = New-ScheduledTaskTrigger -AtLogOn
$toastAction = New-ScheduledTaskAction -Execute "PowerShell.exe" `
    -Argument '-ExecutionPolicy Bypass -NoProfile -File "C:\path\to\remediation-toast.ps1"'
$toastPrincipal = New-ScheduledTaskPrincipal -GroupId "BUILTIN\Users" -RunLevel Limited
Register-ScheduledTask -TaskName "FreshInstallSetup-RemediationToast" `
    -Action $toastAction -Principal $toastPrincipal -Trigger $toastTrigger `
    -Settings $settings -Description "Show toast after remediation" -Force
```

**Alternative (simpler):** Since the locked decision says "runs at next user logon", the SYSTEM task could itself be configured with a logon trigger. However, toast notifications still need user context. The simplest approach: register ONE task as SYSTEM with logon trigger, have it do all remediation, then spawn a short-lived PowerShell process in the user session for the toast. This can be done via `Invoke-Command -ComputerName $env:COMPUTERNAME` when WinRM is available, or by writing a signal file that a lightweight logon task reads.

**Recommendation:** Use the signal-file + user-context toast task pattern. It is the most reliable, does not require WinRM, and fails gracefully (worst case: remediation runs but no toast appears).

### Anti-Patterns to Avoid
- **Re-running entire modules:** The remediation module must NOT call `Invoke-Debloat`, `Invoke-Privacy`, or `Invoke-UITweaks`. Those modules do non-remediation work (OneDrive uninstall, dark mode, Explorer restart, etc.) that should not run on every update.
- **Duplicating registry key lists:** Define the check lists once in the remediation module. Reference the actual values from Phases 2/3/4, but do not import those modules.
- **Immediate execution on event fire:** The user explicitly wants logon-deferred execution, not immediate. Cumulative updates fire multiple Event ID 19 events during a single update session; running immediately would trigger multiple times.
- **Deleting scheduled tasks instead of disabling:** Phases 2/3 disable telemetry tasks. Remediation should re-disable, not delete.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Idempotent registry writes | Custom registry check+set | `Set-RegistryTweak` from `lib/registry.psm1` | Already handles path creation, type, skip-if-set, status output |
| Registry value comparison | Custom `Get-ItemProperty` wrapper | `Test-RegistryValue` from `lib/registry.psm1` | Already handles missing path/name gracefully |
| Toast notifications | Raw `[Windows.UI.Notifications.ToastNotification]` | `BurntToast` module | Handles AppId, XML building, sound, image; 3-line call vs 30+ lines |
| Scheduled task event triggers | `schtasks.exe /create /xml` | CIM class `MSFT_TaskEventTrigger` + `Register-ScheduledTask` | Pure PowerShell, programmatic, matches project patterns |
| Bloatware app list | Hardcoded array in remediation | Read `config/debloat.json` | Single source of truth; already maintained by Phase 2 |

**Key insight:** The remediation module's power comes from reusing existing infrastructure. Every registry key, service name, and app name already exists in the Phase 2/3/4 modules or their configs. Remediation is "check if something changed, re-apply if so" -- not "implement all changes from scratch."

## Common Pitfalls

### Pitfall 1: Toast Notifications from SYSTEM Context
**What goes wrong:** BurntToast (and all Windows toast APIs) cannot display notifications from the SYSTEM account. The toast is created but never shown because there is no interactive desktop session.
**Why it happens:** Toast notifications target the logged-in user's desktop session. SYSTEM runs in session 0, which has no desktop.
**How to avoid:** Use a two-task architecture: SYSTEM task does remediation and writes a signal file; a separate user-context logon task reads the signal and shows the toast.
**Warning signs:** Toast code works in dev (user context) but fails silently in production (SYSTEM context).

### Pitfall 2: Multiple Event ID 19 Fires Per Update Session
**What goes wrong:** A single cumulative update can fire Event ID 19 multiple times (once per package within the update). Without debounce, the remediation script runs multiple times per update.
**Why it happens:** Windows Update installs updates as multiple individual packages, each generating a success event.
**How to avoid:** Lockfile with 30-minute debounce (locked decision). Check lockfile timestamp before proceeding; skip if within window.
**Warning signs:** Log file shows multiple entries within minutes of each other.

### Pitfall 3: ContentDeliveryManager Keys Reverted by Design
**What goes wrong:** Windows cumulative updates intentionally reset `HKCU:\...\ContentDeliveryManager` values to defaults. This is confirmed by Microsoft support as "by design" behavior.
**Why it happens:** Microsoft views these as user preference defaults that should be restored to ensure the intended Windows experience after updates.
**How to avoid:** Remediation must re-check and re-set ALL ContentDeliveryManager values from `Suppress-Notifications` in debloat.psm1.
**Warning signs:** After update, Start menu shows recommendations, app suggestions reappear, silent installs resume.
**Source:** [Microsoft Q&A - Cumulative Update Changing ContentDeliveryManager](https://learn.microsoft.com/en-us/answers/questions/4081909/windows-11-cumulative-update-changing-registry-com)

### Pitfall 4: Classic Context Menu Registry Hack Fragility
**What goes wrong:** The `{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32` CLSID hack for classic context menu may stop working on future 24H2 updates. Multiple reports indicate Microsoft is actively deprecating this approach.
**Why it happens:** Microsoft is moving Windows 11 away from the classic context menu entirely.
**How to avoid:** Include it in remediation checks, but with a comment noting deprecation risk. If the key exists and is set to empty string but the classic menu does not work, there is nothing more to do (no alternative exists per locked decision: registry-only, no third-party tools).
**Warning signs:** Classic context menu stops working despite registry key being present.

### Pitfall 5: BurntToast Not Installed
**What goes wrong:** BurntToast is a PSGallery module, not built-in. On a fresh Windows install, it may not be present. The remediation task fires but toast fails.
**Why it happens:** Module must be installed from PSGallery via `Install-Module -Name BurntToast`.
**How to avoid:** The remediation module should install BurntToast during task registration (first run). The toast task script should check for BurntToast availability and skip silently if absent.
**Warning signs:** No toast shown after remediation despite signal file being written.

### Pitfall 6: E: Drive Absent on Some Runs
**What goes wrong:** Remediation log targets `E:\Backups\remediation.log` but E: drive may not be mounted (e.g., USB drive, or early boot).
**Why it happens:** E: drive is a secondary/data drive that may not always be available.
**How to avoid:** Check for E: drive first. Fallback to `$env:ProgramData\FreshInstallSetup\remediation.log`. Log to both if E: is available.
**Warning signs:** Remediation runs successfully but no log is written.

## Code Examples

### Event Trigger Registration (verified pattern)
```powershell
# Source: https://xplantefeve.io/posts/SchdTskOnEvent + Microsoft docs
# Verified working pattern for event-triggered scheduled task creation

function Register-RemediationTask {
    $taskName = "FreshInstallSetup-Remediation"

    # Check if already registered (idempotent)
    $existing = Get-ScheduledTask -TaskName $taskName -ErrorAction SilentlyContinue
    if ($null -ne $existing) {
        Write-Status -Status "SKIP" -Message "Register remediation task" -Detail "Already registered"
        return
    }

    # Event trigger: Windows Update success (Event ID 19)
    $triggerClass = Get-CimClass -ClassName MSFT_TaskEventTrigger `
        -Namespace Root/Microsoft/Windows/TaskScheduler
    $trigger = $triggerClass | New-CimInstance -ClientOnly
    $trigger.Enabled = $true
    $trigger.Subscription = @"
<QueryList>
  <Query Id="0" Path="Microsoft-Windows-WindowsUpdateClient/Operational">
    <Select Path="Microsoft-Windows-WindowsUpdateClient/Operational">
      *[System[Provider[@Name='Microsoft-Windows-WindowsUpdateClient'] and EventID=19]]
    </Select>
  </Query>
</QueryList>
"@

    # Determine script path relative to module location
    $setupRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
    $runnerScript = Join-Path $setupRoot "scripts\Invoke-Remediation-Runner.ps1"

    $action = New-ScheduledTaskAction -Execute "PowerShell.exe" `
        -Argument "-ExecutionPolicy Bypass -NoProfile -File `"$runnerScript`""

    $principal = New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\SYSTEM' -LogonType ServiceAccount
    $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries

    Register-ScheduledTask -TaskName $taskName -Action $action -Principal $principal `
        -Settings $settings -Trigger $trigger `
        -Description "Re-apply debloating/privacy/UI settings after Windows Update" -Force | Out-Null

    Write-Status -Status "DONE" -Message "Register remediation task" -Detail "Triggers on Windows Update Event ID 19"
}
```

### Lockfile Debounce Pattern
```powershell
function Test-RemediationDebounce {
    param([string]$LockfilePath, [int]$MinutesCooldown = 30)

    if (-not (Test-Path $LockfilePath)) { return $false }  # No lockfile = not debounced

    $lastRun = Get-Content $LockfilePath -Raw | ForEach-Object { [datetime]::Parse($_) }
    $elapsed = (Get-Date) - $lastRun
    return ($elapsed.TotalMinutes -lt $MinutesCooldown)
}

function Set-RemediationLockfile {
    param([string]$LockfilePath)
    $dir = Split-Path $LockfilePath -Parent
    if (-not (Test-Path $dir)) { New-Item -Path $dir -ItemType Directory -Force | Out-Null }
    (Get-Date).ToString("o") | Set-Content -Path $LockfilePath -Force
}
```

### Append-Only Log Pattern
```powershell
function Write-RemediationLog {
    param(
        [string]$LogPath,
        [string[]]$Remediated,
        [string[]]$Failed
    )

    $entry = @{
        timestamp   = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
        remediated  = $Remediated
        failed      = $Failed
        total_fixed = $Remediated.Count
        total_failed = $Failed.Count
    }

    $line = ($entry | ConvertTo-Json -Compress)
    Add-Content -Path $LogPath -Value $line -Encoding UTF8
}
```

### BurntToast Notification (user-context toast task)
```powershell
# Script run by user-context scheduled task at logon
$signalPath = "$env:ProgramData\FreshInstallSetup\remediation-signal.json"
if (-not (Test-Path $signalPath)) { exit 0 }

$signal = Get-Content $signalPath -Raw | ConvertFrom-Json
Remove-Item $signalPath -Force  # One-shot: consume and delete

# Check BurntToast availability
if (-not (Get-Module -ListAvailable -Name BurntToast)) { exit 0 }
Import-Module BurntToast

$count = $signal.Items.Count
New-BurntToastNotification `
    -Text "Windows Setup Remediation", "$count setting(s) were reverted by Windows Update and have been re-applied." `
    -AppLogo $null
```

## Known Revert Targets

Based on research of Phases 2/3/4 implementations and community reports, these are the specific settings Windows Update is known to revert:

### Category 1: Bloatware Reinstall
- **Source:** `config/debloat.json` remove list
- **What reverts:** Windows Update can reinstall deprovisioned AppX packages, especially Microsoft first-party apps (Copilot, Widgets/WebExperience, Teams, Clipchamp, Outlook, Gaming App)
- **Detection:** `Get-AppxPackage -Name $appName -AllUsers` returns non-null for a previously removed app
- **Fix:** Remove-AppxPackage + re-deprovision + ensure Deprovisioned registry key exists
- **Confidence:** HIGH -- [confirmed by Microsoft Q&A](https://learn.microsoft.com/en-us/answers/questions/4081909/windows-11-cumulative-update-changing-registry-com) and [community reports](https://www.thewindowsclub.com/stop-windows-10-installing-unwanted-apps)

### Category 2: Telemetry & Services Re-enable
- **Services to check:** DiagTrack, dmwappushservice, WerSvc (from privacy.psm1), SysMain (from gaming.psm1)
- **Registry keys to check:**
  - `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection\AllowTelemetry` = 1
  - `HKLM:\SOFTWARE\Policies\Microsoft\Windows\DataCollection\MaxTelemetryAllowed` = 1
- **Scheduled tasks to re-disable:** All 10 tasks from `Disable-TelemetryTasks` in privacy.psm1:
  - `\Microsoft\Windows\Customer Experience Improvement Program\Consolidator`
  - `\Microsoft\Windows\Customer Experience Improvement Program\UsbCeip`
  - `\Microsoft\Windows\Customer Experience Improvement Program\KernelCeipTask`
  - `\Microsoft\Windows\Feedback\Siuf\DmClient`
  - `\Microsoft\Windows\Feedback\Siuf\DmClientOnScenarioDownload`
  - `\Microsoft\XblGameSave\XblGameSaveTask`
  - `\Microsoft\Windows\DiskDiagnostic\Microsoft-Windows-DiskDiagnosticDataCollector`
  - `\Microsoft\Windows\Windows Error Reporting\QueueReporting`
  - `\Microsoft\Windows\Maps\MapsToastTask`
  - `\Microsoft\Windows\Maps\MapsUpdateTask`
- **Confidence:** HIGH -- DiagTrack re-enable after updates is [widely documented](https://windowsforum.com/threads/disable-windows-11-telemetry-diagtrack-for-privacy-and-a-quieter-pc.400259/); service re-enable is a [known Windows behavior](https://learn.microsoft.com/en-us/answers/questions/3877130/why-is-windows-enabling-services-that-i-have-disab)

### Category 3: ContentDeliveryManager / Notifications Reset
- **Registry path:** `HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager`
- **Keys to check (from debloat.psm1 Suppress-Notifications):**
  - ContentDeliveryAllowed = 0
  - OemPreInstalledAppsEnabled = 0
  - PreInstalledAppsEnabled = 0
  - PreInstalledAppsEverEnabled = 0
  - SilentInstalledAppsEnabled = 0
  - SoftLandingEnabled = 0
  - SystemPaneSuggestionsEnabled = 0
  - FeatureManagementEnabled = 0
  - SubscribedContent-310093Enabled = 0
  - SubscribedContent-314563Enabled = 0
  - SubscribedContent-338387Enabled = 0
  - SubscribedContent-338388Enabled = 0
  - SubscribedContent-338389Enabled = 0
  - SubscribedContent-338393Enabled = 0
  - SubscribedContent-346480Enabled = 0
  - SubscribedContent-346481Enabled = 0
  - SubscribedContent-353694Enabled = 0
  - SubscribedContent-353696Enabled = 0
  - SubscribedContent-353698Enabled = 0
  - SubscribedContent-310094Enabled = 0
- **Additional from debloat.psm1:**
  - `HKCU:\...\Explorer\Advanced\Start_IrisRecommendations` = 0
  - `HKCU:\...\UserProfileEngagement\ScoobeSystemSettingEnabled` = 0
- **Confidence:** HIGH -- [Microsoft confirmed](https://learn.microsoft.com/en-us/answers/questions/4081909/windows-11-cumulative-update-changing-registry-com) cumulative updates reset ContentDeliveryManager to defaults

### Category 4: Privacy Toggles Reset
- **Keys to check (from privacy.psm1 Set-PrivacyToggles):**
  - `HKLM:\...\AdvertisingInfo\DisabledByGroupPolicy` = 1
  - `HKLM:\...\System\EnableActivityFeed` = 0
  - `HKLM:\...\System\PublishUserActivities` = 0
  - `HKLM:\...\System\UploadUserActivities` = 0
  - `HKCU:\...\Privacy\TailoredExperiencesWithDiagnosticDataEnabled` = 0
  - `HKCU:\...\CloudContent\DisableTailoredExperiencesWithDiagnosticData` = 1
  - `HKCU:\...\location\Value` = "Deny" (REG_SZ)
- **Confidence:** MEDIUM -- HKLM policy keys are more durable; HKCU keys are more likely to be reset

### Category 5: UI Settings Reset
- **Keys to check (from ui-tweaks.psm1):**
  - `HKCU:\...\Explorer\Advanced\TaskbarDa` = 0 (Widgets button)
  - `HKCU:\...\Explorer\Advanced\TaskbarMn` = 0 (Chat button)
  - `HKCU:\...\Explorer\Advanced\ShowTaskViewButton` = 0
  - `HKCU:\...\Search\SearchboxTaskbarMode` = 1
  - Classic context menu CLSID key (check if InprocServer32 default value is empty string)
  - `HKLM:\...\Explorer\HideRecommendedSection` = 1
  - `HKLM:\...\Start\HideRecommendedSection` = 1
  - `HKLM:\...\Education\IsEducationEnvironment` = 1
- **Copilot policy (from debloat.psm1):**
  - `HKLM:\...\WindowsCopilot\TurnOffWindowsCopilot` = 1
  - `HKCU:\...\WindowsCopilot\TurnOffWindowsCopilot` = 1
- **Widgets policy (from debloat.psm1):**
  - `HKLM:\...\Dsh\AllowNewsAndInterests` = 0
- **Confidence:** MEDIUM-HIGH -- HKCU Explorer\Advanced keys are frequently reported as reverted after feature updates; HKLM policy keys are more durable

### NOT Remediated (intentionally excluded)
- **OneDrive removal** -- OneDrive is uninstalled, not just registry-disabled. Windows Update does not reinstall OneDrive.
- **Edge policies** -- HKLM Edge policies are not reverted by cumulative updates (they use the same mechanism as GPO).
- **Dark mode** -- Not reverted by cumulative updates.
- **Explorer defaults** (file extensions, hidden files, LaunchTo, CompactMode, FolderType) -- Not typically reverted by cumulative updates.
- **Delivery Optimization** -- HKLM policy key; not reverted.
- **Gaming tweaks** (VBS, power plan, registry) -- HKLM keys; not reverted by cumulative updates.
- **E: Drive registrations** -- PATH entries, Defender exclusions, startup entries; not reverted.

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| Task Scheduler GUI | `Register-ScheduledTask` + CIM | PowerShell 4.0+ | Event triggers require CIM, not supported by `New-ScheduledTaskTrigger` |
| `schtasks.exe /create` XML | CIM class approach | PowerShell 4.0+ | Programmatic, easier to maintain in code |
| Group Policy enforcement | Registry + scheduled remediation | N/A (Home/Pro) | Group Policy not available on Home edition; registry remediation is the practical approach |
| BurntToast in same process | Signal file + user-context task | Always | SYSTEM context cannot display toasts |

## Design Decisions (Claude's Discretion Recommendations)

### Lockfile Path and Format
**Recommendation:** `$env:ProgramData\FreshInstallSetup\remediation.lock`
- ProgramData is writable by SYSTEM, survives user profile changes
- Format: ISO 8601 timestamp string (single line)
- Allows simple `[datetime]::Parse()` + comparison

### Log Entry Format
**Recommendation:** JSON Lines (one JSON object per line)
- Machine-parseable, human-readable with `Get-Content | ConvertFrom-Json`
- Each line: `{"timestamp":"2026-02-24 14:30:00","remediated":["DiagTrack","SilentInstalledAppsEnabled"],"failed":[],"total_fixed":2,"total_failed":0}`
- Append-only via `Add-Content`

### Log Fallback Path
**Recommendation:** Primary: `E:\Backups\remediation.log`. Fallback: `$env:ProgramData\FreshInstallSetup\remediation.log`. Write to fallback always; additionally write to E: if available.

### Module Order in modules.json
**Recommendation:** Order 80 (already configured in the stub entry in modules.json). This is highest/last, after gaming (60). Correct as-is.

### Toast Implementation
**Recommendation:** BurntToast module
- Install via `Install-Module BurntToast -Force -Scope AllUsers` during task registration
- Two-task pattern: SYSTEM task writes signal file, user-context logon task reads and toasts
- Graceful degradation: if BurntToast not available, skip toast silently (remediation still works)

### Runner Script Architecture
**Recommendation:** The scheduled task should execute a small runner script (`scripts/Invoke-Remediation-Runner.ps1`) rather than directly importing remediation.psm1. Reason: the task needs to import both common.psm1 and registry.psm1 (normally done by the orchestrator). The runner script handles imports and calls the remediation function.

## Open Questions

1. **Xbox services in remediation scope?**
   - What we know: gaming.psm1 disables SysMain, XblAuthManager, XblGameSave, XboxGipSvc, XboxNetApiSvc. These are gaming-related, not telemetry.
   - What's unclear: Whether Windows Update re-enables Xbox services specifically.
   - Recommendation: Include SysMain (likely re-enabled) and skip Xbox services (less likely to be re-enabled by cumulative updates, and re-enabling them is actually needed if the user starts using Xbox controllers).

2. **Bing search disable durability**
   - What we know: debloat.psm1 sets `HKLM:\...\Explorer\DisableSearchBoxSuggestions` and `HKCU:\...\Search\BingSearchEnabled`. Both are registry-based.
   - What's unclear: Whether cumulative updates reset these specific keys.
   - Recommendation: Include in remediation check. Low cost to verify, high value if reverted.

## Sources

### Primary (HIGH confidence)
- [Microsoft Q&A - ContentDeliveryManager revert confirmed](https://learn.microsoft.com/en-us/answers/questions/4081909/windows-11-cumulative-update-changing-registry-com) - Confirms cumulative updates reset CDM keys by design
- [Microsoft Learn - Register-ScheduledTask](https://learn.microsoft.com/en-us/powershell/module/scheduledtasks/register-scheduledtask) - Official cmdlet documentation
- [Microsoft Learn - New-ScheduledTaskTrigger](https://learn.microsoft.com/en-us/powershell/module/scheduledtasks/new-scheduledtasktrigger) - Confirms no event trigger parameter
- [Building XP - Event-triggered tasks via CIM](https://xplantefeve.io/posts/SchdTskOnEvent) - Verified CIM pattern for MSFT_TaskEventTrigger
- [GitHub - BurntToast](https://github.com/Windos/BurntToast) - Official module repository
- [BurntToast SYSTEM issue #35](https://github.com/Windos/BurntToast/issues/35) - Confirms SYSTEM limitation and workarounds

### Secondary (MEDIUM confidence)
- [Microsoft Q&A - Services re-enabling](https://learn.microsoft.com/en-us/answers/questions/3877130/why-is-windows-enabling-services-that-i-have-disab) - Confirms Windows re-enables disabled services after updates
- [Windows Forum - DiagTrack disable guide](https://windowsforum.com/threads/disable-windows-11-telemetry-diagtrack-for-privacy-and-a-quieter-pc.400259/) - Community documentation of DiagTrack re-enable after updates
- [ChrisTitusTech/winutil Issue #3645](https://github.com/ChrisTitusTech/winutil/issues/3645) - Telemetry disable not persisting after cumulative updates

### Tertiary (LOW confidence)
- Context menu deprecation reports from elevenforum.com - Multiple user reports but no official Microsoft statement confirming permanent deprecation

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH - All tools are built-in PowerShell or existing project infrastructure (Set-RegistryTweak, Test-RegistryValue). BurntToast is the only external dependency.
- Architecture: HIGH - CIM event trigger pattern is well-documented and verified. Two-task toast pattern is standard. Module structure follows established project conventions.
- Pitfalls: HIGH - ContentDeliveryManager revert is confirmed by Microsoft. SYSTEM toast limitation is documented in BurntToast repo. Event debounce is a known pattern.
- Revert targets: MEDIUM-HIGH - ContentDeliveryManager and DiagTrack are confirmed; specific HKCU key reverts are based on community reports, not Microsoft documentation.

**Research date:** 2026-02-24
**Valid until:** 2026-03-24 (stable domain; Windows Update behavior is consistent across cumulative updates)
