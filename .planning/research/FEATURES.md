# Feature Research

**Domain:** Windows fresh install setup / post-install automation for gaming power user desktops
**Researched:** 2026-02-22
**Confidence:** MEDIUM-HIGH (well-documented domain; some registry tweaks need per-build validation)

## Feature Landscape

### Table Stakes (Users Expect These)

Features every power user applies after a fresh Windows 11 install. Missing any of these means the setup is incomplete.

#### 1. Bloatware Removal

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| Remove preinstalled UWP apps (Candy Crush, TikTok, Spotify, Clipchamp, News, Solitaire, etc.) | Every fresh install ships with advertising garbage that consumes resources and clutters Start | LOW | `Get-AppxPackage *candycrush* \| Remove-AppxPackage` pattern; also use `Get-AppxProvisionedPackage` to prevent reinstall on new profiles. Win 11 25H2 adds a Group Policy to remove default Store packages per-profile. |
| Remove Copilot | Microsoft force-installs it; wastes taskbar space and resources | LOW | Registry: `HKCU\Software\Policies\Microsoft\Windows\WindowsCopilot` TurnOffWindowsCopilot=1; PowerShell: `Get-AppxPackage -AllUsers *Copilot* \| Remove-AppxPackage -AllUsers`; note: reinstalls via Windows Update unless registry-blocked. On latest 24H2 builds, Group Policy may be ignored on non-Enterprise SKUs. |
| Remove Widgets | Background resource consumption, unwanted news feed | LOW | Taskbar settings toggle + registry to prevent return |
| Disable Cortana | Legacy assistant, still runs background processes | LOW | Registry or AppxPackage removal |
| Disable Bing search in Start menu | Slow, sends keystrokes to Microsoft, pollutes local search results | LOW | Registry: `HKCU\SOFTWARE\Policies\Microsoft\Windows\Explorer` DisableSearchBoxSuggestions=1; also BingSearchEnabled=0 under Search key |
| Remove OneDrive (or neuter it) | Aggressive file sync prompts, clutters Explorer navigation | MEDIUM | Uninstall via winget or Settings; registry cleanup to remove Explorer navigation entry |

#### 2. Privacy and Telemetry Hardening

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| Disable diagnostic data / telemetry | Microsoft collects extensive usage data by default | LOW | Registry: `HKLM\SOFTWARE\Policies\Microsoft\Windows\DataCollection` AllowTelemetry=0; Group Policy on Pro/Enterprise. Cannot fully disable on Home -- essential diagnostics still sent. |
| Disable Connected User Experiences (DiagTrack service) | Always-on background telemetry uploader; CPU and network overhead | LOW | `Set-Service DiagTrack -StartupType Disabled; Stop-Service DiagTrack` |
| Disable Advertising ID | Tracks user for targeted ads across apps | LOW | Settings > Privacy > General; or registry |
| Disable Activity History | Logs app usage, browsing, file opens to Microsoft | LOW | Registry: `HKLM\SOFTWARE\Policies\Microsoft\Windows\System` EnableActivityFeed=0 |
| Disable location tracking | Background location data sent to Microsoft | LOW | Settings > Privacy > Location |
| Disable speech/inking telemetry | Voice clips and typing patterns sent to Microsoft | LOW | Settings toggles or registry |
| Disable Tailored Experiences | Uses diagnostic data to show personalized ads | LOW | Settings > Privacy > Diagnostics |
| Disable Windows Spotlight / lock screen suggestions | Lock screen ads and "suggestions" | LOW | Registry or Settings > Personalization |
| Disable Delivery Optimization P2P sharing | Shares update data with internet peers, uses bandwidth | LOW | Settings or registry |
| Block telemetry scheduled tasks (Consolidator, UsbCeip, DmClient, XblGameSaveTask) | Background tasks that collect and upload data | LOW | `Disable-ScheduledTask` cmdlet for each |
| Configure DNS-over-HTTPS (Cloudflare 1.1.1.1) | Prevents ISP from snooping on DNS queries; Cloudflare is fastest at ~6.95ms EU avg per DNSPerf May 2025 | MEDIUM | Native Windows 11 DoH support in network settings; set preferred DNS to 1.1.1.1, enable DoH automatic template; scriptable via PowerShell |

#### 3. Classic Right-Click Context Menu

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| Restore full/classic context menu | Windows 11 truncated context menu hides essential options behind "Show more options"; single most-requested Win11 power user tweak | LOW | Registry: `HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32` default=(empty). **WARNING: Microsoft noted this as deprecated in 24H2 -- needs per-build validation. May need ExplorerPatcher as fallback.** |

