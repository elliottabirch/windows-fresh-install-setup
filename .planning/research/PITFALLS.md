# Pitfalls Research

**Domain:** Windows fresh install setup automation (debloating, registry tweaks, program re-registration, gaming optimization)
**Researched:** 2026-02-22
**Confidence:** MEDIUM-HIGH (multiple sources corroborate most findings; some hardware-specific claims are inherently variable)

## Critical Pitfalls

### Pitfall 1: Removing Microsoft Store Breaks winget and App Dependencies

**What goes wrong:**
Removing the Microsoft Store (a common aggressive debloating target) breaks winget, because winget depends on `Microsoft.UI.Xaml.2.7+` and the `Microsoft.DesktopAppInstaller` package, both of which are distributed through the Store. Additionally, many UWP framework dependencies (VCLibs, .NET Native runtime) are serviced through the Store. Without it, winget cannot install or update packages, and some desktop apps that silently depend on Store-distributed runtimes stop functioning.

**Why it happens:**
The Store looks like bloat -- it pushes ads, has a bad reputation, and most power users install software via winget or direct downloads. But Microsoft has deeply coupled winget's own distribution and dependency resolution to the Store infrastructure. Removing the Store removes the dependency chain that winget needs.

**How to avoid:**
- NEVER remove the Microsoft Store. Disable its auto-launch, remove promoted apps, and hide it from the taskbar, but keep the Store itself installed.
- If you must remove Store *apps*, use `Get-AppxPackage` to remove individual apps, not the Store framework itself.
- Test winget functionality after any debloating step: `winget list` should work without errors.

**Warning signs:**
- `winget install` fails with dependency errors mentioning `Microsoft.UI.Xaml`
- `Add-AppxPackage` fails for any package
- UWP apps like Calculator, Photos, or Snipping Tool stop launching

**Phase to address:**
Debloating phase -- must establish a "never remove" list before executing any removal scripts.

---

### Pitfall 2: Removing Edge / Edge WebView2 Breaks Dozens of Applications

**What goes wrong:**
Removing Microsoft Edge also removes or breaks Edge WebView2 Runtime, which is a rendering engine used by Microsoft Office, Teams, Widgets, WhatsApp Desktop, many Electron-based apps, and even some Windows system components (Settings app panels). After removal, apps that use WebView2 crash, show blank panels, or refuse to launch entirely. Unlike the browser itself, WebView2 Runtime does NOT auto-reinstall when removed.

**Why it happens:**
Edge is the most hated preinstalled app, so it is the #1 debloating target. But Microsoft embedded WebView2 as a system dependency for rendering web content in desktop apps. The browser and the runtime are technically separate but bundled together -- removing Edge via aggressive methods often takes WebView2 with it.

**How to avoid:**
- Do NOT remove Microsoft Edge. Instead: unpin it, change default browser, disable Edge's background processes, and remove Edge from startup.
- If you absolutely must remove Edge browser, verify WebView2 Runtime is still installed independently: `Get-AppxPackage *WebView*` or check Programs and Features.
- WebView2 can be installed standalone from https://developer.microsoft.com/en-us/microsoft-edge/webview2/ if accidentally removed.

**Warning signs:**
- Widgets panel shows blank/broken content
- Office apps show blank dialogs or crash when opening web-based features
- Any app that previously showed embedded web content now shows errors

**Phase to address:**
Debloating phase -- Edge must be on the "never remove" list. Cosmetic hiding only.

---

### Pitfall 3: Disabling Windows Update Services Causes Cascading Failures

**What goes wrong:**
Disabling Background Intelligent Transfer Service (BITS), Windows Update Medic Service, Delivery Optimization, or the Windows Update service itself causes cumulative updates to fail silently, download partway and roll back, or stop entirely. Over time, the system falls behind on security patches and driver updates. Worse, some debloat tools disable these services as part of "telemetry removal" because these services also handle telemetry data transfer.

**Why it happens:**
Telemetry and Windows Update share infrastructure (BITS, Delivery Optimization). Debloat tools that target telemetry often disable these shared services without understanding the dependency. Additionally, some "optimization" guides recommend disabling Windows Update to prevent forced restarts, inadvertently blocking all updates.

