# Program Discovery - Current Machine Inventory

**Source:** `winget list` on current Windows host (2026-02-24)
**Purpose:** Review and decide what to auto-install via winget on fresh setup

Mark each with: **Y** (winget auto-install), **C** (checklist/manual), **N** (skip), **E** (E: drive portable)

Items with `[winget: ID]` have confirmed winget IDs and can be automated.
Items with `[no winget]` have no winget ID — manual install or checklist only.

## Browsers
- [y ] Google Chrome `[winget: Google.Chrome.EXE]`
- [ n] Arc `[no winget]`

## Dev Tools
- [ y] Visual Studio Code `[winget: Microsoft.VisualStudioCode]`
- [ y] Visual Studio Community 2022 `[winget: Microsoft.VisualStudio.2022.Community]`
- [ y] Visual Studio Build Tools 2022 `[winget: Microsoft.VisualStudio.2022.BuildTools]`
- [ y] GitHub CLI `[winget: GitHub.cli]`
- [ y] DBeaver Community `[winget: DBeaver.DBeaver.Community]`
- [ y] Node.js `[no winget]` (installed via ARP, consider Volta per CLAUDE.md)
- [ n] Python 3.11 `[winget: Python.Python.3.11]`
- [ n] Python 3.12 `[winget: Python.Python.3.12]`
- [ n] Python 3.14 `[winget: Python.Python.3.14]`
- [ n] Python Launcher `[winget: Python.Launcher]`
- [ y] PowerShell 7 Preview `[winget: Microsoft.PowerShell.Preview]`
- [ n] WinSCP `[winget: WinSCP.WinSCP]`
- [ n] Postman `[no winget]` (user-level install)
- [ n] Postman Agent `[winget: Postman.PostmanAgent]`
- [ n] FileZilla `[no winget]`
- [ c] Java SE Development Kit 8 `[no winget]`
- [ y] Java 8 Runtime `[winget: Oracle.JavaRuntimeEnvironment]`
- [ n] Microsoft Web Deploy 4.0 `[winget: Microsoft.WebDeploy]`
- [ n] Windows SDK AddOn `[no winget]`
- [ y] Microsoft System CLR Types for SQL Server 2019 `[winget: Microsoft.CLRTypesSQLServer.2019]`

## Communication
- [ c] Discord `[no winget]` (user-level install)
- [ y] Slack `[winget: SlackTechnologies.Slack]`
- [ n] Zoom Workplace `[winget: Zoom.Zoom.EXE]`
- [ n] TeamViewer `[winget: TeamViewer.TeamViewer]`

## Productivity / Office
- [ y] 1Password `[winget: AgileBits.1Password]`
- [ n] LibreOffice `[winget: TheDocumentFoundation.LibreOffice]`
- [ y] Quicken `[winget: Quicken.Quicken]`

## AI / LLM
- [ y] Claude `[winget: Anthropic.Claude]`
- [ y] Ollama `[winget: Ollama.Ollama]`

## Media & Photography
- [ c] OBS Studio `[winget: OBSProject.OBSStudio]`
- [ c] VLC `[winget: VideoLAN.VLC]`
- [ n] Adobe Acrobat Reader (64-bit) `[winget: Adobe.Acrobat.Reader.64-bit]`
- [ y] Adobe Creative Cloud `[winget: Adobe.CreativeCloud]`
- [ y] Adobe Lightroom Classic `[no winget]` (installed via Creative Cloud)
- [ n] Adobe Lightroom Downloader `[no winget]`
- [ c] IMatch `[no winget]`
- [ n] Excire Foto `[winget: PRC.ExcireFoto]`
- [ n] FilterPixel `[no winget]` (user-level install)
- [ n] Narrative Select+Edit `[no winget]` (user-level install)
- [ y] darktable `[winget: darktable.darktable]`
- [ y] dupeGuru `[winget: DupeGuru.DupeGuru]`
- [ c] Amazon Photos `[no winget]` (user-level install)
- [ n] Google Drive `[winget: Google.GoogleDrive]`
- [ c] Imaging Edge Webcam (Sony) `[no winget]`
- [ n] Epson Print and Scan `[no winget]` (MSIX)
- [ n] EPSON Scan OCR Component `[winget: EPSON.Scan.OCRComponent]`

## Gaming - Launchers & Platforms
- [ y] Steam `[winget: Valve.Steam]`
- [ y] Epic Games Launcher `[winget: EpicGames.EpicGamesLauncher]`
- [ c] Battle.net `[no winget]`
- [ c] Overwolf `[no winget]`
- [ n] Minecraft Launcher `[no winget]` (MSIX)

## Gaming - WoW / Blizzard Tools
- [ n] WeakAuras Companion `[winget: WeakAuras.WeakAurasCompanion]`
- [ n] Wago Addons `[winget: Wago.Addons]`
- [ n] WowUp-CF `[no winget]` (user-level install)
- [ y] CurseForge `[no winget]` (Overwolf sub-app)
- [ n] TradeSkillMaster Application `[no winget]`
- [ y] RaiderIO `[no winget]` (Overwolf sub-app)
- [ y] Warcraft Logs Companion `[no winget]` (Overwolf sub-app)
- [ n] Archon App Beta `[no winget]` (Overwolf sub-app)