#### 4. File Explorer Cleanup

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| Show file extensions | Hidden by default; dangerous for security and developer workflow | LOW | Registry: `HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced` HideFileExt=0 |
| Show hidden files | Power users need to see dotfiles and hidden configs | LOW | Same key, Hidden=1 |
| Remove Gallery from navigation pane | Unnecessary clutter for most workflows | LOW | Registry key removal; may return after updates on Home edition |
| Remove Home from navigation pane | Clutters Explorer, nobody uses it when you open to This PC | LOW | Registry key modification |
| Remove OneDrive from navigation pane | Phantom entry persists even after OneDrive removal | MEDIUM | Registry: modify `{018D5C66-4533-4307-9B53-224DE2ED1FE6}` key |
| Set default Explorer open location to This PC | Open to "This PC" instead of Home | LOW | Registry: `LaunchTo=1` under Explorer\Advanced |
| Disable folder type auto-detection | Explorer auto-detects "media" folders and changes layout, breaking consistency | LOW | Registry tweak to disable content type detection |

#### 5. Start Menu Cleanup

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| Remove Recommended section | Shows recent files and "suggested" ads; wastes half the Start menu space | MEDIUM | Registry: `HKLM\SOFTWARE\Policies\Microsoft\Windows\Explorer` HideRecommendedSection=1; multiple registry paths needed for full removal. Group Policy available on Pro. 24H2 testing a native toggle. |
| Remove Start menu ads / suggested apps | Microsoft injects app suggestions that look like installed apps | LOW | Registry: `Start_IrisRecommendations=0` under Explorer\Advanced |
| Custom pinned app layout | Replace default grid of garbage with actually-used apps | LOW | Manual after bloatware removal; can script via XML layout on Enterprise |

#### 6. Taskbar Customization

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| Remove Search box (show icon or hide entirely) | Full search bar wastes taskbar space | LOW | Settings > Personalization > Taskbar |
| Remove Task View button | Rarely used, wastes space | LOW | Settings toggle |
| Remove Chat/Teams icon | Nobody asked for this | LOW | Settings toggle |
| Never combine taskbar buttons | Power users want to see each window separately with labels | LOW | **Native in 23H2+**: Settings > Taskbar behaviors > "Combine taskbar buttons" = Never. No third-party tool needed. |
| Clock on all monitors | Multi-monitor setups need time visible everywhere | LOW | Native in recent builds |
| Left-align taskbar icons | Personal preference for classic layout | LOW | Settings > Taskbar behaviors > Alignment = Left |

