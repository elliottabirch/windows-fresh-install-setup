# Program Discovery - Current Machine Inventory

**Source:** `winget list` on current Windows host (2026-02-24)
**Purpose:** Review and decide what to auto-install via winget on fresh setup

Mark each with: **Y** (winget auto-install), **C** (checklist/manual), **N** (skip), **E** (E: drive portable)

Items with `[winget: ID]` have confirmed winget IDs and can be automated.
Items with `[no winget]` have no winget ID — manual install or checklist only.

## Browsers
- [ ] Google Chrome `[winget: Google.Chrome.EXE]`
- [ ] Arc `[no winget]`

## Dev Tools
- [ ] Visual Studio Code `[winget: Microsoft.VisualStudioCode]`
- [ ] Visual Studio Community 2022 `[winget: Microsoft.VisualStudio.2022.Community]`
- [ ] Visual Studio Build Tools 2022 `[winget: Microsoft.VisualStudio.2022.BuildTools]`
- [ ] GitHub CLI `[winget: GitHub.cli]`
- [ ] DBeaver Community `[winget: DBeaver.DBeaver.Community]`
- [ ] Node.js `[no winget]` (installed via ARP, consider Volta per CLAUDE.md)
- [ ] Python 3.11 `[winget: Python.Python.3.11]`
- [ ] Python 3.12 `[winget: Python.Python.3.12]`
- [ ] Python 3.14 `[winget: Python.Python.3.14]`
- [ ] Python Launcher `[winget: Python.Launcher]`
- [ ] PowerShell 7 Preview `[winget: Microsoft.PowerShell.Preview]`
- [ ] WinSCP `[winget: WinSCP.WinSCP]`
- [ ] Postman `[no winget]` (user-level install)
- [ ] Postman Agent `[winget: Postman.PostmanAgent]`
- [ ] FileZilla `[no winget]`
- [ ] Java SE Development Kit 8 `[no winget]`
- [ ] Java 8 Runtime `[winget: Oracle.JavaRuntimeEnvironment]`
- [ ] Microsoft Web Deploy 4.0 `[winget: Microsoft.WebDeploy]`
- [ ] Windows SDK AddOn `[no winget]`
- [ ] Microsoft System CLR Types for SQL Server 2019 `[winget: Microsoft.CLRTypesSQLServer.2019]`

## Communication
- [ ] Discord `[no winget]` (user-level install)
- [ ] Slack `[winget: SlackTechnologies.Slack]`
- [ ] Zoom Workplace `[winget: Zoom.Zoom.EXE]`
- [ ] TeamViewer `[winget: TeamViewer.TeamViewer]`

## Productivity / Office
- [ ] 1Password `[winget: AgileBits.1Password]`
- [ ] LibreOffice `[winget: TheDocumentFoundation.LibreOffice]`
- [ ] Quicken `[winget: Quicken.Quicken]`

## AI / LLM
- [ ] Claude `[winget: Anthropic.Claude]`
- [ ] Ollama `[winget: Ollama.Ollama]`

## Media & Photography
- [ ] OBS Studio `[winget: OBSProject.OBSStudio]`
- [ ] VLC `[winget: VideoLAN.VLC]`
- [ ] Adobe Acrobat Reader (64-bit) `[winget: Adobe.Acrobat.Reader.64-bit]`
- [ ] Adobe Creative Cloud `[winget: Adobe.CreativeCloud]`
- [ ] Adobe Lightroom Classic `[no winget]` (installed via Creative Cloud)
- [ ] Adobe Lightroom Downloader `[no winget]`
- [ ] IMatch `[no winget]`
- [ ] Excire Foto `[winget: PRC.ExcireFoto]`
- [ ] FilterPixel `[no winget]` (user-level install)
- [ ] Narrative Select+Edit `[no winget]` (user-level install)
- [ ] darktable `[winget: darktable.darktable]`
- [ ] dupeGuru `[winget: DupeGuru.DupeGuru]`
- [ ] Amazon Photos `[no winget]` (user-level install)
- [ ] Google Drive `[winget: Google.GoogleDrive]`
- [ ] Imaging Edge Webcam (Sony) `[no winget]`
- [ ] Epson Print and Scan `[no winget]` (MSIX)
- [ ] EPSON Scan OCR Component `[winget: EPSON.Scan.OCRComponent]`

## Gaming - Launchers & Platforms
- [ ] Steam `[winget: Valve.Steam]`
- [ ] Epic Games Launcher `[winget: EpicGames.EpicGamesLauncher]`
- [ ] Battle.net `[no winget]`
- [ ] Overwolf `[no winget]`
- [ ] Minecraft Launcher `[no winget]` (MSIX)

## Gaming - WoW / Blizzard Tools
- [ ] WeakAuras Companion `[winget: WeakAuras.WeakAurasCompanion]`
- [ ] Wago Addons `[winget: Wago.Addons]`
- [ ] WowUp-CF `[no winget]` (user-level install)
- [ ] CurseForge `[no winget]` (Overwolf sub-app)
- [ ] TradeSkillMaster Application `[no winget]`
- [ ] RaiderIO `[no winget]` (Overwolf sub-app)
- [ ] Warcraft Logs Companion `[no winget]` (Overwolf sub-app)
- [ ] Archon App Beta `[no winget]` (Overwolf sub-app)

