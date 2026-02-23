# windows/modules/stub.psm1
# Test module for validating the framework end-to-end.
# Demonstrates the check-act-report idempotency pattern.
#
# First run:  2 DONE + 0 SKIP (creates marker file)
# Second run: 1 SKIP + 1 DONE (marker file already exists, demonstrates idempotency)

function Invoke-Stub {
    [CmdletBinding()]
    param()

    # Operation 1: Create marker file (idempotent -- skips if already exists)
    $markerPath = Join-Path $env:TEMP "stub-test-marker.txt"
    if (Test-Path $markerPath) {
        Write-Status -Status "SKIP" -Message "Stub operation 1" -Detail "Already completed (marker file exists)"
    } else {
        New-Item -Path $markerPath -ItemType File -Force | Out-Null
        Write-Status -Status "DONE" -Message "Stub operation 1" -Detail "Created marker file"
    }

    # Operation 2: Always succeeds (demonstrates non-idempotent operation)
    Write-Status -Status "DONE" -Message "Stub operation 2" -Detail "Always succeeds"

    # Operation 3: Info message
    Write-Status -Status "INFO" -Message "Stub module completed"
}

Export-ModuleMember -Function Invoke-Stub
