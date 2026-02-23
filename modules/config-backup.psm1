# modules/config-backup.psm1
# Configuration backup and restore: registry exports, app config restore.
# STUB -- implementation in Phase 8.

function Invoke-ConfigBackup {
    [CmdletBinding()]
    param()

    Write-Status -Status "INFO" -Message "Configuration Backup & Restore" -Detail "Not yet implemented"
}

Export-ModuleMember -Function Invoke-ConfigBackup