**How to avoid:**
- NEVER disable BITS, Windows Update, or Windows Update Medic Service.
- Delivery Optimization can be safely configured to "LAN only" (disable internet-based P2P) without breaking updates.
- For telemetry reduction, use Group Policy / registry settings that reduce telemetry *level* (set to "Required"/"Security") rather than disabling the transport services.
- Connected User Experiences and Telemetry (DiagTrack) service can be safely disabled -- it handles telemetry reporting, not Windows Update.

**Warning signs:**
- Windows Update shows "Error" or "Something went wrong" when checking for updates
- Updates download but roll back after restart
- `Get-Service BITS | Select Status` shows "Stopped" or "Disabled"

**Phase to address:**
Debloating phase -- telemetry reduction must be separate from update-related services.

---

### Pitfall 4: Windows Updates Silently Re-enable Disabled Settings

**What goes wrong:**
After applying debloating tweaks, registry modifications, and service disablement, a Windows feature update (e.g., 23H2 to 24H2) or even certain cumulative updates will silently re-enable telemetry services, reset default browser to Edge, restore Copilot/Widgets, re-enable Bing in Start Menu search, and undo Group Policy changes. The user thinks their system is still configured, but it has reverted to Microsoft defaults.

**Why it happens:**
Microsoft's update process treats the default Windows configuration as the "correct" state. Feature updates essentially perform an in-place upgrade that rewrites many configuration areas. Microsoft has been increasingly aggressive about overriding user customizations, particularly around telemetry, default apps, and advertising features.

**How to avoid:**
- Design all scripts to be **idempotent and re-runnable**. After every major Windows update, the user should be able to re-run the setup scripts to re-apply all tweaks.
- Use `Set-ItemProperty` (idempotent) instead of `New-ItemProperty` (fails if exists) for registry operations.
- Create a verification/audit script that checks current state against desired state and reports drift.
- Document which tweaks are known to survive updates vs. which need reapplication.
- Consider using Local Group Policy (gpedit.msc) for settings that survive updates better than raw registry edits.

**Warning signs:**
- After a Windows update, Bing results reappear in Start Menu search
- Copilot icon returns to the taskbar
- Default browser has changed back to Edge
- Telemetry services are running again

**Phase to address:**
Core architecture decision -- idempotency and drift detection must be designed from the start, not bolted on later.

---

### Pitfall 5: Disabling Windows Defender/Firewall/SmartScreen Creates Unacceptable Security Exposure

**What goes wrong:**
Some debloating guides and "gaming optimization" tutorials recommend disabling Windows Defender, Windows Firewall, and SmartScreen for "performance gains." This removes the only security layer on a fresh install, leaving the system completely exposed to malware, drive-by downloads, and network attacks during the critical period when the user is downloading and installing dozens of programs from the internet.

**Why it happens:**
Windows Defender has a reputation for high CPU usage during game installs and scans. SmartScreen blocks downloads of unsigned or uncommon software (which includes many utilities, game mods, and development tools). Users conflate annoyance with performance impact and disable everything.

**How to avoid:**
- NEVER disable Windows Defender or Windows Firewall entirely.
- For gaming: add game directories (D:\Games, Steam library folders) as Defender exclusions instead of disabling Defender globally.
- For SmartScreen: keep it enabled but set to "Warn" mode rather than "Block" -- you can still approve legitimate downloads.
- For development tools: add development directories (E:\Code, E:\Utilities) as Defender exclusions.
- Quantify: Defender's real-time scanning overhead on modern hardware (Ryzen 5000+/7000+) is negligible (<1% FPS impact in games). The "performance gain" from disabling it is unmeasurable in practice.

**Warning signs:**
- Security Center shows red/yellow warnings
- "Virus & Threat Protection" shows "Your IT administrator has limited access"
- No security software running at all during fresh install setup

**Phase to address:**
Debloating phase AND gaming optimization phase -- must explicitly document that Defender stays enabled, with targeted exclusions for performance-sensitive directories.

---

### Pitfall 6: "Gaming Optimization" Snake Oil That Does Not Improve Performance

**What goes wrong:**
Users apply popular "gaming optimizations" that provide zero measurable benefit or are actively harmful. The most common snake oil includes:

