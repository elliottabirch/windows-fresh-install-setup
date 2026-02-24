#Requires -RunAsAdministrator
#Requires -Modules Hyper-V
<#
.SYNOPSIS
    Lists all installed programs inside a Hyper-V VM.

.DESCRIPTION
    Queries three sources inside the VM via PowerShell Direct:
    1. AppX packages (UWP/Store apps) for the current user
    2. Win32 programs (from Uninstall registry keys)
    3. Windows optional features that are enabled

    Outputs to console and optionally saves to a file.

.PARAMETER VMName
    Name of the target Hyper-V VM. Default: "FreshInstallTest"

.PARAMETER Credential
    PSCredential for the VM's local admin account.

.PARAMETER OutFile
    Optional path on the HOST to save the results.

.EXAMPLE
    $cred = Get-Credential
    .\list-installed-apps.ps1 -Credential $cred

.EXAMPLE
    .\list-installed-apps.ps1 -Credential $cred -OutFile .\vm-apps.txt
#>
[CmdletBinding()]
param(
    [string]$VMName = "FreshInstallTest",
    [PSCredential]$Credential,
    [string]$OutFile
)

$ErrorActionPreference = "Stop"

# --- Pre-flight ---

$vm = Get-VM -Name $VMName -ErrorAction SilentlyContinue
if (-not $vm) { Write-Error "VM '$VMName' not found."; return }
if ($vm.State -ne "Running") { Write-Error "VM '$VMName' is not running."; return }

if (-not $Credential) {
    $Credential = Get-Credential -Message "VM local admin credentials"
}

Write-Host ""
Write-Host "Querying installed programs on '$VMName'..." -ForegroundColor Cyan
Write-Host ""

$results = Invoke-Command -VMName $VMName -Credential $Credential -ScriptBlock {
    $output = [System.Collections.Generic.List[string]]::new()

    # --- AppX packages (current user + provisioned) ---
    $output.Add("=== AppX Packages (UWP / Store Apps) ===")
    $output.Add("")
    $appx = Get-AppxPackage -AllUsers | Sort-Object Name | Select-Object -Unique Name
    foreach ($a in $appx) {
        $output.Add("  $($a.Name)")
    }
    $output.Add("")
    $output.Add("  Total: $($appx.Count)")
    $output.Add("")

    # --- Win32 programs (registry Uninstall keys) ---
    $output.Add("=== Win32 Programs (Add/Remove Programs) ===")
    $output.Add("")
    $regPaths = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*"
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*"
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )
    $win32 = $regPaths | ForEach-Object {
        Get-ItemProperty $_ -ErrorAction SilentlyContinue
    } | Where-Object { $_.DisplayName } |
        Sort-Object DisplayName |
        Select-Object -Unique DisplayName, DisplayVersion, Publisher
    foreach ($w in $win32) {
        $ver = if ($w.DisplayVersion) { " ($($w.DisplayVersion))" } else { "" }
        $pub = if ($w.Publisher) { " [$($w.Publisher)]" } else { "" }
        $output.Add("  $($w.DisplayName)${ver}${pub}")
    }
    $output.Add("")
    $output.Add("  Total: $($win32.Count)")
    $output.Add("")

    # --- Enabled Windows optional features ---
    $output.Add("=== Windows Optional Features (Enabled) ===")
    $output.Add("")
    $features = Get-WindowsOptionalFeature -Online |
        Where-Object { $_.State -eq "Enabled" } |
        Sort-Object FeatureName
    foreach ($f in $features) {
        $output.Add("  $($f.FeatureName)")
    }
    $output.Add("")
    $output.Add("  Total: $($features.Count)")

    $output -join "`n"
}

# --- Display ---

Write-Host $results

# --- Optional file output ---

if ($OutFile) {
    $results | Out-File -FilePath $OutFile -Encoding UTF8
    Write-Host ""
    Write-Host "[DONE] Saved to $OutFile" -ForegroundColor Green
}
