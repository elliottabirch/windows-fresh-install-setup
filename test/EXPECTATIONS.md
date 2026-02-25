# Test VM Expected Behavior

Expected DONE/SKIP outcomes for each module when run on a Hyper-V test VM. Compare validation results against these expectations to distinguish real failures from expected SKIPs due to VM limitations.

## VM Environment

- Fresh Windows 11 24H2 install
- Local admin account (no Microsoft account)
- Default Switch network (NAT internet access)
- No E: drive
- No physical GPU (virtual display adapter)
- No peripherals (no Logitech, SteelSeries, Azeron hardware)

## Module Expectations

### config-backup (order 5)

| Action | Expected | Reason |
|--------|----------|--------|
| Registry backup | DONE | Works on any Windows install, creates .reg files in backups/Registry/ |
| AppData restore | SKIP | No E:\Backups directory on VM |
| Checklist trigger | SKIP | Interactive, answer 'n' to skip or let it display |

### debloat (order 10)

| Action | Expected | Reason |
|--------|----------|--------|
| AppX removal | DONE | Fresh install has bloatware to remove |
| Copilot/Widgets/Cortana disable | DONE | Registry/policy changes work on VM |
| OneDrive removal | DONE | OneDrive present on fresh install |
| Store auto-update disable | DONE | Registry policy |
| Content delivery suppression | DONE | Registry values |

### privacy (order 20)

| Action | Expected | Reason |
|--------|----------|--------|
| Telemetry/tracking disable | DONE | All registry/policy changes |
| Service disables (DiagTrack, dmwappush, WerSvc) | DONE | Services exist on fresh install |
| Scheduled task disables | DONE | Tasks exist on fresh install |
| Spotlight/Delivery Optimization | DONE | Registry values |

### ui-tweaks (order 30)

| Action | Expected | Reason |
|--------|----------|--------|
| Explorer defaults (This PC, extensions, hidden files) | DONE | Registry values |
| Nav pane cleanup (Gallery, Home removal) | DONE | CLSID registry entries |
| Start menu customization | DONE | Registry/policy |
| Taskbar settings (never combine, Task View remove) | DONE | Registry values |
| Edge policies | DONE | HKLM policy registry |
| Dark mode | DONE | Registry values |
| Taskbar pin removal | DONE/SKIP | May require Explorer restart; COM taskbar namespace may not work in elevated session |

### install (order 40)

| Action | Expected | Reason |
|--------|----------|--------|
| WinGet bootstrap | DONE | VM has internet via Default Switch |
| Package install | DONE (slow) | WinGet downloads and installs all packages; expect 15-30 min on VM |

Some packages may fail if they require GPU or specific hardware. Most will succeed.

### edrive (order 50)

| Action | Expected | Reason |
|--------|----------|--------|
| All actions (PATH, shortcuts, startup, Defender, uninstall) | SKIP | E:\Utilities base_path does not exist on VM |

The module checks `Test-Path` per-app and SKIPs each individually. Expected output shows all items as SKIP with "executable not found" or similar message. This is the correct behavior and validates graceful degradation.

### gaming (order 60)

| Action | Expected | Reason |
|--------|----------|--------|
| VBS/HVCI disable | DONE | Registry changes apply (though VM doesn't have real VBS) |
| Power plan (High Performance) | DONE | High Performance plan exists on VM |
| Game Mode | DONE | Registry value |
| Service disables (SysMain) | DONE | SysMain exists on VM |
| Registry tweaks (SystemResponsiveness, Win32PrioritySeparation, HAGS, MPO) | DONE | Registry values |
| NVIDIA DRS backup | SKIP | No NVIDIA driver/DRS directory on VM |
| Checklist trigger | SKIP | Interactive checklists |

### remediation (order 80)

| Action | Expected | Reason |
|--------|----------|--------|
| Scheduled task registration | DONE | Both FreshInstallSetup-Remediation and FreshInstallSetup-RemediationToast tasks created |
| Runner script copy | DONE | Copies run-remediation.ps1 to ProgramData |
| Signal file directory | DONE | Creates ProgramData\FreshInstallSetup\ |

The event trigger (Event ID 19) cannot be naturally tested without a real Windows Update. See Remediation Trigger Test below.

## Remediation Trigger Test

The remediation scheduled task monitors Windows Update Event ID 19, which cannot be simulated by user code. Use manual trigger instead:

```powershell
# Trigger the remediation task directly
Start-ScheduledTask -TaskName "FreshInstallSetup-Remediation"

# Wait a moment, then check the log
Start-Sleep -Seconds 5
Get-Content "$env:ProgramData\FreshInstallSetup\remediation.log" -Tail 5
```

To re-run after a previous trigger, delete the lockfile first:

```powershell
Remove-Item "$env:ProgramData\FreshInstallSetup\remediation.lock" -ErrorAction SilentlyContinue
Start-ScheduledTask -TaskName "FreshInstallSetup-Remediation"
```

The WindowsUpdateClient ETW provider is system-internal and cannot be written to by user code, so Event ID 19 simulation is not possible.

## Validation Interpretation

How to read validation results against these expectations:

| Result | Expected | Interpretation |
|--------|----------|----------------|
| PASS | DONE | Correct -- action was applied successfully |
| FAIL | DONE | Investigate -- real regression or module bug |
| SKIP | SKIP | Correct -- VM limitation, expected behavior |
| FAIL | SKIP | Module bug -- not handling missing E: drive or hardware gracefully |

When all DONE-expected actions show PASS and all SKIP-expected actions show SKIP, the module is working correctly on the VM.