1. **Disabling Spectre/Meltdown mitigations**: Provides ~2-4% performance gain in synthetic benchmarks but is virtually unmeasurable in actual games. Exposes the system to speculative execution attacks exploitable via JavaScript in any browser tab.
2. **HPET (High Precision Event Timer) changes**: Results are entirely hardware-dependent. On modern AMD Ryzen systems with TSC (Time Stamp Counter) as the default timer, toggling HPET has zero effect because HPET is already not the active timer source.
3. **Timer resolution hacks (SetTimerResolution to 0.5ms)**: Only affects scheduling granularity, not game frame timing. Modern games handle their own timing. This can increase power consumption and reduce battery life (irrelevant for desktops but still pointless).
4. **Disabling Game Mode**: Microsoft Game Mode actually helps by preventing Windows Update from downloading during gaming and reducing background process priority. Disabling it removes these protections.
5. **Disabling fullscreen optimizations**: Was useful in early Windows 10 builds. On current Windows 11, FSO actually *improves* frame pacing and enables features like Auto HDR and VRR. Disabling it is counterproductive.
6. **SSD defragmentation**: SSDs should NEVER be defragmented. TRIM is handled automatically. Defragmenting an SSD reduces its lifespan with zero performance benefit.
7. **Disabling Superfetch/SysMain on SSD systems**: Was relevant when HDDs were common. On SSD-only systems, SysMain's overhead is negligible and its prefetching can slightly improve app launch times.

**Why it happens:**
YouTube thumbnails with "500% FPS BOOST" get clicks. Confirmation bias makes users perceive improvement after making changes. Benchmarking methodology is poor (no controlled before/after testing, margin-of-error results reported as gains).

**How to avoid:**
- For NVIDIA GPU systems: focus on NVIDIA Control Panel settings (power management mode, texture filtering, shader cache) -- these have real, measurable impact.
- For AMD CPU systems: ensure PBO (Precision Boost Overdrive) is enabled in BIOS, DOCP/EXPO is set for RAM, and chipset drivers are installed -- these are the actual performance levers.
- Windows Game Mode: leave it ON.
- Fullscreen optimizations: leave them ON for Windows 11.
- Only apply tweaks that are measurable with CapFrameX or PresentMon before/after testing.

**Warning signs:**
- Script includes `bcdedit /set disabledynamictick yes`
- Script modifies HPET settings via `bcdedit /deletevalue useplatformclock`
- Script disables Spectre mitigations via `FeatureSettingsOverride` registry keys
- Script applies "ultimate performance" power plan without understanding it prevents CPU downclocking (increases idle power/heat for zero gaming benefit)

**Phase to address:**
Gaming optimization phase -- must have a "verified tweaks only" policy with citations for each optimization's actual measured impact.

---

### Pitfall 7: Registry Tweaks That Break on Windows Version Changes

**What goes wrong:**
Registry tweaks that work on one Windows version silently fail or cause breakage on another. The most prominent example: the classic right-click context menu hack (`HKCU\Software\Classes\CLSID\{86ca1aa0-34aa-4e8b-a509-50c905bae2a2}\InprocServer32`) was deprecated in Windows 11 24H2 and no longer works. Similarly, the classic Alt+Tab registry hack was removed in 24H2. Tweaks targeting Win10-specific registry paths fail silently on Win11, and Win11-specific tweaks can cause errors on Win10.

**Why it happens:**
Registry paths, Group Policy support, and shell behavior change between major Windows versions and even between feature updates within the same version. Microsoft actively removes "escape hatches" that let users revert to old UI behaviors. Scripts that hardcode a tweak without version-checking will apply broken changes.

**How to avoid:**
- Every registry tweak must include a **version guard**: check `[System.Environment]::OSVersion.Version` or `(Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').DisplayVersion` before applying.
- For the classic context menu specifically: on 24H2+, use Windhawk or ExplorerPatcher as third-party alternatives since the registry method no longer works.
- Maintain a compatibility matrix: document which tweaks work on which Windows versions.
- Test scripts on both Win10 and Win11 since the project targets both desktops.

**Warning signs:**
- A tweak is applied but the UI doesn't change (silent failure)
- Explorer crashes or restarts after applying a registry tweak
- Tweak instructions reference Windows 10 21H2 or earlier

**Phase to address:**
Registry tweaks phase -- every tweak function must include OS version detection and conditional logic.

---

## Moderate Pitfalls

### Pitfall 8: Multi-Drive Program Re-Registration Is Fragile and Incomplete

**What goes wrong:**
After a fresh install, programs installed on E:\Utilities still have their files intact but are "invisible" to Windows. Re-registration requires restoring: (1) PATH entries, (2) file associations, (3) registry entries (HKLM/HKCU uninstall keys, app paths), (4) shell extensions, (5) Start Menu shortcuts, (6) scheduled tasks, and (7) Windows service registrations. Most setup scripts only handle PATH and maybe shortcuts, missing the other five categories. Additionally, file associations in Windows use a `UserChoice` registry key with a cryptographic hash -- you cannot simply write a file association via `reg add`; Windows will ignore unsigned associations.

