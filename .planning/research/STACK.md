# Stack Research

**Domain:** Windows fresh install automation (post-install setup scripts)
**Researched:** 2026-02-22
**Confidence:** HIGH

## Recommended Stack

### Core Technologies

| Technology | Version | Purpose | Why Recommended |
|------------|---------|---------|-----------------|
| Windows PowerShell 5.1 | 5.1 (ships with Windows 11) | Primary scripting language | Zero dependencies on fresh install. Every registry tweak, service config, and app removal runs natively. No need to install PS7 first when the whole point is to bootstrap a fresh machine. |
| winget | 1.28+ (ships with Windows 11) | Package manager for C:-installed programs | Pre-installed, no bootstrapping required. Supports `winget export`/`winget import` for declarative package lists. ~9,000 packages. Microsoft-maintained. Silent install flags (`--accept-package-agreements --accept-source-agreements --disable-interactivity`). |
| Win11Debloat (Raphire) | 2026.02.19 | Primary debloating engine | 40k GitHub stars, actively maintained, works on Win10+Win11. Supports both GUI and CLI with command-line parameters for automation. Handles app removal, telemetry, Copilot, context menus, taskbar tweaks. Includes .reg undo files for reversibility. |
| Git | Latest via winget | Version control for this repo | Track script changes, share config between two machines via private repo. Install early via winget to clone this repo onto fresh machine. |

### Debloating and Privacy Tools

