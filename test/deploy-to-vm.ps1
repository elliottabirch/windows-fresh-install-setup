#Requires -RunAsAdministrator
#Requires -Modules Hyper-V
<#
.SYNOPSIS
    Deploys the setup repo into a Hyper-V VM via PowerShell Direct.

.DESCRIPTION
    Copies the repository contents (excluding .git/, .planning/, logs/, .claude/)
    into the target VM using Copy-Item -ToSession over VMBus. Optionally takes a
    pre-setup checkpoint and launches setup.ps1 inside the VM.

.PARAMETER VMName
    Name of the target Hyper-V VM. Default: "FreshInstallTest"

.PARAMETER Credential
    PSCredential for the VM's local admin account. If not provided, prompts interactively.

.PARAMETER DestinationPath
    Path inside the VM where the repo will be copied. Default: "C:\FreshInstallSetup"

.PARAMETER RunSetup
    After copying, launch setup.ps1 inside the VM.

.PARAMETER Snapshot
    Take a "pre-setup" checkpoint before running setup.ps1.

.EXAMPLE
    $cred = Get-Credential
    .\deploy-to-vm.ps1 -Credential $cred -Snapshot

.EXAMPLE
    .\deploy-to-vm.ps1 -VMName "SetupTest" -Credential $cred -RunSetup
#>
[CmdletBinding()]
param(
    [string]$VMName = "FreshInstallTest",

    [PSCredential]$Credential,

    [string]$DestinationPath = "C:\FreshInstallSetup",

    [switch]$RunSetup,

    [switch]$Snapshot
)

$ErrorActionPreference = "Stop"

# --- Pre-flight checks ---

$vm = Get-VM -Name $VMName -ErrorAction SilentlyContinue
if (-not $vm) {
    Write-Error "VM '$VMName' not found. Run create-test-vm.ps1 first."
    return
}

if ($vm.State -ne "Running") {
    Write-Error "VM '$VMName' is not running (state: $($vm.State)). Start it with: Start-VM -Name '$VMName'"
    return
}

# Prompt for credentials if not provided
if (-not $Credential) {
    Write-Host "Enter credentials for the VM's local admin account:" -ForegroundColor Yellow
    $Credential = Get-Credential -Message "VM local admin credentials"
}

# Test connectivity via PowerShell Direct
Write-Host "[INFO] Testing PowerShell Direct connection..." -ForegroundColor Cyan
try {
    Invoke-Command -VMName $VMName -Credential $Credential -ScriptBlock { $env:COMPUTERNAME } -ErrorAction Stop | Out-Null
}
catch {
    Write-Error "PowerShell Direct connection failed. Ensure: (1) VM is past OOBE, (2) credentials are correct, (3) PowerShell Remoting is enabled in guest."
    return
}

# --- Determine repo root ---

$repoRoot = Split-Path -Parent $PSScriptRoot

# Directories and files to exclude from copy
$excludeDirs = @(".git", ".planning", "logs", ".claude")

Write-Host ""
Write-Host "=== Deploying to VM ===" -ForegroundColor White
Write-Host ""
Write-Host "  Source:      $repoRoot" -ForegroundColor Gray
Write-Host "  Destination: ${VMName}:${DestinationPath}" -ForegroundColor Gray
Write-Host ""

# --- Create destination directory in VM ---

Write-Host "[1/3] Preparing destination directory..." -ForegroundColor Cyan
Invoke-Command -VMName $VMName -Credential $Credential -ScriptBlock {
    param($dest)
    if (Test-Path $dest) {
        Remove-Item -Path $dest -Recurse -Force
    }
    New-Item -Path $dest -ItemType Directory -Force | Out-Null
} -ArgumentList $DestinationPath

# --- Copy repo files into VM ---

Write-Host "[2/3] Copying repo files via PowerShell Direct..." -ForegroundColor Cyan

$session = New-PSSession -VMName $VMName -Credential $Credential

