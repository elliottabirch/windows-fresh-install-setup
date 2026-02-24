# Hyper-V Test VM Infrastructure

Test the fresh-install setup scripts in an isolated Hyper-V VM before running on real hardware.

## Prerequisites

- Windows 10/11 Pro or Enterprise (Hyper-V required)
- Hyper-V enabled: `Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V -All`
- Windows 11 24H2 ISO ([download from Microsoft](https://www.microsoft.com/software-download/windows11))
- PowerShell running as Administrator

## Quick Start

### 1. Create the VM

```powershell
.\test\create-test-vm.ps1 -IsoPath "C:\ISOs\Win11_24H2_English_x64.iso"
```

### 2. Install Windows

```powershell
Start-VM -Name "FreshInstallTest"
vmconnect localhost "FreshInstallTest"
```

During OOBE:
- Select language/region
- At the Microsoft account screen, press **Shift+F10** to open a command prompt
- Type `OOBE\BYPASSNRO` and press Enter (the VM will reboot)
- After reboot, select **"I don't have internet"** then **"Continue with limited setup"**
- Create a local admin account (e.g., `Admin` / `password`)

### 3. Take a fresh-install checkpoint

```powershell
Checkpoint-VM -Name "FreshInstallTest" -SnapshotName "fresh-install"
```

### 4. Deploy and run setup

```powershell
$cred = Get-Credential   # VM's local admin credentials
.\test\deploy-to-vm.ps1 -Credential $cred -Snapshot
```

run from host:
```powershell
  Invoke-Command -VMName "FreshInstallTest" -Credential $cred -ScriptBlock {
      Set-ExecutionPolicy Bypass -Scope Process -Force
      cd C:\FreshInstallSetup
      .\setup.ps1
  }
```
OR IF THAT DOESTN WORK TRY

Then connect to the VM and run setup:

```powershell
vmconnect localhost "FreshInstallTest"
# Inside VM:
cd C:\FreshInstallSetup
.\setup.ps1
# Select option 0 (Run All)
```

### 5. Validate

```powershell

      .\test\run-validation.ps1 -Credential $cred -Detailed


```

### 6. Save post-setup state

```powershell
Checkpoint-VM -Name "FreshInstallTest" -SnapshotName "post-setup"
```

## Snapshot Strategy

| Checkpoint | When | Purpose |
|------------|------|---------|
| `fresh-install` | After OOBE, before any scripts | Clean baseline; revert here to re-test from scratch |
| `pre-setup` | After repo deployed (auto with `-Snapshot`) | Quick revert without re-copying files |
| `post-setup` | After setup.ps1 completes | Reference state; idempotency testing baseline |

## Idempotency Testing

```powershell
# Restore to post-setup state
Restore-VMCheckpoint -Name "post-setup" -VMName "FreshInstallTest" -Confirm:$false
Start-VM -Name "FreshInstallTest"

# Run setup again inside VM -- expect all SKIPs
vmconnect localhost "FreshInstallTest"
# Inside VM: .\setup.ps1 (option 0)

# Validate -- all checks should still PASS
.\test\run-validation.ps1 -Credential $cred -IdempotencyCheck
```

## Scripts Reference

| Script | Runs on | Purpose |
|--------|---------|---------|
| `create-test-vm.ps1` | Host | Creates Gen2 Hyper-V VM with TPM, Secure Boot, ISO |
| `deploy-to-vm.ps1` | Host | Copies repo into VM via PowerShell Direct |
| `validate-setup.ps1` | VM (or via `run-validation.ps1`) | Data-driven PASS/FAIL validation of all phases |
| `run-validation.ps1` | Host | Runs validation inside VM via PowerShell Direct |

### validate-setup.ps1 Options

```powershell
# Validate specific phase
.\validate-setup.ps1 -Phase Debloat

# Show details for all checks (not just failures)
.\validate-setup.ps1 -Detailed

# Validate all phases with idempotency header
.\validate-setup.ps1 -IdempotencyCheck
```

## Troubleshooting

### TPM errors during VM creation

> `New-HgsGuardian: The operation is not valid...`

Ensure Hyper-V Host Guardian Service features are available. On Windows Pro without HGS, the script uses `-AllowUntrustedRoot` which should work. If it doesn't:

```powershell
# Check if guardian already exists
Get-HgsGuardian
# If "UntrustedGuardian" exists but is corrupted, remove and retry
Remove-HgsGuardian -Name "UntrustedGuardian"
```

### PowerShell Direct connection failures

> `Invoke-Command: The credential is invalid.`

- Ensure the VM has completed OOBE (past the desktop)
- Use the exact local account credentials (not Microsoft account)
- The VM must be running (not paused or in checkpoint state)
- PowerShell Remoting is enabled by default on Windows; if disabled:
  ```powershell
  # Inside the VM:
  Enable-PSRemoting -Force
  ```

### "Default Switch" not found

The Default Switch is created automatically when Hyper-V is enabled. If missing:

```powershell
# List available switches
Get-VMSwitch

# Use a specific switch
.\test\create-test-vm.ps1 -IsoPath "..." -SwitchName "YourSwitchName"
```

The Default Switch provides NAT internet access, which is needed for WinGet operations during setup.

### Validation shows WARN for keep-list apps

Some keep-list apps (e.g., `Microsoft.VCLibs.140.00`) may not be pre-installed on every Windows 11 image. WARN for keep-list apps means the app wasn't found but wasn't removed by the script either -- this is acceptable.

### OOBE\BYPASSNRO not working

If the command doesn't work or the option doesn't appear:
1. Ensure the VM has no network connectivity during OOBE (disconnect the virtual switch temporarily)
2. Alternative: At OOBE network screen, press **Shift+F10**, then type:
   ```cmd
   reg add HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\OOBE /v BypassNRO /t REG_DWORD /d 1 /f
   shutdown /r /t 0
   ```