| Tool | Version/Source | Purpose | When to Use |
|------|----------------|---------|-------------|
| Win11Debloat | [github.com/Raphire/Win11Debloat](https://github.com/Raphire/Win11Debloat) | Bloatware removal, telemetry disable, UI cleanup | Primary debloating pass. Run first after fresh install. Handles Copilot, Widgets, Cortana, Bing Search, pre-installed apps, context menu restoration, taskbar tweaks. |
| Chris Titus WinUtil | `irm "https://christitus.com/win" \| iex` (v26.02.11) | GUI-based tweaks, program installs, Windows config | Secondary/verification tool. Use its Tweaks tab for settings Win11Debloat misses. Already bundles O&O ShutUp10++. 47.9k stars. |
| O&O ShutUp10++ | [oo-software.com/en/shutup10](https://www.oo-software.com/en/shutup10) | Granular privacy/telemetry toggles with safety ratings | Fine-tuning after initial debloat. Portable EXE, no install needed. Supports export/import of settings for consistency across machines. Bundled inside WinUtil but can also run standalone for auditing. |
| Sophia Script | [github.com/farag2/Sophia-Script-for-Windows](https://github.com/farag2/Sophia-Script-for-Windows) | 150+ tweaks using only Microsoft-documented methods | Advanced tweaks after core debloating. Best for file association export/import, DNS-over-HTTPS config, scheduled task cleanup. Zero VAC conflicts (safe for gaming). 9k stars. |

### Registry and System Configuration

| Tool/Approach | Purpose | When to Use |
|---------------|---------|-------------|
| PowerShell `Set-ItemProperty` / `New-ItemProperty` | Direct registry manipulation | Primary method for all registry tweaks. Scriptable, idempotent with proper checks. Use `Test-Path` and `-ErrorAction SilentlyContinue` for safety. |
| `.reg` files (exported) | Backup/restore of registry sections | Export known-good states. Import as fallback. Version-control in repo. |
| `reg.exe add` / `reg.exe import` | CLI registry operations | Quick one-liners in scripts where PS cmdlets are verbose. Classic context menu tweak: `reg.exe add "HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32" /f /ve` |
| SetUserFTA | [setuserfta.com](https://setuserfta.com/) | Programmatic file association changes | Required for setting default apps. Windows uses a hash-protected UserChoice registry key that blocks direct registry edits. SetUserFTA reverse-engineers the hash. Updated May 2024 to work with UCPD.sys driver. |
| LGPO.exe | [Microsoft Security Compliance Toolkit](https://www.microsoft.com/en-us/download/details.aspx?id=55319) | Local Group Policy automation | Apply Group Policy settings on Windows 11 Home (which lacks gpedit.msc). Export/import policy backups. Alternative: direct registry writes achieve the same effect for most policies. |

### Gaming and Performance Optimization

| Tool/Setting | Purpose | Notes |
|--------------|---------|-------|
| `powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61` | Enable Ultimate Performance power plan | May need `reg add HKLM\System\CurrentControlSet\Control\Power /v PlatformAoAcOverride /t REG_DWORD /d 0` first on Win11 to disable Modern Standby. |
| NVIDIA Control Panel settings | GPU optimization | Script cannot automate NVIDIA CP directly. Document manual steps: Shader Cache 10GB, Power Management "Prefer Maximum Performance", Low Latency Mode Ultra for competitive games. |
| Hardware-Accelerated GPU Scheduling | Reduce GPU latency | Enable via Settings > Display > Graphics > Default graphics settings. Can be set via registry: `HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\HwSchMode = 2` |
| Game Mode | Windows gaming priority | Already enabled by default in Win11. Verify on, don't disable. |
| `SystemResponsiveness` registry | CPU allocation for foreground tasks | `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\SystemResponsiveness = 10` (reserves only 10% for background instead of default 20%). |

### Windows UI Customization

| Tool | Purpose | Notes |
|------|---------|-------|
| Registry tweaks (native) | Classic context menu, file extensions, hidden files, taskbar config | Free, no dependencies. Win11Debloat handles most of these. |
| ExplorerPatcher | [github.com/valinet/ExplorerPatcher](https://github.com/valinet/ExplorerPatcher) | Advanced taskbar customization (ungrouping, labels, small icons) | Free, open-source. Use only if Windows 11 native ungrouping (rolling out 2025-2026) doesn't meet needs. Patches explorer.exe -- slightly risky on major updates. |
| StartAllBack | [startallback.com](https://www.startallback.com/) | Full Windows 10-style taskbar/Start menu | $4.99. More polished than ExplorerPatcher but paid. Not recommended -- prefer native registry tweaks + Win11Debloat. |

### Driver Management

| Approach | Purpose | Notes |
|----------|---------|-------|
| Windows Update | Basic driver installation | Let Windows Update handle initial driver pass. Covers most hardware. |
| Manufacturer tools (manual) | NVIDIA GeForce Experience, AMD Chipset installer | Cannot fully automate GPU driver installation. Document download URLs and silent install flags where possible. NVIDIA: `setup.exe -s -noreboot`. AMD chipset: standard MSI installer. |
| winget (where available) | Some drivers available via winget | `winget install Nvidia.GeForceExperience`, `winget install AMD.RyzenMaster` -- limited but useful for initial bootstrap. |

### Configuration Backup and Restore

| Tool/Approach | Purpose | Notes |
|---------------|---------|-------|
| PowerShell file copy scripts | Copy config files from backup location | VS Code: `%APPDATA%\Code\User\settings.json` and extensions list. Browser profiles: document manual sync methods. |
| `winget export` / `winget import` | Declarative package list | `winget export -o packages.json` on working machine, `winget import -i packages.json --accept-package-agreements --accept-source-agreements --disable-interactivity` on fresh machine. Version-control the JSON. |
| O&O ShutUp10++ export | Privacy settings backup | Export recommended settings config, import on fresh machine for consistent privacy state. |
| Git repo (this project) | Version-controlled scripts and configs | Clone repo to E: drive (survives reinstall), run scripts from there. |

### PowerShell Modules (Install After Bootstrap)

| Module | Purpose | When to Use |
|--------|---------|-------------|
| PSWindowsUpdate | Manage Windows Update from PowerShell | Control update behavior post-setup. `Install-Module -Name PSWindowsUpdate`. 500M+ downloads. |
| PolicyFileEditor | Manage local Group Policy .pol files | Alternative to LGPO.exe for programmatic GP manipulation. `Install-Module -Name PolicyFileEditor`. |

## Installation / Bootstrap Sequence

```powershell
# Phase 0: Bootstrap (on fresh Windows 11 install)
# winget is already available -- no installation needed

# Phase 1: Install Git and clone this repo
winget install --id Git.Git --accept-package-agreements --accept-source-agreements
# Then clone repo from GitHub/remote to E:\Code\windows-fresh-install-setup

# Phase 2: Run debloating (from cloned repo)
# Option A: Win11Debloat with CLI parameters
irm "https://raw.githubusercontent.com/Raphire/Win11Debloat/master/Win11Debloat.ps1" | iex

# Option B: Run local scripts from this repo
.\scripts\01-debloat.ps1
.\scripts\02-registry-tweaks.ps1
.\scripts\03-install-packages.ps1
.\scripts\04-gaming-optimization.ps1
.\scripts\05-re-register-utilities.ps1

# Phase 3: Import winget package list
winget import -i .\config\packages.json --accept-package-agreements --accept-source-agreements --disable-interactivity

# Phase 4: Apply privacy settings
# Run O&O ShutUp10++ with exported config
# .\tools\OOSU10.exe /export .\config\ooshutup.cfg  (on working machine)
# .\tools\OOSU10.exe .\config\ooshutup.cfg           (on fresh machine)

# Phase 5: Manual steps checklist
# See CHECKLIST.md for items requiring manual intervention
```

## Alternatives Considered

| Recommended | Alternative | When to Use Alternative |
|-------------|-------------|-------------------------|
| winget | Chocolatey | Only if a specific package is missing from winget. Chocolatey has 10k+ packages vs winget's 9k. But Chocolatey requires separate installation and paywalls advanced features. |
| winget | Scoop | Only for developer tools that benefit from user-level isolation (no admin). Not suitable for system-wide program installation like drivers or games. |
| Win11Debloat | Chris Titus WinUtil | WinUtil is better as a GUI verification tool, not as the primary automated debloater. Win11Debloat's CLI parameters are more scriptable. WinUtil requires manual GUI interaction for most features. |
| Win11Debloat | Sophia Script | Sophia Script is more comprehensive (150+ tweaks) but more complex to configure. Use it for advanced tweaks after Win11Debloat handles the basics. |
| PowerShell 5.1 | PowerShell 7 | Only after initial bootstrap is complete. PS 5.1 is pre-installed; PS7 must be installed first. Some advanced features (parallel execution, ternary operators) are PS7-only, but not needed for system config scripts. |
| winget import | winget configure (DSC) | WinGet DSC is more powerful (combines package install + system config in one YAML file) but requires PS7 and DSC v3 which adds complexity to bootstrap. Consider migrating to DSC in a future iteration once the basic scripts are stable. |
| Custom PowerShell scripts | WindowsMize | WindowsMize is well-structured (31 scripts, 26 modules) but has only 54 stars and is someone else's opinionated config. Better to write our own scripts informed by WindowsMize's patterns. |
| Registry tweaks | Group Policy (gpedit.msc) | Windows 11 Home doesn't include gpedit.msc. Registry writes achieve the same effect and work on all editions. Use LGPO.exe only if you need GP-specific features. |
| ExplorerPatcher | Native Win11 ungrouping | Windows 11 is rolling out native taskbar ungrouping in 2025-2026 updates. Prefer native over third-party patches. Only use ExplorerPatcher if native doesn't cover your needs. |

## What NOT to Use

| Avoid | Why | Use Instead |
|-------|-----|-------------|
| Chocolatey as primary package manager | Requires separate installation on fresh Windows. Premium features paywalled. winget is built-in and sufficient. | winget for everything. Fall back to Chocolatey only for packages not in winget. |
| Scoop for system-wide apps | User-level only, no admin installs, limited package scope for non-dev tools. | winget handles system-wide installs. |
| Third-party "Windows optimizer" tools (IObit, CCleaner, etc.) | Registry cleaners cause more problems than they solve. Closed-source, often bundled with adware. Microsoft explicitly advises against registry cleaners. | PowerShell scripts with specific, documented registry tweaks. |
| Unattended Windows install (custom ISO, AutoUnattend.xml) | Out of scope per PROJECT.md. Adds complexity for marginal gain when you reinstall infrequently. | Post-install PowerShell scripts. |
| PowerShell 7 as primary scripting target | Not pre-installed on fresh Windows 11. Adds a bootstrap dependency. Most system config cmdlets work identically in PS 5.1. | Write scripts for PS 5.1 compatibility. Install PS7 later as a developer tool if needed. |
| Direct registry writes for file associations | Windows 11 uses hash-protected UserChoice keys. Direct writes get silently reverted. | SetUserFTA utility for programmatic file association changes. |
| Random "debloat scripts" from forums/Reddit | Unverified, may break things, no undo path, no maintenance. | Established tools: Win11Debloat (40k stars), WinUtil (48k stars), Sophia Script (9k stars). |
| WinGet Configure (DSC) as primary approach | Requires PowerShell 7.2+ and DSC v3, which aren't on a fresh install. Adds bootstrapping complexity. The YAML format is powerful but overkill for personal setup scripts. | Plain PowerShell scripts + winget import JSON for now. Consider DSC migration in future. |

## Stack Patterns by Variant

**If running Windows 11 Pro:**
- Group Policy Editor (gpedit.msc) is available
- Can use LGPO.exe for policy backup/restore
- Can script GP changes via PolicyFileEditor module
- Registry tweaks still work and are preferred for portability across editions

**If running Windows 11 Home:**
- No gpedit.msc -- all policy changes must be via registry
- LGPO.exe works for some policies but not all
- Most debloating/privacy tweaks work identically via registry
- Use Win11Debloat and O&O ShutUp10++ which abstract away the edition differences

**If a package is missing from winget:**
- Check Chocolatey: `choco search [package]`
- Check if manufacturer has a direct download URL that can be scripted
- Document in manual checklist if no automation possible

**For E:\Utilities re-registration (portable apps):**
- Add to PATH: `[Environment]::SetEnvironmentVariable("PATH", $env:PATH + ";E:\Utilities\[app]", "User")`
- File associations: Use SetUserFTA for hash-safe association setting
- Start Menu shortcuts: Create .lnk files in `$env:APPDATA\Microsoft\Windows\Start Menu\Programs\`
- Registry entries: Script specific HKCU entries per-app (App Paths, shell integration)

## Version Compatibility

| Component | Compatible With | Notes |
|-----------|-----------------|-------|
| Win11Debloat 2026.x | Windows 10 + Windows 11 (all versions) | Tested on 24H2 |
| WinUtil v26.x | Windows 10 + Windows 11 | Requires admin PowerShell |
| O&O ShutUp10++ | Windows 10 + Windows 11 | Portable, no install. Supports ARM64. |
| Sophia Script | PS 5.1 + PS 7, Windows 10 LTSC 2019 through Windows 11 24H2 | Separate script versions per OS |
| winget 1.28+ | Windows 11 (pre-installed), Windows 10 1809+ (manual install) | Ships with App Installer from Microsoft Store |
| SetUserFTA | Windows 8/10/11 + Server variants | Updated May 2024 for UCPD.sys compatibility |
| PSWindowsUpdate 2.2.x | PS 5.1+ | Install via `Install-Module` after bootstrap |
| LGPO.exe | Windows 10/11 all editions | Part of Microsoft Security Compliance Toolkit |

## Sources

- [winget official documentation (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/package-manager/winget/) -- HIGH confidence, official docs
- [winget export/import docs (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/package-manager/winget/export) -- HIGH confidence
- [WinGet Configuration docs (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/package-manager/configuration/) -- HIGH confidence
- [Chris Titus WinUtil (GitHub, 47.9k stars)](https://github.com/ChrisTitusTech/winutil) -- HIGH confidence, verified via GitHub
- [Win11Debloat by Raphire (GitHub, 40k stars)](https://github.com/Raphire/Win11Debloat) -- HIGH confidence, verified via GitHub
- [Sophia Script for Windows (GitHub, 9k stars)](https://github.com/farag2/Sophia-Script-for-Windows) -- HIGH confidence, verified via GitHub
- [O&O ShutUp10++ (official site)](https://www.oo-software.com/en/shutup10) -- HIGH confidence, official vendor
- [SetUserFTA (official site)](https://setuserfta.com/) -- MEDIUM confidence, third-party but widely referenced
- [WindowsMize (GitHub, 54 stars)](https://github.com/agadiffe/WindowsMize) -- LOW confidence (low adoption), useful for pattern reference only
- [LGPO documentation (RDR-IT)](https://rdr-it.com/en/lgpo-automate-the-configuration-of-local-policies-on-windows/) -- MEDIUM confidence
- [XDA Developers - Windows gaming optimization 2026](https://www.xda-developers.com/im-stuck-with-windows-for-gaming-in-2026-but-heres-how-im-optimizing-it/) -- MEDIUM confidence
- [Windows Forum - Gaming Tuning Guide 2026](https://windowsforum.com/threads/windows-11-gaming-tuning-guide-2026-safe-consistent-performance.401517/) -- MEDIUM confidence
- [PowerShell 5.1 vs 7 differences (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/scripting/whats-new/differences-from-windows-powershell?view=powershell-7.5) -- HIGH confidence
- [ExplorerPatcher (GitHub)](https://github.com/valinet/ExplorerPatcher) -- MEDIUM confidence
- [PS-SFTA file association tool (GitHub)](https://github.com/DanysysTeam/PS-SFTA) -- MEDIUM confidence

---
*Stack research for: Windows fresh install automation*
*Researched: 2026-02-22*
