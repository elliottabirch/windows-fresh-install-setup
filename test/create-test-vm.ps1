#Requires -RunAsAdministrator
#Requires -Modules Hyper-V
<#
.SYNOPSIS
    Creates a Gen2 Hyper-V VM configured for testing the fresh-install setup scripts.

.DESCRIPTION
    Provisions a Generation 2 Hyper-V virtual machine with TPM, Secure Boot, and a
    Windows 11 24H2 ISO attached. The VM is ready for manual Windows installation
    followed by automated setup validation.

.PARAMETER IsoPath
    Path to a Windows 11 24H2 ISO file. Required.

.PARAMETER VMName
    Name for the Hyper-V VM. Default: "FreshInstallTest"

.PARAMETER MemoryBytes
    Startup memory in bytes. Default: 4GB

.PARAMETER DiskSizeBytes
    Virtual hard disk size in bytes. Default: 60GB

.PARAMETER SwitchName
    Hyper-V virtual switch name. Default: "Default Switch"

.PARAMETER ProcessorCount
    Number of virtual processors. Default: 4

.PARAMETER Force
    Remove existing VM with the same name before creating.

.EXAMPLE
    .\create-test-vm.ps1 -IsoPath "C:\ISOs\Win11_24H2.iso"

.EXAMPLE
    .\create-test-vm.ps1 -IsoPath "C:\ISOs\Win11_24H2.iso" -VMName "SetupTest" -Force
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path $_ -PathType Leaf })]
    [string]$IsoPath,

    [string]$VMName = "FreshInstallTest",

    [long]$MemoryBytes = 4GB,

    [long]$DiskSizeBytes = 60GB,

    [string]$SwitchName = "Default Switch",

    [int]$ProcessorCount = 4,

    [switch]$Force
)

$ErrorActionPreference = "Stop"

# --- Pre-flight checks ---

# Verify Hyper-V is available
if (-not (Get-Command Get-VM -ErrorAction SilentlyContinue)) {
    Write-Error "Hyper-V module not available. Enable Hyper-V in Windows Features."
    return
}

# Verify the virtual switch exists
$switch = Get-VMSwitch -Name $SwitchName -ErrorAction SilentlyContinue
if (-not $switch) {
    $available = (Get-VMSwitch | ForEach-Object { $_.Name }) -join ", "
    Write-Error "Virtual switch '$SwitchName' not found. Available switches: $available"
    return
}

# Handle existing VM
$existingVM = Get-VM -Name $VMName -ErrorAction SilentlyContinue
if ($existingVM) {
    if ($Force) {
        Write-Host "[INFO] Removing existing VM '$VMName'..." -ForegroundColor Cyan
        if ($existingVM.State -ne "Off") {
            Stop-VM -Name $VMName -Force -TurnOff
        }
        # Remove associated VHD files
        $vhds = Get-VMHardDiskDrive -VMName $VMName | ForEach-Object { $_.Path }
        Remove-VM -Name $VMName -Force
        foreach ($vhd in $vhds) {
            if (Test-Path $vhd) {
                Remove-Item -Path $vhd -Force
                Write-Host "[INFO] Removed VHD: $vhd" -ForegroundColor DarkGray
            }
        }
    }
    else {
        Write-Error "VM '$VMName' already exists. Use -Force to remove and recreate."
        return
    }
}

# --- Create VM ---

$vhdDir = Join-Path $env:PUBLIC "Documents\Hyper-V\Virtual Hard Disks"
if (-not (Test-Path $vhdDir)) {
    New-Item -Path $vhdDir -ItemType Directory -Force | Out-Null
}
$vhdPath = Join-Path $vhdDir "$VMName.vhdx"

Write-Host ""
Write-Host "=== Creating Hyper-V Test VM ===" -ForegroundColor White
Write-Host ""