#### 7. Program Installation (C: drive apps)

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| Automated bulk install via winget | Core value prop of any setup script | MEDIUM | `winget install --id <pkg> --silent --accept-package-agreements --accept-source-agreements`; winget may need bootstrapping on fresh install (10-15 min wait for Store auto-update, or use asheroto's bootstrap script for immediate availability) |
| Export/import app list | Capture current machine state, reproduce on fresh install | LOW | `winget export -o apps.json` / `winget import -i apps.json`; only covers winget-available packages; edit JSON to remove unwanted entries |
| Silent install flags | No UI popups during batch install | LOW | `--silent` flag; reliability varies per package -- some vendor installers ignore it. Test each package. |
| Driver installation (AMD chipset, NVIDIA GPU, Focusrite, Creative) | Machine won't function properly without drivers | MEDIUM | NVIDIA drivers available via winget (`Nvidia.GeForceExperience`); AMD chipset and audio interfaces typically require manual download. Checklist + download URLs. |

#### 8. Portable App Re-Registration (E: drive programs)

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| PATH environment variable restoration | Portable apps on E:\Utilities need to be findable by system and shell | MEDIUM | PowerShell: `[Environment]::SetEnvironmentVariable('PATH', $newPath, 'User')` or Machine scope. Build PATH from config list of E:\Utilities subdirs. |
| File association restoration | Files should open in correct portable apps (e.g., .vlc, .mkv with VLC from E:) | HIGH | Registry: `HKCU\SOFTWARE\Microsoft\Windows\CurrentVersion\Explorer\FileExts\.<ext>\UserChoice` -- Windows has anti-tampering hash protection on UserChoice. Use **SetUserFTA** tool or **DISM export/import** (`dism /online /Export-DefaultAppAssociations:file.xml`). Most complex piece of the entire project. |
| Windows startup entries | FanControl, HWiNFO, MSI Afterburner, RTSS need to auto-start | MEDIUM | FanControl uses Task Scheduler specifically; others use registry Run keys. Script to create appropriate entries per app. |
| App-specific registry entries | Some portable apps store settings in registry (VS Code, OBS) | HIGH | Export/import specific registry subtrees per application; maintain list of known registry paths. |
| Windows Defender exclusions for portable apps | FanControl.sys (Winring0) flagged as Trojan by Defender as of late 2025 | MEDIUM | `Add-MpPreference -ExclusionPath "E:\Utilities\FanControl"` -- must be done early or FanControl silently fails |

#### 9. Gaming Optimization Basics

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| Disable VBS / Memory Integrity (Core Isolation) | **5-15% FPS loss** in CPU-bound games (Tom's Hardware benchmarked up to 10% on RTX 4090); AMD Ryzen 9 9950X3D showed nearly 20% gap vs Win10 with VBS on | LOW | Settings > Device Security > Core Isolation > Memory Integrity OFF; or registry. This is the single highest-impact gaming tweak on Windows 11. |
| Set power plan to High Performance | Prevents CPU frequency scaling during gaming | LOW | `powercfg -setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c`; for AMD Ryzen 5000+, community consensus is Balanced is fine, but Windows 11 has a known bug causing spotty latency on non-Ultimate plans. Test per system. |
| Enable Game Mode | Prioritizes game processes, already on by default in most builds | LOW | Settings > Gaming > Game Mode; verify it's on |
| Disable unnecessary services (SysMain, DiagTrack, Xbox services) | Background resource consumption affects frametime consistency | LOW | `Set-Service SysMain -StartupType Disabled`; disable Xbox services if not using Xbox. SysMain can cause RAM spikes and disk activity. |
| SystemResponsiveness registry tweak | Controls CPU allocation to background tasks; default 20%, can reduce to 10% | LOW | Registry: `HKLM\SYSTEM\CurrentControlSet\Control\PriorityControl` SystemResponsiveness=10 (decimal). Anything below 10 treated as 20. |
| Win32PrioritySeparation tweak | Boosts foreground task scheduling priority | LOW | Registry: same PriorityControl key, set to 26 (hex). Already common knowledge in gaming optimization. |
| NVIDIA Control Panel optimization | Power Management = Max Performance, Low Latency Mode = Ultra (competitive), Shader Cache = 10GB | MEDIUM | Must be done after GPU driver installation; settings are per-profile. Use NVIDIA Profile Inspector for deeper control. |

#### 10. Configuration Backup/Restore

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| VS Code Settings Sync | Built-in sync via Microsoft/GitHub account; restores settings, extensions, keybindings, snippets, profiles | LOW | Enable in VS Code > sign in; works across machines automatically. Document "sign into VS Code" in checklist. |
| Browser profile sync | Browser sign-in restores bookmarks, extensions, passwords | LOW | Sign into Chrome/Firefox/Edge; natively handled. Checklist item only. |
| Application config file backup | dotfiles, config JSONs, INI files in AppData or app directories | MEDIUM | Script to copy known config paths to backup location on E: drive. Maintain manifest of config file locations per app. |
| NVIDIA profile export/import | GPU settings and per-game profiles need preservation across reinstalls | MEDIUM | Backup: copy `C:\ProgramData\NVIDIA Corporation\Drs\nvdrsdb0.bin, nvdrsdb1.bin, nvdrssel.bin` before reinstall. Or use NVIDIA Profile Inspector export. |
| DISM file association export/import | System-level file association backup | MEDIUM | `dism /online /Export-DefaultAppAssociations:associations.xml`; import on fresh install with matching DISM command. Good for bulk association restore. |

#### 11. Peripheral Software and Manual Steps

| Feature | Why Expected | Complexity | Notes |
|---------|--------------|------------|-------|
| Peripheral software installation checklist | Logitech G Hub, Razer Synapse, SteelSeries GG, Azeron require manual install + account login | MEDIUM | Cannot be fully automated -- require accounts, logins, device detection. Checklist with download URLs. |
| Audio interface setup | Focusrite drivers (DAC), Creative Sound Blaster drivers | MEDIUM | Manufacturer downloads only. Checklist item with direct links. |
| Licensed software checklist | Adobe Creative Cloud, IMatch, Lightroom Classic -- require license activation | LOW | Checklist with serial numbers stored securely (not in repo). |
| WoW dev environment prerequisites | Lua runtime, AHK v2, Node.js, Python, C++ build tools | MEDIUM | Most installable via winget; document specific versions needed. |

### Differentiators (Competitive Advantage)

Features that go beyond basic debloat tools. These make the difference between "I ran Win11Debloat" and "I have a fully reproducible, version-controlled system state."

| Feature | Value Proposition | Complexity | Notes |
|---------|-------------------|------------|-------|
| Idempotent PowerShell scripts | Safe to run multiple times; detect current state before making changes; no double-application side effects | HIGH | Check registry values before setting, check service state before disabling, check if app already removed. Every function is check-then-apply. |
| Multi-machine config with overrides | Same base config for both desktops with per-machine overrides for hardware differences | MEDIUM | Config file pattern: `base.json` + machine-name overlay. `$env:COMPUTERNAME` detection. Only split when differences actually emerge. |
| WinGet DSC (Desired State Configuration) YAML manifests | Declarative, idempotent machine state definition; Microsoft's official future direction | HIGH | `winget configure -f config.yaml`; uses PowerShell DSC 3.0; bleeding edge but inherently idempotent. Wait for stabilization before adopting. |
| Registry backup per-component | Export specific registry subtrees before each change category; atomic restore if something breaks | MEDIUM | `reg export` per key; version-controlled .reg files in repo |
| Scheduled task for post-update remediation | Windows updates re-enable telemetry, re-install Copilot, reset context menu, restore Bing search; auto-fix after updates | HIGH | Task Scheduler trigger on Event ID 19 (Windows Update installed); run remediation script. Complex to get right without boot loops. |
| NVIDIA Profile Inspector integration | Deep driver-level GPU settings beyond NVIDIA Control Panel; export/import custom profiles for per-game tuning | MEDIUM | Portable tool; profile backup is file copy from DRS directory |
| Game launcher path re-pointing | Steam, Battle.net, Epic on D: drive survive reinstall; need Windows to re-discover library folders | MEDIUM | Steam: add existing steamapps folder as library; Battle.net: re-scan install directory; Epic: more complex path registration in manifest files |
| Windows feature management script | Enable WSL, Windows Sandbox; disable VMP for gaming; toggle as needed for dev vs gaming modes | MEDIUM | `Enable-WindowsOptionalFeature` / `Disable-WindowsOptionalFeature`; VBS/VMP disable = 5-15% FPS gain but reduces security. Explicit tradeoff. |
| Pre-flight validation | Before running setup: verify drive layout, internet available, running as admin, winget available, Windows version compatible | MEDIUM | PowerShell environment checks at script entry; fail fast with clear messages |
| Automatic restore point creation | Create system restore point before any modifications | LOW | `Checkpoint-Computer -Description "Pre-setup-script"` at script start |
| Dry-run / preview mode | Show what changes would be made without applying them | HIGH | Every function checks current state and reports delta; doubles development effort but valuable for trust |

### Anti-Features (Commonly Requested, Often Problematic)

Features that seem good but create problems. Explicitly DO NOT build these.

| Feature | Why Requested | Why Problematic | Alternative |
|---------|---------------|-----------------|-------------|
| Disabling Windows Update entirely | "Updates break things" / "I want control" | Leaves machine vulnerable to exploits; breaks Store apps; cumulative update debt makes future updates catastrophically harder | Delay updates (defer 7-30 days via registry); disable auto-restart; use deferral, not disabling |
| Custom Windows ISO / MicroWin | "Clean install from the start" | Explicitly out of scope per PROJECT.md; complex to maintain; fragile across Windows versions; WinUtil already does this if needed later | Post-install scripts are more maintainable and version-independent |
| Removing Windows Defender / disabling real-time protection | "Antivirus slows gaming" | Modern Defender has **negligible** gaming impact per benchmarks; removing it is a massive security risk; no measurable FPS difference in any reputable test | Add game folders to Defender exclusion list: `Add-MpPreference -ExclusionPath "D:\Games"` |
| "TCP/IP optimization" (Nagle, TCPAckFrequency, TcpNoDelay) | YouTube "optimization guides" promote these heavily | Nagle's algorithm disabling has been **debunked** for modern gaming; TCP autotuning is already optimized in Windows 11; these tweaks are snake oil on modern networks with low latency | Leave network stack defaults; use wired ethernet; configure QoS at router level if needed |
| Disabling all Windows services aggressively | "Disable everything you don't need" | Breaks Windows Update, Store, security features, Bluetooth, printing; causes hard-to-diagnose failures weeks later when something needs a disabled service | Only disable specific, known-safe services (DiagTrack, SysMain, Xbox services if unused); leave everything else alone |
| Timer resolution hacks (1ms global timer via NtSetTimerResolution) | "Reduces input lag" | Increases power consumption significantly; minimal real-world benefit on modern hardware; can cause instability; games that need low timer resolution set their own | Let games manage their own timer resolution; ProcessLasso can do per-app if truly needed |
| Disabling P-States / CPU frequency scaling permanently | "Maximum performance always" | Dramatically increases power and heat; reduces CPU lifespan; minimal benefit because modern Ryzen CPUs boost within 1ms; AMD explicitly designed around dynamic frequency | Use High Performance power plan during gaming; let CPU manage its own states |
| Registry "RAM optimization" tweaks (ClearPageFileAtShutdown, LargeSystemCache, DisablePagingExecutive) | Old guides from Windows XP/7 era still circulate | These tweaks are for 15-year-old Windows versions; modern Windows memory management is sophisticated; these can actively **hurt** performance by disabling prefetch/cache optimizations | Trust Windows memory management; add more RAM if running low |
| Uninstalling Microsoft Store completely | "I never use the Store" | **Required for winget to function** (winget depends on Store infrastructure); breaks UWP app updates; some legitimate apps only available through Store (HEVC codec, Xbox app) | Hide Store from taskbar/Start; don't uninstall it |
| Disabling HPET / bcdedit useplatformclock tweaks | Old "optimization" from pre-2020 forums | Modern Windows uses TSC (Time Stamp Counter) by default, which is faster; HPET tweaks are irrelevant on modern hardware; can cause timing issues and instability | Leave timer hardware defaults alone |
| Running debloat scripts from unknown sources without review | "Just paste this one-liner from Reddit" | Can contain malicious code, overly aggressive removals, or outdated tweaks that break current builds; one user reported Store stopped working, cumulative updates failed, shell behaviors broke | Review every script; use well-known tools (Win11Debloat, WinUtil); write own scripts based on documented registry keys |
| Disabling Hyper-V entirely for gaming | "Hyper-V hurts gaming performance" | VBS/HVCI costs 5-15% FPS (true), but Hyper-V itself is needed for WSL2, Docker, Windows Sandbox; user specifically needs WSL for dev work | Disable **VBS/Memory Integrity** specifically (the actual perf culprit), not Hyper-V itself |
| GUI wrapper for the scripts | "Make it user-friendly" | Over-engineering for a personal tool used by 1 person on 2 machines; PowerShell scripts are the interface; a GUI would double maintenance burden for zero practical benefit | Clear script names, comments, and a README with execution order |
| Full system image backup/restore | "Just restore from image" | Different problem domain; disk imaging tools exist (Macrium, Clonezilla); images are huge and become stale; config-as-code is more maintainable | Scripts + package lists + config files recreate state from scratch |

## Feature Dependencies

```
[Winget Bootstrap]
    +--requires--> [Program Installation via winget]
    +--requires--> [winget export/import]

[Bloatware Removal]
    +--should-run-before--> [Start Menu Customization] (pins are cleaner after removing junk)
    +--should-run-before--> [Taskbar Customization]

[Privacy/Telemetry Hardening]
    +--independent, can run any time-->

[Classic Context Menu]
    +--independent, single registry tweak-->

[File Explorer Cleanup]
    +--independent, registry tweaks-->

[Program Installation (winget)]
    +--requires--> [Winget Bootstrap]
    +--should-run-before--> [Portable App Re-Registration] (some winget packages create associations that portable apps need to override)

[Portable App Re-Registration]
    +--requires--> [PATH restoration] (first -- apps must be findable)
    +--requires--> [File association restoration] (second -- after apps are on PATH)
    +--requires--> [Startup entry creation] (third -- after apps are registered)
    +--enhances--> [Windows Defender Exclusions] (FanControl needs exclusion or it silently fails)

[Gaming Optimization]
    +--requires--> [Driver Installation] (GPU drivers must be installed first)
    +--enhances--> [NVIDIA Profile Import] (restore GPU settings after driver install)
    +--conflicts--> [Full VBS/HVCI enabled] (disable Memory Integrity for FPS, but keep Hyper-V for WSL)

[Configuration Backup/Restore]
    +--requires--> [Programs installed first] (VS Code sync needs VS Code installed)
    +--independent from debloating-->

[Peripheral Software Setup]
    +--requires--> [Driver Installation]
    +--mostly manual / checklist items-->

[Post-Update Remediation]
    +--requires--> [All other tweaks applied first] (needs to know desired state to restore it)
    +--enhances--> [All registry/policy tweaks] (keeps them applied after Windows Update)
```

### Dependency Notes

- **Winget Bootstrap must come first:** On a truly fresh install, winget is not immediately available. The Store auto-updates it in 10-15 minutes, or use asheroto's bootstrap script for immediate access.
- **Bloatware removal before UI customization:** Removing apps gives a clean slate for Start menu pin layout and taskbar cleanup.
- **Drivers before gaming optimization:** NVIDIA Control Panel settings and Profile Inspector require GPU drivers installed.
- **VBS disable is the single highest-impact gaming tweak:** 5-15% FPS and it is a toggle. This conflicts with full virtualization security but user has accepted this tradeoff (PROJECT.md: "aggressive debloating, accepts risk").
- **File associations are the hardest piece:** Windows UserChoice hash protection makes this non-trivial. SetUserFTA or DISM approach required. Plan extra time.
- **Post-update remediation depends on everything:** It restores desired state after Windows Update re-enables things.

## MVP Definition

### Launch With (v1)

Minimum viable setup that gets a machine to "90% functional" per PROJECT.md core value.

- [ ] **Winget bootstrap + bulk program install** -- Core value; gets programs installed in minutes instead of hours
- [ ] **Bloatware removal script** -- Remove preinstalled UWP junk (Candy Crush, TikTok, Clipchamp, etc.) + Copilot, Widgets, Cortana, Bing
- [ ] **Privacy/telemetry hardening** -- Disable telemetry, DiagTrack, advertising ID, activity history, all the basics
- [ ] **UI/QoL registry tweaks** -- Classic context menu, file extensions visible, hidden files, Explorer cleanup (Gallery, Home, OneDrive nav removal), Start menu cleanup, taskbar customization
- [ ] **Gaming optimization basics** -- VBS/Memory Integrity off, power plan, Game Mode, disable unnecessary services, SystemResponsiveness tweak
- [ ] **E: drive portable app PATH restoration** -- Critical for daily workflow; without this, portable apps are invisible to the system
- [ ] **Manual step checklist** -- Drivers, peripherals, licensed software, logins, browser sync, VS Code sync
- [ ] **Automatic restore point** -- Safety net before any modifications

### Add After Validation (v1.x)

Features to add once core scripts are tested and proven stable on both machines.

- [ ] **File association restoration** -- Complex due to UserChoice hash protection; needs SetUserFTA or DISM approach; highest-risk feature
- [ ] **NVIDIA profile export/import** -- Backup and restore GPU settings from DRS directory
- [ ] **Application config backup/restore** -- VS Code extensions list, app-specific configs from AppData
- [ ] **Windows Defender exclusions** -- For FanControl and other flagged portable apps
- [ ] **Startup entry creation** -- Task Scheduler entries for FanControl, HWiNFO, MSI Afterburner, RTSS
- [ ] **Game launcher re-pointing** -- Steam, Battle.net, Epic library path restoration
- [ ] **DNS-over-HTTPS automation** -- Cloudflare 1.1.1.1 DoH configuration script
- [ ] **Per-component registry backup** -- Export before each change category, store in repo

### Future Consideration (v2+)

Features to defer until core is battle-tested across multiple reinstalls.

- [ ] **WinGet DSC YAML manifests** -- Wait for DSC 3.0 to mature; plain scripts work fine now
- [ ] **Post-update remediation scheduled task** -- Complex; needs thorough testing to avoid boot loops or excessive re-application
- [ ] **Dry-run / preview mode** -- Doubles development effort for every function; valuable but expensive
- [ ] **Multi-machine config overlays** -- Start with single config; add machine-specific overrides only when divergence proves necessary
- [ ] **Pre-flight validation** -- Environment checks at script entry; nice-to-have safety feature
- [ ] **Windows feature toggle script** -- Enable/disable WSL, Sandbox, VMP for dev-vs-gaming mode switching

## Feature Prioritization Matrix

| Feature | User Value | Implementation Cost | Priority |
|---------|------------|---------------------|----------|
| Winget bootstrap + bulk install | HIGH | MEDIUM | P1 |
| Bloatware removal (UWP apps + Copilot/Widgets/Cortana/Bing) | HIGH | LOW | P1 |
| Privacy/telemetry hardening | HIGH | LOW | P1 |
| Classic context menu restoration | HIGH | LOW | P1 |
| File Explorer cleanup (extensions, hidden, Gallery, Home removal) | HIGH | LOW | P1 |
| Start menu cleanup (Recommended, ads, suggestions) | HIGH | LOW | P1 |
| Taskbar customization (search, never combine, alignment) | MEDIUM | LOW | P1 |
| VBS/Memory Integrity disable | HIGH | LOW | P1 |
| Power plan + Game Mode configuration | MEDIUM | LOW | P1 |
| E: drive PATH restoration | HIGH | MEDIUM | P1 |
| Manual step checklist document | HIGH | LOW | P1 |
| Automatic restore point creation | MEDIUM | LOW | P1 |
| Service optimization (SysMain, DiagTrack, Xbox) | MEDIUM | LOW | P1 |
| File association restoration | HIGH | HIGH | P2 |
| NVIDIA profile backup/restore | MEDIUM | MEDIUM | P2 |
| App config backup/restore manifest | MEDIUM | MEDIUM | P2 |
| Startup entry creation (FanControl, HWiNFO, etc.) | MEDIUM | MEDIUM | P2 |
| Windows Defender exclusions | MEDIUM | LOW | P2 |
| Game launcher re-pointing (Steam, Battle.net, Epic) | MEDIUM | MEDIUM | P2 |
| DNS-over-HTTPS setup script | LOW | LOW | P2 |
| Per-component registry backup | MEDIUM | MEDIUM | P2 |
| NVIDIA Control Panel optimization script | MEDIUM | MEDIUM | P2 |
| WinGet DSC manifests | MEDIUM | HIGH | P3 |
| Post-update remediation task | MEDIUM | HIGH | P3 |
| Dry-run / preview mode | LOW | HIGH | P3 |
| Multi-machine config overlays | LOW | MEDIUM | P3 |
| Pre-flight validation | MEDIUM | MEDIUM | P3 |
| Windows feature toggle (dev vs gaming) | LOW | MEDIUM | P3 |

**Priority key:**
- P1: Must have for launch -- the "90% functional" baseline
- P2: Should have, add once core is stable and tested
- P3: Nice to have, future consideration after multiple successful reinstalls

## Competitor Feature Analysis

| Feature | Win11Debloat | Chris Titus WinUtil | O&O ShutUp10++ | Our Approach |
|---------|-------------|-------------------|----------------|--------------|
| Bloatware removal | Full auto, curated list | GUI toggles, comprehensive | N/A (privacy only) | Own PowerShell script with explicit, version-controlled app list |
| Telemetry disable | Comprehensive | Comprehensive | Best-in-class granularity (200+ toggles) | Own scripts for core items; O&O for edge cases. Document every change. |
| App installation | N/A | Built-in via winget GUI selection | N/A | winget JSON export/import; version-controlled package list |
| Registry tweaks | Pre-bundled common tweaks | Pre-bundled presets | N/A | Individual `.ps1` functions per tweak; documented and reversible |
| Gaming optimization | Basic (context menu, mouse accel off) | Basic power plan toggle | N/A | **Deep**: VBS, power plan, NVIDIA profiles, SystemResponsiveness, service disable, game launcher restoration |
| Portable app re-registration | N/A | N/A | N/A | **UNIQUE** -- PATH, file associations, startup entries for E: drive apps |
| Multi-machine support | N/A | N/A | N/A | **UNIQUE** -- config overlays for two desktops |
| Idempotent execution | Partially (some checks) | Partially (GUI state) | Yes (toggles save state) | **Fully idempotent** by design; check-before-change pattern in every function |
| ISO creation | N/A | MicroWin feature | N/A | Out of scope (post-install focus per PROJECT.md) |
| Version controlled state | User must fork repo | User must fork repo | N/A | **UNIQUE** -- git repo with documented changes; reproducible state |
| Post-update repair | N/A | N/A | Can re-apply settings | **UNIQUE** -- scheduled task to reapply after Windows Update (v2+) |
| AI feature removal | Copilot, Recall, Click to Do | Copilot removal | N/A | Copilot removal; Recall and Click to Do as needed per build |
| Config backup/restore | N/A | N/A | Export/import own settings | NVIDIA profiles, file associations via DISM, app config manifests |

## Sources

- [Win11Debloat - Raphire](https://github.com/Raphire/Win11Debloat) -- 39,100+ GitHub stars, most popular debloat PowerShell script (MEDIUM confidence)
- [WinUtil - Chris Titus Tech](https://github.com/ChrisTitusTech/winutil) -- 46,800+ stars, 30M+ runs, comprehensive Windows utility (MEDIUM confidence)
- [O&O ShutUp10++](https://www.oo-software.com/en/shutup10) -- Privacy-focused toggle tool, best granularity (MEDIUM confidence)
- [Windows 11 Latency Optimization - NicholasBly](https://github.com/NicholasBly/Windows-11-Latency-Optimization) -- Gaming latency registry tweaks (LOW confidence, needs per-system validation)
- [Tom's Hardware VBS Benchmarks](https://www.tomshardware.com/news/windows-vbs-harms-performance-rtx-4090) -- 5-10% FPS impact from VBS, tested with RTX 4090 (HIGH confidence, primary benchmark source)
- [TheFPSReview - Ryzen 9950X3D VBS Impact](https://www.thefpsreview.com/2025/03/13/amd-ryzen-9-9950x3d-delivers-nearly-20-uplift-in-performance-on-windows-10-vs-windows-11-vbs-in-new-gaming-benchmarks/) -- Nearly 20% FPS gap with VBS on AMD (MEDIUM confidence)
- [Microsoft Learn - winget documentation](https://learn.microsoft.com/en-us/windows/package-manager/winget/) -- Official winget docs (HIGH confidence)
- [Microsoft Learn - WinGet Configuration (DSC)](https://learn.microsoft.com/en-us/windows/package-manager/configuration/) -- Official DSC docs (HIGH confidence)
- [Microsoft Learn - winget export](https://learn.microsoft.com/en-us/windows/package-manager/winget/export) -- Export command docs (HIGH confidence)
- [Microsoft Learn - winget import](https://learn.microsoft.com/en-us/windows/package-manager/winget/import) -- Import command docs (HIGH confidence)
- [Microsoft Learn - Classic Context Menu](https://learn.microsoft.com/en-us/answers/questions/2287432/) -- Registry method; noted deprecated in 24H2 (MEDIUM confidence)
- [Microsoft Learn - File Association Export/Import](https://learn.microsoft.com/en-us/windows-hardware/manufacture/desktop/export-or-import-default-application-associations) -- DISM approach (HIGH confidence)
- [Microsoft Learn - Application Registration](https://learn.microsoft.com/en-us/windows/win32/shell/app-registration) -- Win32 app registration docs (HIGH confidence)
- [Cloudflare 1.1.1.1 docs](https://developers.cloudflare.com/1.1.1.1/setup/windows/) -- DoH setup guide (HIGH confidence)
- [Overclock.net - Ryzen Custom Power Plans](https://www.overclock.net/threads/ryzen-custom-power-plans-for-windows-10-11-snappy-lowpower-highpower.1776353/) -- Community power plan discussion for Ryzen (LOW confidence, needs testing per system)
- [Eleven Forum - Services to Disable](https://www.elevenforum.com/t/services-to-disable-in-windows-11.3055/) -- Community wisdom on safe service disabling (MEDIUM confidence)
- [XDA - Windows debloat myths](https://www.xda-developers.com/windows-debloat-myths-slow-pc/) -- Debunking snake oil optimizations (MEDIUM confidence)
- [Windows Forum - Debloating breaks updates](https://windowsforum.com/threads/debloating-windows-11-why-a-cleaner-pc-can-break-updates.383570/) -- Cautionary tale about overly aggressive debloating (MEDIUM confidence)
- [NVIDIA Profile Inspector](https://github.com/NVIDIA-Profile-Inspector-Ver3-5) -- Deep GPU profile management tool (MEDIUM confidence)
- [VS Code Settings Sync docs](https://code.visualstudio.com/docs/configure/settings-sync) -- Official VS Code sync documentation (HIGH confidence)
- [Hone.gg - Windows 11 Gaming Optimization](https://hone.gg/blog/optimize-windows-11-for-gaming/) -- Gaming optimization guide (MEDIUM confidence)
- [FanControl Releases - Rem0o](https://github.com/Rem0o/FanControl.Releases) -- FanControl with HWiNFO plugin (MEDIUM confidence)

---
*Feature research for: Windows fresh install setup / post-install automation for gaming power user desktops*
*Researched: 2026-02-22*