**Why it happens:**
Each program has a different registration footprint. Some need only PATH (e.g., CLI tools like `ffmpeg`). Others need full registry integration (e.g., OBS Studio for virtual camera, VS Code for "Open with Code" context menu). There is no universal re-registration approach because every program registers differently.

**How to avoid:**
- Categorize E:\Utilities programs into tiers:
  - **PATH-only**: CLI tools that just need to be on PATH (darktable CLI, ffmpeg, etc.)
  - **Reinstall-required**: Programs that need their installer re-run even though files exist on E: (OBS Studio, VS Code, MSI Afterburner) -- the installer detects existing files and re-registers without re-downloading
  - **Portable**: True portable apps that need nothing beyond a shortcut (HWiNFO64 portable, etc.)
  - **Complex**: Programs requiring specific registry restoration (IMatch, licensed software)
- For file associations: use `SetUserFTA` (a Microsoft-sanctioned CLI tool) or `DISM /Export-DefaultAppAssociations` / `DISM /Import-DefaultAppAssociations` rather than raw registry writes.
- Export current working registration state BEFORE the next reinstall using registry exports and association snapshots.

**Warning signs:**
- "Open with" context menu entries are missing for programs on E:\
- Programs on E:\ don't appear in Start Menu search
- File associations point to non-existent C:\ paths
- Programs launch but cannot find their plugins/configs

**Phase to address:**
E:\Utilities re-registration phase -- must audit each program's registration requirements individually before writing scripts.

---

### Pitfall 9: winget Upgrade Reinstalls to C: Instead of Original Location

**What goes wrong:**
When winget upgrades a program that was originally installed to a non-C: drive, it performs a clean install to the default C:\Program Files location instead of upgrading in place. This results in duplicate installations, broken shortcuts, and wasted disk space. The `--location` flag only works for initial install, not upgrades.

**Why it happens:**
winget's upgrade mechanism does not track the original install location. It downloads the latest installer and runs it with default arguments, which default to C:\Program Files. This is a known, long-standing issue (GitHub issue #1570) that has not been resolved.

**How to avoid:**
- For programs that MUST stay on E:\, do NOT manage them through winget upgrades. Either update them manually or use the program's built-in updater.
- Use winget only for C:-installed programs where the default install location is acceptable.
- For portable apps on E:\, use Scoop (which supports custom install directories natively) or manual download scripts rather than winget.
- Document which programs are winget-managed vs. manually-managed.

**Warning signs:**
- Duplicate program entries in "Apps & Features" (one on C:, one on E:)
- Programs suddenly using more C: drive space after running updates
- Shortcuts point to wrong drive after winget upgrade

**Phase to address:**
Package management phase -- must separate programs into "winget-managed (C:)" vs. "manually-managed (E:)" categories.

---

### Pitfall 10: PowerShell Execution Policy Blocks All Scripts on Fresh Install

**What goes wrong:**
On a fresh Windows install, PowerShell's execution policy defaults to `Restricted`, which blocks ALL script execution -- including the setup scripts this project creates. Users encounter the error "File cannot be loaded because running scripts is disabled on this system" and don't know how to proceed. If the very first step of the setup process requires running a PowerShell script, the user is stuck in a chicken-and-egg problem.

**Why it happens:**
Microsoft defaults to `Restricted` on Windows client editions as a safety measure. This is not a security boundary (it is trivially bypassed), but it blocks naive script execution. Most users don't know about execution policies.

**How to avoid:**
- The project's README / bootstrap instructions must start with a **one-liner that works from a fresh install**:
  ```
  Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force
  ```
  Or use the bypass pattern for the initial script:
  ```
  powershell -ExecutionPolicy Bypass -File .\setup.ps1
  ```
- Use `RemoteSigned` (not `Unrestricted`) as the target policy -- it allows local scripts while still blocking unsigned downloaded scripts.
- Consider a bootstrap `.bat` file that sets execution policy and then launches the main PowerShell script, since `.bat` files have no execution policy restrictions.

**Warning signs:**
- User reports "scripts don't run" on fresh install
- Execution policy errors in terminal output
- Script works on the developer's machine but fails on fresh installs

