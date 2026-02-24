#Requires -RunAsAdministrator
#Requires -Modules Hyper-V
<#
.SYNOPSIS
    Runs validate-setup.ps1 inside a Hyper-V VM via PowerShell Direct and displays results on the host.

.DESCRIPTION
    Thin wrapper that copies validate-setup.ps1 into the VM (if not already deployed),
    executes it via Invoke-Command -VMName, and streams results back to the host console.

.PARAMETER VMName
    Name of the target Hyper-V VM. Default: "FreshInstallTest"

.PARAMETER Credential
    PSCredential for the VM's local admin account. If not provided, prompts interactively.

.PARAMETER DestinationPath
    Path inside the VM where the repo was deployed. Default: "C:\FreshInstallSetup"

.PARAMETER Phase
    Which phase(s) to validate. Default: All

.PARAMETER Detailed
    Show details for passing checks.

.PARAMETER IdempotencyCheck
    Pass -IdempotencyCheck flag to the validation script.

.EXAMPLE
    $cred = Get-Credential
    .\run-validation.ps1 -Credential $cred

.EXAMPLE
    .\run-validation.ps1 -Credential $cred -Phase Debloat -Detailed

.EXAMPLE
    .\run-validation.ps1 -Credential $cred -IdempotencyCheck
#>
[CmdletBinding()]
param(
    [string]$VMName = "FreshInstallTest",

    [PSCredential]$Credential,

    [string]$DestinationPath = "C:\FreshInstallSetup",

    [ValidateSet("All", "Framework", "Debloat", "Privacy", "UITweaks")]
    [string]$Phase = "All",

    [switch]$Detailed,

    [switch]$IdempotencyCheck
)

$ErrorActionPreference = "Stop"

# --- Pre-flight ---

$vm = Get-VM -Name $VMName -ErrorAction SilentlyContinue
if (-not $vm) {
    Write-Error "VM '$VMName' not found."
    return
}

if ($vm.State -ne "Running") {
    Write-Error "VM '$VMName' is not running (state: $($vm.State))."
    return
}

if (-not $Credential) {
    Write-Host "Enter credentials for the VM's local admin account:" -ForegroundColor Yellow
    $Credential = Get-Credential -Message "VM local admin credentials"
}

# --- Verify validate-setup.ps1 exists in VM ---

$validatePath = Join-Path $DestinationPath "test\validate-setup.ps1"
$exists = Invoke-Command -VMName $VMName -Credential $Credential -ScriptBlock {
    param($path)
    Test-Path $path
} -ArgumentList $validatePath

if (-not $exists) {
    Write-Host "[WARN] validate-setup.ps1 not found at $validatePath in VM." -ForegroundColor Yellow
    Write-Host "       Run deploy-to-vm.ps1 first, or deploying validate-setup.ps1 now..." -ForegroundColor Yellow

    # Copy just the validation script
    $localScript = Join-Path $PSScriptRoot "validate-setup.ps1"
    if (-not (Test-Path $localScript)) {
        Write-Error "Local validate-setup.ps1 not found at $localScript"
        return
    }

    $session = New-PSSession -VMName $VMName -Credential $Credential
    try {
        # Ensure test dir exists
        Invoke-Command -Session $session -ScriptBlock {
            param($dest)
            $testDir = Join-Path $dest "test"
            if (-not (Test-Path $testDir)) {
                New-Item -Path $testDir -ItemType Directory -Force | Out-Null
            }
        } -ArgumentList $DestinationPath

        Copy-Item -Path $localScript -Destination $validatePath -ToSession $session -Force
        Write-Host "[DONE] Deployed validate-setup.ps1 to VM" -ForegroundColor Green
    }
    finally {
        Remove-PSSession -Session $session
    }
}

# --- Build argument string ---

$argList = @("-Phase", $Phase)
if ($Detailed)          { $argList += "-Detailed" }
if ($IdempotencyCheck)  { $argList += "-IdempotencyCheck" }

# --- Run validation inside VM ---

Write-Host ""
Write-Host "Running validation inside '$VMName'..." -ForegroundColor Cyan
Write-Host ""

$results = Invoke-Command -VMName $VMName -Credential $Credential -ScriptBlock {
    param($scriptPath, $args)
    Set-ExecutionPolicy Bypass -Scope Process -Force
    & $scriptPath @args
} -ArgumentList $validatePath, $argList

# --- Display summary on host ---

if ($results -and $results.TotalChecks) {
    Write-Host ""
    Write-Host "=== Host-Side Summary ===" -ForegroundColor White
    Write-Host "  Total: $($results.TotalChecks)  PASS: $($results.Pass)  FAIL: $($results.Fail)  WARN: $($results.Warn)  SKIP: $($results.Skip)" -ForegroundColor White

    if ($results.Fail -gt 0) {
        Write-Host ""
        Write-Host "  FAILURES:" -ForegroundColor Red
        $results.Results | Where-Object { $_.Status -eq "FAIL" } | ForEach-Object {
            Write-Host "    [$($_.Phase)] $($_.Check) -- $($_.Detail)" -ForegroundColor Red
        }
    }

    Write-Host ""

    # Return structured results for pipeline use
    $results
}
