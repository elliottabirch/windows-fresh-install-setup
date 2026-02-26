<#
.SYNOPSIS
    Interactive checklist runner that parses markdown checklists and walks through each step.

.DESCRIPTION
    Reads a markdown checklist file (e.g. checklists/drivers.md or checklists/wow-dev-prereqs.md)
    and walks through each step interactively. For each step, the script displays instructions,
    offers to open download URLs in the browser or run commands, and tracks completion status.

.PARAMETER ChecklistPath
    Path to a markdown checklist file. The file must use H2 headers (## N. Step Name) with
    bold-label fields (Download/Command, Action, Verify, Notes).

.EXAMPLE
    .\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\drivers.md

.EXAMPLE
    .\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\wow-dev-prereqs.md
#>

param(
    [Parameter(Mandatory)]
    [ValidateScript({ Test-Path $_ })]
    [string]$ChecklistPath
)

# --- Display Helpers ---

function Write-StepHeader {
    param([string]$StepNumber, [string]$StepName)
    Write-Host ""
    Write-Host ("=" * 70) -ForegroundColor DarkGray
    Write-Host "  Step ${StepNumber}: $StepName" -ForegroundColor Cyan
    Write-Host ("=" * 70) -ForegroundColor DarkGray
}

function Write-Field {
    param([string]$Label, [string]$Value, [ConsoleColor]$Color = "White")
    Write-Host "  $Label " -ForegroundColor Yellow -NoNewline
    Write-Host $Value -ForegroundColor $Color
}

function Write-Done {
    param([string]$Message)
    Write-Host "  [DONE] $Message" -ForegroundColor Green
}

function Write-Skip {
    param([string]$Message)
    Write-Host "  [SKIP] $Message" -ForegroundColor Yellow
}

function Write-Fail {
    param([string]$Message)
    Write-Host "  [FAIL] $Message" -ForegroundColor Red
}

function Write-Info {
    param([string]$Message)
    Write-Host "  [INFO] $Message" -ForegroundColor Cyan
}

# --- Markdown Parser ---

function Parse-Checklist {
    param([string]$FilePath)

    $content = Get-Content -Path $FilePath -Raw
    $lines = Get-Content -Path $FilePath

    # Split on H2 headers: ## N. Step Name
    $steps = @()
    $currentStep = $null

    foreach ($line in $lines) {
        if ($line -match '^## (\d+)\.\s+(.+)$') {
            if ($currentStep) {
                $steps += $currentStep
            }
            $currentStep = @{
                Number   = $Matches[1]
                Name     = $Matches[2].Trim()
                Download = $null
                Command  = $null
                Action   = $null
                Verify   = $null
                Notes    = $null
                Lines    = @()
            }
        }
        elseif ($currentStep) {
            $currentStep.Lines += $line

            if ($line -match '^\s*-\s+\*\*Download:\*\*\s*(.+)$') {
                $currentStep.Download = $Matches[1].Trim()
            }
            elseif ($line -match '^\s*-\s+\*\*Command:\*\*\s*(.+)$') {
                $currentStep.Command = $Matches[1].Trim()
            }
            elseif ($line -match '^\s*-\s+\*\*Action:\*\*\s*(.+)$') {
                $currentStep.Action = $Matches[1].Trim()
            }
            elseif ($line -match '^\s*-\s+\*\*Verify:\*\*\s*(.+)$') {
                $currentStep.Verify = $Matches[1].Trim()
            }
            elseif ($line -match '^\s*-\s+\*\*Notes:\*\*\s*(.+)$') {
                $currentStep.Notes = $Matches[1].Trim()
            }
        }
    }

    # Add the last step
    if ($currentStep) {
        $steps += $currentStep
    }

    return $steps
}

# --- Main Execution ---

$resolvedPath = Resolve-Path $ChecklistPath
$fileName = Split-Path $resolvedPath -Leaf
Write-Host ""
Write-Host "Checklist Runner" -ForegroundColor Cyan
Write-Host "File: $fileName" -ForegroundColor DarkGray
Write-Host "Path: $resolvedPath" -ForegroundColor DarkGray

$steps = Parse-Checklist -FilePath $resolvedPath

if ($steps.Count -eq 0) {
    Write-Host ""
    Write-Host "WARNING: No parseable steps found in $fileName" -ForegroundColor Yellow
    Write-Host "Expected format: ## N. Step Name" -ForegroundColor Yellow
    exit 1
}

Write-Host "Found $($steps.Count) steps" -ForegroundColor DarkGray
Write-Host ""

# Track results
$completed = @()
$skipped = @()
$failed = @()

foreach ($step in $steps) {
    Write-StepHeader -StepNumber $step.Number -StepName $step.Name

    # Show action
    if ($step.Action) {
        Write-Field -Label "Action:" -Value $step.Action
    }

    # Handle Download URL
    if ($step.Download) {
        Write-Host ""
        Write-Field -Label "Download:" -Value $step.Download -Color Cyan
        $response = Read-Host "  Open download page in browser? (y/n/s=skip step)"
        if ($response -eq 's') {
            Write-Skip "Skipped: $($step.Name)"
            $skipped += $step.Name
            continue
        }
        elseif ($response -eq 'y') {
            try {
                Start-Process $step.Download
                Write-Info "Opened $($step.Download) in browser"
            }
            catch {
                Write-Fail "Could not open URL: $($_.Exception.Message)"
            }
        }
    }

    # Handle Command
    if ($step.Command) {
        Write-Host ""
        Write-Field -Label "Command:" -Value $step.Command -Color Cyan
        $response = Read-Host "  Run this command? (y/n/s=skip step)"
        if ($response -eq 's') {
            Write-Skip "Skipped: $($step.Name)"
            $skipped += $step.Name
            continue
        }
        elseif ($response -eq 'y') {
            Write-Info "Running: $($step.Command)"
            try {
                Invoke-Expression $step.Command
                if ($LASTEXITCODE -and $LASTEXITCODE -ne 0) {
                    Write-Fail "Command exited with code $LASTEXITCODE"
                }
                else {
                    Write-Done "Command completed"
                }
            }
            catch {
                Write-Fail "Command failed: $($_.Exception.Message)"
            }
        }
    }

    # Show verification
    if ($step.Verify) {
        Write-Host ""
        Write-Field -Label "Verify:" -Value $step.Verify -Color Green
    }

    # Show notes
    if ($step.Notes) {
        Write-Host ""
        Write-Host "  Notes: $($step.Notes)" -ForegroundColor DarkGray
    }

    # Confirm completion
    Write-Host ""
    $confirm = Read-Host "  Step complete? (y/n)"
    if ($confirm -eq 'y') {
        Write-Done "Completed: $($step.Name)"
        $completed += $step.Name
    }
    else {
        $retry = Read-Host "  Retry or skip? (r=retry/s=skip)"
        if ($retry -eq 'r') {
            # Re-show the step info for retry
            Write-Info "Retrying step -- complete the action manually and confirm"
            if ($step.Verify) {
                Write-Field -Label "Verify:" -Value $step.Verify -Color Green
            }
            $retryConfirm = Read-Host "  Step complete now? (y/n)"
            if ($retryConfirm -eq 'y') {
                Write-Done "Completed: $($step.Name)"
                $completed += $step.Name
            }
            else {
                Write-Fail "Failed: $($step.Name)"
                $failed += $step.Name
            }
        }
        else {
            Write-Skip "Skipped: $($step.Name)"
            $skipped += $step.Name
        }
    }
}

# --- Summary ---

Write-Host ""
Write-Host ("=" * 70) -ForegroundColor DarkGray
Write-Host "  Checklist Summary: $fileName" -ForegroundColor Cyan
Write-Host ("=" * 70) -ForegroundColor DarkGray
Write-Host ""

$total = $steps.Count
Write-Host "  Total steps:     $total" -ForegroundColor White
Write-Host "  Completed:       $($completed.Count)" -ForegroundColor Green
Write-Host "  Skipped:         $($skipped.Count)" -ForegroundColor Yellow
Write-Host "  Failed:          $($failed.Count)" -ForegroundColor Red

if ($skipped.Count -gt 0) {
    Write-Host ""
    Write-Host "  Skipped steps (follow up later):" -ForegroundColor Yellow
    foreach ($name in $skipped) {
        Write-Host "    - $name" -ForegroundColor Yellow
    }
}

if ($failed.Count -gt 0) {
    Write-Host ""
    Write-Host "  Failed steps (need attention):" -ForegroundColor Red
    foreach ($name in $failed) {
        Write-Host "    - $name" -ForegroundColor Red
    }
}

Write-Host ""

if ($failed.Count -eq 0 -and $skipped.Count -eq 0) {
    Write-Host "  All steps completed successfully!" -ForegroundColor Green
}
elseif ($failed.Count -eq 0) {
    Write-Host "  All attempted steps completed. $($skipped.Count) step(s) skipped." -ForegroundColor Yellow
}
else {
    Write-Host "  Checklist finished with $($failed.Count) failure(s). Review failed steps above." -ForegroundColor Red
}

Write-Host ""
