# Pulled from windows-dev-setup — Deprecation Planned

## Provenance

The following files were pulled from `E:\Code\windows-dev-setup` on 2026-02-22:

| File | Source | Purpose |
|------|--------|---------|
| `windows/setup.ps1` | `windows/setup.ps1` | Main orchestrator (self-elevation, module menu, dispatch) |
| `windows/lib/common.psm1` | `windows/lib/common.psm1` | Shared helpers (Write-Status, Test-RegistryValue, Set-RegistryTweak pattern) |
| `windows/lib/menu.psm1` | `windows/lib/menu.psm1` | Interactive module selection menu |
| `windows/lib/checkpoint.psm1` | `windows/lib/checkpoint.psm1` | Reboot checkpoint/resume via scheduled task |
| `windows/modules/hardening.psm1` | `windows/modules/hardening.psm1` | Windows hardening (bloatware, privacy, Edge, Explorer, taskbar, notifications) |
| `windows/modules/stub.psm1` | `windows/modules/stub.psm1` | Test module template |
| `config/modules.json` | `config/modules.json` | Module registry |
| `setup.cmd` | `setup.cmd` | Entry point wrapper |

## Scope Boundary

**This repo** handles:
- Windows system hardening (debloating, privacy, telemetry)
- Power user quality-of-life tweaks (Explorer, taskbar, Start menu, context menus)
- Gaming optimization
- Program installation and E: drive re-registration
- Post-reinstall checklists

**windows-dev-setup** keeps:
- Dev environment setup (git, node, python, shell config)
- Dotfiles (git, VS Code, shell, SSH, Claude configs)
- macOS setup
- WSL2 configuration

The hardening module is being **removed from windows-dev-setup** since it belongs here. Everything else stays there. Avoid duplicating functionality between the two repos.

## Deprecation Plan

The pulled framework files (`setup.ps1`, `lib/`, `config/modules.json`) are being used as-is for now. As this repo's scope diverges from windows-dev-setup, these should be adapted:

1. **setup.ps1** — Update menu title, remove references to dev setup
2. **modules.json** — Replace with this repo's module list (hardening + new modules)
3. **lib/common.psm1** — Keep as-is (Write-Status, Test-RegistryValue, idempotency helpers are universal)
4. **lib/menu.psm1** — Keep or simplify (menu system works well)
5. **lib/checkpoint.psm1** — Keep (reboot resume is useful for multi-stage setup)
6. **stub.psm1** — Remove once real modules are in place

Once all necessary code is extracted and adapted, these files become this repo's own — no further dependency on windows-dev-setup.

## Module Authoring Contract

Each module is a single function following the **check-act-report** pattern:

1. **Check** — Determine whether the target state already exists (idempotency)
2. **Act** — If the target state is missing, perform the installation or configuration
3. **Report** — Output the result using `Write-Status`

### PowerShell Convention

- Each module is a `.psm1` file in `windows/modules/`
- The module exports a single function: `Invoke-<ModuleName>`
- All output goes through `Write-Status` from `windows/lib/common.psm1`
- Registry changes use `Set-RegistryTweak` (idempotent: test-then-set)
- After completing, the orchestrator calls `Write-ModuleSummary` to display totals

```powershell
function Invoke-Example {
    if (Test-CommandExists "example") {
        Write-Status "SKIP" "Example" "Already installed"
        return
    }
    # ... install example ...
    Write-Status "DONE" "Example" "Installed via winget"
}
```

### Status Output Format

```
[ DONE ] Git for Windows (v2.44.0)
[ SKIP ] Node.js (already installed)
[ FAIL ] Python (exit code 1)
[ INFO ] Checking system requirements...
```

### Idempotency Helpers

- `Test-CommandExists` — Is a CLI tool already available?
- `Test-AppInstalled` — Is a winget package installed?
- `Test-RegistryValue` — Does a registry key have the expected value?
- `Set-RegistryTweak` — Set registry value only if not already set (wraps Test-RegistryValue)

A module that finds everything already in place should complete in seconds with all `[ SKIP ]` statuses.

### Module Registration

All modules are registered in `config/modules.json`:

| Field | Description |
|-------|-------------|
| `id` | Unique identifier (e.g., `hardening`) |
| `name` | Display name for the menu |
| `group` | Category grouping (System, Gaming, etc.) |
| `platform` | Target platform (`windows`) |
| `script` | Path to module script relative to repo root |
| `function` | Function name to invoke |
| `requiresAdmin` | Whether the module needs elevated privileges |