## Gaming - PoE / ARPG Tools
- [ ] Path of Building Community `[winget: PathofBuildingCommunity.PathofBuilding]`
- [ ] ChaosRecipeEnhancer `[winget: ChaosRecipeEnhancer.ChaosRecipeEnhancer]`
- [ ] Exilence Next `[no winget]` (user-level install)
- [ ] Poe Lurker `[no winget]` (user-level install)

## Gaming - Other Tools
- [ ] MetaTFT `[no winget]` (Overwolf sub-app)
- [ ] Porofessor.gg `[no winget]` (Overwolf sub-app)
- [ ] Mobalytics Desktop `[no winget]` (user-level install)
- [ ] MTG Arena `[no winget]`
- [ ] REDlauncher (CD Projekt) `[no winget]` (user-level install)
- [ ] League of Legends (Riot) `[no winget]` (user-level install)
- [ ] Palworld Map `[no winget]` (Overwolf sub-app)

## System Utilities
- [ ] Tailscale `[winget: Tailscale.Tailscale]`
- [ ] WireGuard `[winget: WireGuard.WireGuard]`
- [ ] Parsec `[winget: Parsec.Parsec]`
- [ ] FanControl `[winget: Rem0o.FanControl]`
- [ ] MSI Afterburner `[winget: Guru3D.Afterburner]`
- [ ] RTSS (RivaTuner Statistics Server) `[winget: Guru3D.RTSS]`
- [ ] Core Temp `[winget: ALCPU.CoreTemp]`
- [ ] Wallpaper Engine `[no winget]` (Steam app)
- [ ] Hyper (Vercel terminal) `[winget: Vercel.Hyper]`
- [ ] Raspberry Pi Imager `[winget: RaspberryPiFoundation.RaspberryPiImager]`
- [ ] SanDisk Dashboard `[winget: SanDisk.Dashboard]`
- [ ] VB-Cable (Virtual Audio Cable) `[no winget]`
- [ ] Windows PC Health Check `[winget: Microsoft.WindowsPCHealthCheck]`
- [ ] Autodesk Fusion `[no winget]` (user-level install)

## Peripheral / Hardware Software
- [ ] Logitech G HUB `[winget: Logitech.GHUB]`
- [ ] SteelSeries GG `[winget: SteelSeries.GG]`
- [ ] Razer Synapse `[no winget]`
- [ ] Azeron Software `[no winget]`
- [ ] Sena Bluetooth Device Manager `[no winget]`
- [ ] Apple Devices `[no winget]` (MSIX)
- [ ] L-Connect 3 (Lian Li) `[no winget]`

## Audio / Sound
- [ ] Creative App `[winget: CreativeTechnology.CreativeApp]`
- [ ] Creative Sound Blaster Connect 2 `[no winget]`
- [ ] Creative ALchemy `[no winget]`
- [ ] SXFI Control `[no winget]`
- [ ] SXFI App `[no winget]` (MSIX)
- [ ] Sonic Radar 3 (A-Volute) `[no winget]` (MSIX)
- [ ] Sonic Studio 3 (A-Volute) `[no winget]` (MSIX)
- [ ] Dolby Digital Live Pack `[no winget]`
- [ ] DTS Connect Pack `[no winget]`
- [ ] DTS Sound Unbound `[no winget]` (MSIX)

## Drivers
- [ ] AMD Chipset Software `[no winget]`
- [ ] NVIDIA Graphics Driver `[no winget]`
- [ ] NVIDIA App `[no winget]`
- [ ] NVIDIA PhysX `[winget: Nvidia.PhysX]`
- [ ] NVIDIA HD Audio Driver `[no winget]`
- [ ] Realtek Audio Driver `[no winget]`
- [ ] Realtek Ethernet Controller Driver `[no winget]`
- [ ] Realtek Audio Control `[no winget]` (MSIX)
- [ ] Creative Sound Blaster USB Audio Driver `[no winget]`
- [ ] Creative USB Native ASIO `[no winget]`
- [ ] Marvell FastLinQ Edge Network Adapter `[no winget]`

## ASUS / Motherboard
- [ ] ASUS Framework Service `[no winget]`
- [ ] ASUS Motherboard `[no winget]`
- [ ] AURA Service `[no winget]`
- [ ] AURA lighting effect add-on `[no winget]`
- [ ] AniMe Matrix MB EN `[no winget]`
- [ ] Armoury Crate `[no winget]` (MSIX)
- [ ] ARMOURY CRATE Lite Service `[no winget]`
- [ ] ROG Live Service `[no winget]`
- [ ] ROGFontInstaller `[no winget]`

## Runtimes (usually pulled as dependencies, not installed directly)
- [ ] Microsoft Visual C++ Redistributables (2005-2022, x86+x64) `[winget: various Microsoft.VCRedist.*]`
- [ ] Microsoft .NET Desktop Runtime 6 `[winget: Microsoft.DotNet.DesktopRuntime.6]`
- [ ] Microsoft .NET Desktop Runtime 8 `[winget: Microsoft.DotNet.DesktopRuntime.8]`
- [ ] Microsoft XNA Framework `[winget: Microsoft.XNARedist]`
- [ ] NVIDIA FrameView SDK `[no winget]`
- [ ] Microsoft GameInput `[winget: Microsoft.GameInput]`
- [ ] DirectX `[winget: Microsoft.DirectX]`

---

*Not listed: Steam games (managed by Steam), Windows built-in MSIX apps (Calculator, Camera, etc.), bloatware handled by debloat module, system frameworks (WindowsAppRuntime, UI.Xaml, VCLibs, .NET Native)*