**Phase to address:**
Bootstrap/entry-point phase -- must be the very first thing documented and automated.

---

### Pitfall 11: Aggressive Xbox Component Removal Breaks Game Capture and Overlays

**What goes wrong:**
Removing Xbox Game Bar, Xbox Identity Provider, Xbox Gaming Overlay, or related Xbox packages breaks: built-in screen recording (Win+G), game performance overlay, NVIDIA ShadowPlay integration (which relies on Game Bar hooks), HDR toggling in games, and the "ms-gamingoverlay" protocol handler. After removal, users get persistent "You need a new app to open this ms-gamingoverlay link" popups in games.

**Why it happens:**
"Xbox" components sound like bloat for non-Xbox users. But Microsoft integrated game capture, performance monitoring, and HDR functionality into the Xbox Game Bar infrastructure. Even if you never own an Xbox, the Game Bar provides Windows gaming features.

**How to avoid:**
- Keep Xbox Game Bar installed. Disable it from launching automatically via Settings > Gaming > Game Bar if you don't want the overlay.
- Safe to remove: Xbox Console Companion, Xbox (the app for managing Xbox console), Xbox Game Speech Window.
- NOT safe to remove: Xbox Game Bar, Xbox Identity Provider, Xbox Gaming Overlay.
- If already removed, re-register with: `Get-AppxPackage Microsoft.XboxGamingOverlay | Foreach {Add-AppxPackage -DisableDevelopmentMode -Register "$($_.InstallLocation)\AppXManifest.xml"}`

**Warning signs:**
- "ms-gamingoverlay" error popups when launching games
- Win+G does nothing
- NVIDIA overlay/ShadowPlay stops working
- HDR toggle disappears from game settings

**Phase to address:**
Debloating phase -- Xbox components need to be in the "selective removal" category with clear safe/unsafe lists.

---

## Technical Debt Patterns

| Shortcut | Immediate Benefit | Long-term Cost | When Acceptable |
|----------|-------------------|----------------|-----------------|
| Hardcoding registry paths without version checks | Faster script development | Scripts break on next Windows version update | Never -- always version-guard |
| Using `Remove-AppxPackage` without `-AllUsers` flag | Removes for current user | App comes back for new user profiles; inconsistent state | Only if single-user system (acceptable for this project) |
| Not exporting current state before making changes | Faster execution | No rollback path if something breaks | Never -- always export before modifying |
| Disabling services instead of setting to Manual | Immediate resource savings | Service dependencies may fail; harder to diagnose | Only for services confirmed to have no dependents |
| Batch-applying all tweaks without checkpoints | One-click setup | If something breaks, unclear which tweak caused it | Never for first run; acceptable for re-runs after individual testing |

## Integration Gotchas

| Integration | Common Mistake | Correct Approach |
|-------------|----------------|------------------|
| winget + Chocolatey coexistence | Installing same package via both, causing duplicates and conflicts | Pick ONE package manager per program. Use winget as primary; Chocolatey only for packages winget lacks |
| winget + Microsoft Store removal | Removing Store breaks winget's dependency resolution | Keep Store installed; remove Store *apps* individually |
| NVIDIA drivers + Windows Update drivers | Windows Update installs older/generic NVIDIA driver over manually installed one | Disable driver updates via Group Policy: `Computer Configuration > Admin Templates > Windows Components > Windows Update > Do not include drivers with Windows Updates` |
| Defender exclusions + E:\ drive programs | Adding E:\ root as exclusion exposes entire drive | Add specific directories: `E:\Utilities\OBS`, `E:\Code`, etc. Never exclude entire drive letters |
| File associations + Windows UserChoice hash | Writing HKCU file associations via `reg add` -- Windows ignores unsigned entries | Use `SetUserFTA.exe` or `DISM /Import-DefaultAppAssociations` which handle the hash correctly |

## Security Mistakes