## Gaming - PoE / ARPG Tools
- [ n] Path of Building Community `[winget: PathofBuildingCommunity.PathofBuilding]`
- [ n] ChaosRecipeEnhancer `[winget: ChaosRecipeEnhancer.ChaosRecipeEnhancer]`
- [ n] Exilence Next `[no winget]` (user-level install)
- [ n] Poe Lurker `[no winget]` (user-level install)

## Gaming - Other Tools
- [ n] MetaTFT `[no winget]` (Overwolf sub-app)
- [ c] Porofessor.gg `[no winget]` (Overwolf sub-app)
- [ n] Mobalytics Desktop `[no winget]` (user-level install)
- [ n] MTG Arena `[no winget]`
- [ n] REDlauncher (CD Projekt) `[no winget]` (user-level install)
- [ c] League of Legends (Riot) `[no winget]` (user-level install)
- [ n] Palworld Map `[no winget]` (Overwolf sub-app)

## System Utilities
- [ y] Tailscale `[winget: Tailscale.Tailscale]`
- [ n] WireGuard `[winget: WireGuard.WireGuard]`
- [ y] Parsec `[winget: Parsec.Parsec]`
- [ c] FanControl `[winget: Rem0o.FanControl]`
- [ c] MSI Afterburner `[winget: Guru3D.Afterburner]`
- [ c] RTSS (RivaTuner Statistics Server) `[winget: Guru3D.RTSS]`
- [ c] Core Temp `[winget: ALCPU.CoreTemp]`
- [ c] Wallpaper Engine `[no winget]` (Steam app)
- [ n] Hyper (Vercel terminal) `[winget: Vercel.Hyper]`
- [ n] Raspberry Pi Imager `[winget: RaspberryPiFoundation.RaspberryPiImager]`
- [ n] SanDisk Dashboard `[winget: SanDisk.Dashboard]`
- [ n] VB-Cable (Virtual Audio Cable) `[no winget]`
- [ n] Windows PC Health Check `[winget: Microsoft.WindowsPCHealthCheck]`
- [ n] Autodesk Fusion `[no winget]` (user-level install)

## Peripheral / Hardware Software
- [ y] Logitech G HUB `[winget: Logitech.GHUB]`
- [ y] SteelSeries GG `[winget: SteelSeries.GG]`
- [ n] Razer Synapse `[no winget]`
- [ c] Azeron Software `[no winget]`
- [ n] Sena Bluetooth Device Manager `[no winget]`
- [ n] Apple Devices `[no winget]` (MSIX)
- [ c] L-Connect 3 (Lian Li) `[no winget]`

## Audio / Sound
- [ n] Creative App `[winget: CreativeTechnology.CreativeApp]`
- [ c] Creative Sound Blaster Connect 2 `[no winget]`
- [ n] Creative ALchemy `[no winget]`
- [ n] SXFI Control `[no winget]`
- [ n] SXFI App `[no winget]` (MSIX)
- [ n] Sonic Radar 3 (A-Volute) `[no winget]` (MSIX)
- [ n] Sonic Studio 3 (A-Volute) `[no winget]` (MSIX)
- [ n] Dolby Digital Live Pack `[no winget]`
- [ n] DTS Connect Pack `[no winget]`
- [ n] DTS Sound Unbound `[no winget]` (MSIX)

## Drivers
- [ c] AMD Chipset Software `[no winget]`
- [ c] NVIDIA Graphics Driver `[no winget]`
- [ c] NVIDIA App `[no winget]`
- [ c] NVIDIA PhysX `[winget: Nvidia.PhysX]`
- [ c] NVIDIA HD Audio Driver `[no winget]`
- [ c] Realtek Audio Driver `[no winget]`
- [ c] Realtek Ethernet Controller Driver `[no winget]`
- [ c] Realtek Audio Control `[no winget]` (MSIX)
- [ c] Creative Sound Blaster USB Audio Driver `[no winget]`
- [ c] Creative USB Native ASIO `[no winget]`
- [ c] Marvell FastLinQ Edge Network Adapter `[no winget]`

## ASUS / Motherboard
- [ c] ASUS Framework Service `[no winget]`
- [ c] ASUS Motherboard `[no winget]`
- [ c] AURA Service `[no winget]`
- [ c] AURA lighting effect add-on `[no winget]`
- [ n] AniMe Matrix MB EN `[no winget]`
- [ c] Armoury Crate `[no winget]` (MSIX)
- [ c] ARMOURY CRATE Lite Service `[no winget]`
- [ c] ROG Live Service `[no winget]`
- [ c] ROGFontInstaller `[no winget]`

## Runtimes (usually pulled as dependencies, not installed directly)
- [ n] Microsoft Visual C++ Redistributables (2005-2022, x86+x64) `[winget: various Microsoft.VCRedist.*]`
- [n ] Microsoft .NET Desktop Runtime 6 `[winget: Microsoft.DotNet.DesktopRuntime.6]`
- [ n] Microsoft .NET Desktop Runtime 8 `[winget: Microsoft.DotNet.DesktopRuntime.8]`
- [ n] Microsoft XNA Framework `[winget: Microsoft.XNARedist]`
- [ n] NVIDIA FrameView SDK `[no winget]`
- [ n] Microsoft GameInput `[winget: Microsoft.GameInput]`
- [ n] DirectX `[winget: Microsoft.DirectX]`

---

*Not listed: Steam games (managed by Steam), Windows built-in MSIX apps (Calculator, Camera, etc.), bloatware handled by debloat module, system frameworks (WindowsAppRuntime, UI.Xaml, VCLibs, .NET Native)*
