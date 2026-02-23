# lib/menu.psm1
# Menu display and input handling for the Windows Fresh Install Setup tool.
# Provides grouped module listing with status reflection.

function Show-Menu {
    <#
    .SYNOPSIS
    Displays the setup menu with grouped modules and status indicators.

    .PARAMETER Modules
    Array of module objects from the registry.

    .PARAMETER Status
    Hashtable mapping module IDs to their current status (DONE/SKIP/FAIL).
    #>
    param(
        [Parameter(Mandatory)]
        [array]$Modules,

        [Parameter(Mandatory)]
        [hashtable]$Status
    )

    Clear-Host
    Write-Host ""
    Write-Host "  ========================================" -ForegroundColor Cyan
    Write-Host "    Windows Fresh Install Setup" -ForegroundColor Cyan
    Write-Host "  ========================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "  0. Run all modules" -ForegroundColor White
    Write-Host ""

    $currentGroup = ""
    $displayIndex = 1

    foreach ($mod in $Modules) {
        # Print group header when group changes
        if ($mod.group -ne $currentGroup) {
            $currentGroup = $mod.group
            Write-Host "  [$currentGroup]" -ForegroundColor DarkCyan
        }

        # Show module with status and number
        $statusTag = $Status[$mod.id]

        if ($statusTag) {
            $tagColor = switch ($statusTag) {
                "DONE" { "Green" }
                "SKIP" { "Yellow" }
                "FAIL" { "Red" }
                default { "White" }
            }
            $tagText = "[$statusTag]"
            Write-Host "  $displayIndex. " -ForegroundColor White -NoNewline
            Write-Host "$tagText " -ForegroundColor $tagColor -NoNewline
            Write-Host "$($mod.name)" -ForegroundColor White
        } else {
            Write-Host "  $displayIndex. $($mod.name)" -ForegroundColor White
        }

        $displayIndex++
    }

    Write-Host ""
    Write-Host "  Q. Quit" -ForegroundColor DarkGray
    Write-Host ""
}

function Get-ModuleSelection {
    <#
    .SYNOPSIS
    Reads and validates user input for the menu.

    .PARAMETER Modules
    Array of module objects from the registry.

    .OUTPUTS
    [string] The validated selection: "Q", "0", or a module number string.
    #>
    param(
        [Parameter(Mandatory)]
        [array]$Modules
    )

    $selectableCount = $Modules.Count

    do {
        $input = Read-Host "  Select option"
        $input = $input.Trim()

        # Accept Q/q to quit
        if ($input -eq 'Q' -or $input -eq 'q') { return 'Q' }

        # Accept 0 for run all
        if ($input -eq '0') { return '0' }

        # Accept valid module number
        if ($input -match '^\d+$') {
            $num = [int]$input
            if ($num -ge 1 -and $num -le $selectableCount) {
                return $input
            }
        }

        Write-Host "  Invalid selection. Enter 0-$selectableCount or Q." -ForegroundColor Yellow
    } while ($true)
}

Export-ModuleMember -Function @(
    'Show-Menu',
    'Get-ModuleSelection'
)
