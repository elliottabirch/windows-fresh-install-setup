# windows/lib/common.psm1
# Shared helper library for Windows setup modules.
# Provides colored status output, idempotency checks, and module error handling.

# --- Status Counters ---
$script:Counters = @{ Done = 0; Skip = 0; Fail = 0 }

function Reset-StatusCounters {
    <#
    .SYNOPSIS
    Resets the status counters to zero. Call before each module run.
    #>
    $script:Counters = @{ Done = 0; Skip = 0; Fail = 0 }
}

function Write-Status {
    <#
    .SYNOPSIS
    Outputs a colored bracket-tag status line and increments the corresponding counter.

    .PARAMETER Status
    One of: DONE, SKIP, FAIL, INFO, RUN

    .PARAMETER Message
    The primary message text.

    .PARAMETER Detail
    Optional detail line displayed indented in gray below the status line.
    #>
    param(
        [Parameter(Mandatory)]
        [ValidateSet("DONE","SKIP","FAIL","INFO","RUN")]
        [string]$Status,

        [Parameter(Mandatory)]
        [string]$Message,

        [string]$Detail = ""
    )

    $colors = @{
        DONE = "Green"
        SKIP = "Yellow"
        FAIL = "Red"
        INFO = "Cyan"
        RUN  = "White"
    }

    $color = $colors[$Status]
    $tag = "[ {0} ]" -f $Status.PadRight(4)

    Write-Host $tag -ForegroundColor $color -NoNewline
    Write-Host " $Message"

    if ($Detail -ne "") {
        Write-Host "         $Detail" -ForegroundColor DarkGray
    }

    # Increment counters for trackable statuses
    switch ($Status) {
        "DONE" { $script:Counters.Done++ }
        "SKIP" { $script:Counters.Skip++ }
        "FAIL" { $script:Counters.Fail++ }
    }
}

function Write-ModuleSummary {
    <#
    .SYNOPSIS
    Prints a summary line after a module completes, then resets counters.

    .PARAMETER ModuleName
    Display name of the module that just completed.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$ModuleName
    )

    $separator = "--- $ModuleName ---"
    $summary = "{0} done, {1} skipped, {2} failed" -f $script:Counters.Done, $script:Counters.Skip, $script:Counters.Fail

    Write-Host ""
    Write-Host $separator -ForegroundColor DarkGray

    if ($script:Counters.Fail -gt 0) {
        Write-Host $summary -ForegroundColor Red
    } else {
        Write-Host $summary -ForegroundColor Green
    }

    Write-Host ""
    Reset-StatusCounters
}

function Test-CommandExists {
    <#
    .SYNOPSIS
    Checks if a command is available on the system.

    .PARAMETER Command
    The command name to check.

    .OUTPUTS
    [bool] True if the command exists, False otherwise.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Command
    )

    return ($null -ne (Get-Command $Command -ErrorAction SilentlyContinue))
}

function Test-RegistryValue {
    <#
    .SYNOPSIS
    Checks if a registry key has the expected value.

    .PARAMETER Path
    The registry path (e.g., HKLM:\SOFTWARE\...).

    .PARAMETER Name
    The registry value name.

    .PARAMETER ExpectedValue
    The expected value to compare against.

    .OUTPUTS
    [bool] True if the value matches, False otherwise.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path,

        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        $ExpectedValue
    )

    if (-not (Test-Path $Path)) { return $false }

    # Use Get-ItemProperty (non-terminating) instead of Get-ItemPropertyValue
    # (terminating) to avoid noisy TerminatingError output in transcripts
    # when the property doesn't exist yet.
    $item = Get-ItemProperty -Path $Path -ErrorAction SilentlyContinue
    if ($null -eq $item) { return $false }

    $prop = $item.PSObject.Properties[$Name]
    if ($null -eq $prop) { return $false }

    return ($prop.Value -eq $ExpectedValue)
}

function Test-AppInstalled {
    <#
    .SYNOPSIS
    Checks if an application is installed via winget.

    .PARAMETER PackageId
    The winget package identifier (e.g., "Git.Git").

    .OUTPUTS
    [bool] True if the package is installed, False otherwise.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$PackageId
    )

    $null = winget list --id $PackageId --exact 2>&1
    return ($LASTEXITCODE -eq 0)
}

function Invoke-ModuleWithErrorHandling {
    <#
    .SYNOPSIS
    Wraps module execution with stop-and-ask behavior on failure.

    .PARAMETER ModuleName
    Display name of the module being executed.

    .PARAMETER Action
    The scriptblock to execute.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$ModuleName,

        [Parameter(Mandatory)]
        [scriptblock]$Action
    )

    try {
        & $Action
    }
    catch {
        Write-Status "FAIL" $ModuleName $_.Exception.Message

        $response = Read-Host "Continue with next module? (y/n)"
        if ($response -ne "y") {
            Write-Host "Setup aborted by user." -ForegroundColor Red
            exit 1
        }
    }
    finally {
        Write-ModuleSummary $ModuleName
    }
}

Export-ModuleMember -Function @(
    'Write-Status',
    'Write-ModuleSummary',
    'Reset-StatusCounters',
    'Test-CommandExists',
    'Test-RegistryValue',
    'Test-AppInstalled',
    'Invoke-ModuleWithErrorHandling'
)