# Create Gen2 VM
Write-Host "[1/7] Creating Gen2 VM '$VMName'..." -ForegroundColor Cyan
$vm = New-VM -Name $VMName `
    -Generation 2 `
    -MemoryStartupBytes $MemoryBytes `
    -NewVHDPath $vhdPath `
    -NewVHDSizeBytes $DiskSizeBytes `
    -SwitchName $SwitchName

# Set processor count
Write-Host "[2/7] Setting $ProcessorCount virtual processors..." -ForegroundColor Cyan
Set-VMProcessor -VMName $VMName -Count $ProcessorCount

# Enable TPM (required for Win11)
Write-Host "[3/7] Enabling TPM via Key Protector..." -ForegroundColor Cyan
$guardian = Get-HgsGuardian -Name "UntrustedGuardian" -ErrorAction SilentlyContinue
if (-not $guardian) {
    $guardian = New-HgsGuardian -Name "UntrustedGuardian" -GenerateCertificates
}
$keyProtector = New-HgsKeyProtector -Owner $guardian -AllowUntrustedRoot
Set-VMKeyProtector -VMName $VMName -KeyProtector $keyProtector.RawData
Enable-VMTPM -VMName $VMName

# Configure Secure Boot (Microsoft Windows template)
Write-Host "[4/7] Configuring Secure Boot..." -ForegroundColor Cyan
Set-VMFirmware -VMName $VMName -SecureBootTemplate "MicrosoftWindows"

# Enable Guest Service Interface (required for PowerShell Direct file copy)
Write-Host "[5/7] Enabling Guest Service Interface..." -ForegroundColor Cyan
Enable-VMIntegrationService -VMName $VMName -Name "Guest Service Interface"

# Attach ISO and set as first boot device
Write-Host "[6/7] Attaching ISO and setting boot order..." -ForegroundColor Cyan
$dvd = Add-VMDvdDrive -VMName $VMName -Path $IsoPath -Passthru
$bootDvd = Get-VMDvdDrive -VMName $VMName
$bootHdd = Get-VMHardDiskDrive -VMName $VMName
Set-VMFirmware -VMName $VMName -BootOrder $bootDvd, $bootHdd

# Enable checkpoints (standard, not production)
Write-Host "[7/7] Configuring checkpoints..." -ForegroundColor Cyan
Set-VM -VMName $VMName -CheckpointType Standard

Write-Host ""
Write-Host "=== VM Created Successfully ===" -ForegroundColor Green
Write-Host ""
Write-Host "  VM Name:      $VMName" -ForegroundColor White
Write-Host "  Generation:   2" -ForegroundColor White
Write-Host "  Memory:       $($MemoryBytes / 1GB) GB" -ForegroundColor White
Write-Host "  Disk:         $($DiskSizeBytes / 1GB) GB ($vhdPath)" -ForegroundColor White
Write-Host "  Processors:   $ProcessorCount" -ForegroundColor White
Write-Host "  TPM:          Enabled" -ForegroundColor White
Write-Host "  Secure Boot:  Enabled (MicrosoftWindows)" -ForegroundColor White
Write-Host "  ISO:          $IsoPath" -ForegroundColor White
Write-Host "  Switch:       $SwitchName" -ForegroundColor White
Write-Host ""
Write-Host "--- Next Steps ---" -ForegroundColor Yellow
Write-Host ""
Write-Host "  1. Start-VM -Name '$VMName'" -ForegroundColor Gray
Write-Host "  2. vmconnect localhost '$VMName'" -ForegroundColor Gray
Write-Host "  3. Install Windows 11 (local admin account)" -ForegroundColor Gray
Write-Host "     Tip: At OOBE, press Shift+F10 -> 'OOBE\BYPASSNRO' to skip Microsoft account" -ForegroundColor Gray
Write-Host "  4. After OOBE completes:" -ForegroundColor Gray
Write-Host "     Checkpoint-VM -Name '$VMName' -SnapshotName 'fresh-install'" -ForegroundColor Gray
Write-Host ""