| Mistake | Risk | Prevention |
|---------|------|------------|
| Disabling Defender "temporarily" during setup and forgetting to re-enable | System permanently unprotected; malware infection during vulnerable setup period | Never disable Defender. Add exclusions for specific scan-heavy directories instead |
| Disabling SmartScreen globally | Removes protection against malicious downloads during the exact time you're downloading dozens of programs | Set SmartScreen to "Warn" mode instead of "Off"; bypass individual downloads as needed |
| Disabling UAC entirely | Any program runs with admin rights silently; malware gets full system access | Keep UAC enabled. Set to "Don't dim desktop" if the dimming is annoying, but keep the prompt |
| Disabling Windows Firewall for "gaming performance" | System exposed to network attacks; zero measurable latency improvement in games | Never disable firewall. If a specific game needs a port, create an inbound rule for that program only |
| Storing setup scripts with embedded credentials/license keys in a public repo | Credential exposure | Use environment variables or a local `.secrets` file in `.gitignore` for any sensitive values |
| Disabling Spectre/Meltdown mitigations | Exposes CPU to speculative execution attacks via browser JavaScript, with only ~2-4% synthetic performance gain | Keep mitigations enabled. The security risk vastly outweighs the unmeasurable gaming benefit |

## "Looks Done But Isn't" Checklist

- [ ] **Debloating:** Microsoft Store still functional -- verify `winget list` works after debloating
- [ ] **Debloating:** Windows Update still works -- verify `Get-WindowsUpdate` or check Settings > Windows Update after debloating
- [ ] **Registry tweaks:** Classic context menu actually appears -- verify by right-clicking a file (24H2 broke the registry method)
- [ ] **File associations:** Associations survive a reboot -- some association methods are session-only
- [ ] **PATH modifications:** PATH changes are in System environment, not just current session -- verify with `[System.Environment]::GetEnvironmentVariable('PATH', 'Machine')`
- [ ] **E:\ program re-registration:** Programs appear in Start Menu search -- not just launchable from file explorer
- [ ] **Defender exclusions:** Exclusions persist after Defender update -- verify in Windows Security > Virus & Threat Protection > Exclusions
- [ ] **Service disablement:** Services stay disabled after reboot -- some services auto-recover; check with `Get-Service <name> | Select StartType`
- [ ] **Driver installation:** GPU driver is the manually installed version, not the Windows Update generic version -- check NVIDIA Control Panel > System Information
- [ ] **winget packages:** All packages installed to correct drive -- verify install locations for programs that should be on C: vs. E:

## Recovery Strategies

| Pitfall | Recovery Cost | Recovery Steps |
|---------|---------------|----------------|
| Broke Windows Update by disabling services | LOW | Re-enable BITS, Windows Update, and Medic services: `Set-Service -Name wuauserv -StartupType Automatic; Start-Service wuauserv` then `sfc /scannow` and `DISM /Online /Cleanup-Image /RestoreHealth` |
| Removed Microsoft Store | MEDIUM | Reinstall via PowerShell: `Get-AppxPackage -AllUsers Microsoft.WindowsStore \| Foreach {Add-AppxPackage -Register "$($_.InstallLocation)\AppXManifest.xml" -DisableDevelopmentMode}` or re-register from install media |
| Removed Edge WebView2 | LOW | Download standalone WebView2 Runtime installer from Microsoft and install |
| Registry tweak caused Explorer crash loop | MEDIUM | Boot to Safe Mode, run `regedit`, navigate to the problematic key and delete it. If unknown which key, restore from exported `.reg` backup |
| Disabled Defender and got infected | HIGH | Boot from Windows install USB, run offline scan. May require full reinstall if rootkit. This is why you never disable Defender |
| winget upgraded E:\ app to C:\ | LOW | Uninstall the C:\ copy via `winget uninstall`, then update the E:\ copy manually or via its built-in updater |
| File associations broken after debloating | MEDIUM | Reset all associations: Settings > Apps > Default Apps > Reset. Then re-apply desired associations using SetUserFTA |
| Classic context menu hack stopped working after 24H2 | LOW | Install Windhawk with the "Explorer Context Menu Classic" mod, or use ExplorerPatcher |

## Pitfall-to-Phase Mapping

| Pitfall | Prevention Phase | Verification |
|---------|------------------|--------------|
| Store removal breaks winget | Debloating | `winget list` succeeds after debloating |
| Edge removal breaks WebView2 | Debloating | `Get-AppxPackage *WebView*` returns a package |
| Windows Update services disabled | Debloating (telemetry) | `Get-Service wuauserv,BITS \| Select Name,Status,StartType` shows Running/Automatic |
| Updates revert settings | Core architecture | Run audit script after Windows update; diff against desired state |
| Defender/Firewall disabled | Security hardening | Windows Security shows all green checkmarks |
| Snake oil optimizations | Gaming optimization | Each tweak has a citation for measured impact; no HPET/Spectre/timer resolution changes |
| Registry version incompatibility | Registry tweaks | All tweak functions include `$osVersion = (Get-ItemProperty ...).DisplayVersion` guard |
| E:\ re-registration incomplete | Program re-registration | Each E:\ program appears in Start Menu search AND file associations work |
| winget upgrades to wrong drive | Package management | Document winget-managed vs. manual-managed program lists |
| Execution policy blocks scripts | Bootstrap | README starts with execution policy one-liner; bootstrap.bat exists as alternative |
| Xbox removal breaks game capture | Debloating | Win+G opens Game Bar after debloating |

