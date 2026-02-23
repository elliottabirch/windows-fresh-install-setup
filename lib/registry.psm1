# lib/registry.psm1
# Shared registry helpers used by all modules that apply registry tweaks.
# Depends on: lib/common.psm1 (Write-Status) -- loaded by orchestrator.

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

function Set-RegistryTweak {
    <#
    .SYNOPSIS
    Sets a registry value idempotently. Checks current value first, skips if already set.

    .PARAMETER Path
    Registry path (e.g., HKLM:\SOFTWARE\...).

    .PARAMETER Name
    Registry value name.

    .PARAMETER Value
    Desired value.

    .PARAMETER Type
    Registry value type. Default: DWord.

    .PARAMETER Description
    Human-readable description for status output.
    #>
    param(
        [Parameter(Mandatory)]
        [string]$Path,

        [Parameter(Mandatory)]
        [string]$Name,

        [Parameter(Mandatory)]
        $Value,

        [string]$Type = "DWord",

        [Parameter(Mandatory)]
        [string]$Description
    )

    if (Test-RegistryValue -Path $Path -Name $Name -ExpectedValue $Value) {
        Write-Status -Status "SKIP" -Message $Description -Detail "Already set"
        return
    }

    try {
        if (-not (Test-Path $Path)) {
            New-Item -Path $Path -Force | Out-Null
        }
        Set-ItemProperty -Path $Path -Name $Name -Value $Value -Type $Type -Force -ErrorAction Stop
        Write-Status -Status "DONE" -Message $Description
    }
    catch {
        Write-Status -Status "FAIL" -Message $Description -Detail $_.Exception.Message
    }
}

Export-ModuleMember -Function @('Set-RegistryTweak', 'Test-RegistryValue')
