# Invoke-Remediation-Runner.ps1
# Called by the FreshInstallSetup-Remediation scheduled task after Windows Update.
# Imports required libraries and runs the remediation module.
# Runs as SYSTEM -- no interactive prompts.

$ErrorActionPreference = 'Continue'

# Determine repo root (scripts/ is one level below root)
$repoRoot = Split-Path $PSScriptRoot -Parent

# Import shared libraries (normally done by orchestrator)
Import-Module (Join-Path $repoRoot "lib\common.psm1") -Force
Import-Module (Join-Path $repoRoot "lib\registry.psm1") -Force

# Import and run remediation
Import-Module (Join-Path $repoRoot "modules\remediation.psm1") -Force
Invoke-Remediation