## Sources

- [Debloating Windows 11: Why a Cleaner PC Can Break Updates](https://windowsforum.com/threads/debloating-windows-11-why-a-cleaner-pc-can-break-updates.383570/) -- MEDIUM confidence
- [4 safe ways to debloat Windows 11 without breaking anything](https://www.howtogeek.com/ways-create-bloat-free-windows-11-installation/) -- MEDIUM confidence
- [Chris Titus WinUtil Known Issues](https://winutil.christitus.com/knownissues/) -- HIGH confidence (official project docs)
- [WinUtil in 2026 - Everything That's Changed](https://christitus.com/winutil-in-2026/) -- MEDIUM confidence
- [winget-cli Issue #201: Install directory option](https://github.com/microsoft/winget-cli/issues/201) -- HIGH confidence (official GitHub)
- [winget-cli Issue #1570: Upgrade installs to wrong disk](https://github.com/microsoft/winget-cli/issues/1570) -- HIGH confidence (official GitHub)
- [winget-cli Issue #1861: Microsoft.UI.Xaml dependency](https://github.com/microsoft/winget-cli/issues/1861) -- HIGH confidence (official GitHub)
- [Reg hack to get old context menu no longer works (Eleven Forum)](https://www.elevenforum.com/t/reg-hack-to-get-old-context-menu-no-longer-works.1380/) -- MEDIUM confidence
- [Say Goodbye to Classic Alt+Tab in Windows 11 24H2](https://windowsforum.com/threads/say-goodbye-to-classic-alt-tab-in-windows-11-24h2-no-more-registry-hacks.348668/) -- MEDIUM confidence
- [The Gaming PC Placebo: Real vs Perceived Performance](https://windowsforum.com/threads/the-gaming-pc-placebo-real-vs-perceived-performance-on-windows-10-11.381528/) -- MEDIUM confidence
- [Debunking Windows Gaming Myths 2025](https://windowsforum.com/threads/debunking-windows-gaming-myths-optimize-performance-on-windows-11-in-2025.370371/) -- MEDIUM confidence
- [Microsoft Defender SmartScreen overview (Microsoft Learn)](https://learn.microsoft.com/en-us/windows/security/operating-system-security/virus-and-threat-protection/microsoft-defender-smartscreen/) -- HIGH confidence (official docs)
- [about_Execution_Policies (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_execution_policies?view=powershell-7.5) -- HIGH confidence (official docs)
- [Set-ExecutionPolicy (Microsoft Learn)](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.security/set-executionpolicy?view=powershell-7.5) -- HIGH confidence (official docs)
- [Xbox Game Bar debloat breaking capture (GitHub)](https://github.com/LeDragoX/Win-Debloat-Tools/issues/98) -- HIGH confidence (issue with reproduction steps)
- [Understanding Spectre/Meltdown mitigations performance impact (Microsoft Security Blog)](https://www.microsoft.com/en-us/security/blog/2018/01/09/understanding-the-performance-impact-of-spectre-and-meltdown-mitigations-on-windows-systems/) -- HIGH confidence (official Microsoft)
- [HPET misconceptions (Melody's Tweaks)](https://sites.google.com/view/melodystweaks/misconceptions-about-timers-hpet-tsc-pmt) -- LOW confidence (community source, but technically detailed)
- [Microsoft Edge WebView2 (Microsoft Q&A)](https://learn.microsoft.com/en-us/answers/questions/4340067/microsoft-edge-webview2-do-i-really-need-it) -- HIGH confidence (official Q&A)
- [Windows 11 Privacy Guide: Safe Telemetry Tweaks](https://windowsnews.ai/article/windows-11-privacy-guide-safe-tweaks-to-control-telemetry-without-breaking-your-pc.402513) -- MEDIUM confidence

---
*Pitfalls research for: Windows fresh install setup automation*
*Researched: 2026-02-22*