try {
    # Get all top-level items, filtering out excluded directories
    $items = Get-ChildItem -Path $repoRoot -Force | Where-Object {
        $_.Name -notin $excludeDirs
    }

    $fileCount = 0
    foreach ($item in $items) {
        $targetPath = Join-Path $DestinationPath $item.Name

        if ($item.PSIsContainer) {
            # Create directory structure in VM first
            Invoke-Command -Session $session -ScriptBlock {
                param($dir)
                New-Item -Path $dir -ItemType Directory -Force | Out-Null
            } -ArgumentList $targetPath

            # Copy directory contents recursively
            $children = Get-ChildItem -Path $item.FullName -Recurse -File
            foreach ($child in $children) {
                $relativePath = $child.FullName.Substring($item.FullName.Length)
                $childTarget = Join-Path $targetPath $relativePath
                $childDir = Split-Path -Parent $childTarget

                # Ensure parent directory exists in VM
                Invoke-Command -Session $session -ScriptBlock {
                    param($dir)
                    if (-not (Test-Path $dir)) {
                        New-Item -Path $dir -ItemType Directory -Force | Out-Null
                    }
                } -ArgumentList $childDir

                Copy-Item -Path $child.FullName -Destination $childTarget -ToSession $session -Force
                $fileCount++
            }
        }
        else {
            Copy-Item -Path $item.FullName -Destination $targetPath -ToSession $session -Force
            $fileCount++
        }
    }

    Write-Host "         Copied $fileCount files" -ForegroundColor DarkGray
}
finally {
    Remove-PSSession -Session $session
}

# --- Verify deployment ---

Write-Host "[3/3] Verifying deployment..." -ForegroundColor Cyan
$verification = Invoke-Command -VMName $VMName -Credential $Credential -ScriptBlock {
    param($dest)
    @{
        SetupExists   = Test-Path (Join-Path $dest "setup.ps1")
        ConfigExists  = Test-Path (Join-Path $dest "config\modules.json")
        ModulesExist  = Test-Path (Join-Path $dest "modules\debloat.psm1")
        ValidateExists = Test-Path (Join-Path $dest "test\validate-setup.ps1")
    }
} -ArgumentList $DestinationPath

$allGood = $true
foreach ($check in $verification.GetEnumerator()) {
    $status = if ($check.Value) { "PASS" } else { "FAIL"; $allGood = $false }
    $color = if ($check.Value) { "Green" } else { "Red" }
    Write-Host "  [$status] $($check.Key)" -ForegroundColor $color
}

if (-not $allGood) {
    Write-Error "Deployment verification failed. Check the output above."
    return
}

Write-Host ""
Write-Host "[DONE] Repo deployed to ${VMName}:${DestinationPath}" -ForegroundColor Green

# --- Optional: Snapshot ---

if ($Snapshot) {
    Write-Host ""
    Write-Host "[INFO] Taking 'pre-setup' checkpoint..." -ForegroundColor Cyan
    Checkpoint-VM -Name $VMName -SnapshotName "pre-setup"
    Write-Host "[DONE] Checkpoint 'pre-setup' created" -ForegroundColor Green
}

# --- Optional: Run setup ---

if ($RunSetup) {
    Write-Host ""
    Write-Host "[INFO] Launching setup.ps1 inside VM..." -ForegroundColor Cyan
    Write-Host "       Connect to the VM console to interact with the setup menu:" -ForegroundColor DarkGray
    Write-Host "       vmconnect localhost '$VMName'" -ForegroundColor DarkGray
    Write-Host ""

    Invoke-Command -VMName $VMName -Credential $Credential -ScriptBlock {
        param($dest)
        Set-ExecutionPolicy Bypass -Scope Process -Force
        Set-Location $dest
        & "$dest\setup.ps1"
    } -ArgumentList $DestinationPath
}
else {
    Write-Host ""
    Write-Host "--- Next Steps ---" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  1. Connect to VM:  vmconnect localhost '$VMName'" -ForegroundColor Gray
    Write-Host "  2. In VM:          cd $DestinationPath" -ForegroundColor Gray
    Write-Host "  3. In VM:          .\setup.ps1" -ForegroundColor Gray
    Write-Host "  4. After setup:    .\test\run-validation.ps1 -Credential `$cred" -ForegroundColor Gray
    Write-Host ""
}
