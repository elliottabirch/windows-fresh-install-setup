# Game Launcher Library Paths

Configure game launcher library paths to use D:\Games subfolders so game installations live on the
dedicated games drive instead of the system drive. Launchers must complete their initial setup and
login before library paths can be configured. Ensure game launchers are installed first (via winget
from install.psm1 or manually from checklists/manual-installs.md).

Run interactively: `.\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\game-launchers.md`

## 1. Create D:\Games Directory Structure

- **Action:** Open PowerShell and run: `New-Item -Path "D:\Games\Steam", "D:\Games\Battlenet", "D:\Games\Epic" -ItemType Directory -Force`
- **Verify:** Open File Explorer and confirm D:\Games exists with Steam, Battlenet, and Epic subfolders.
- **Notes:** Creates the folder structure if it doesn't already exist. -Force skips errors if folders already exist.

## 2. Steam -- Add Library Folder

- **Action:** Open Steam. Go to Steam (top menu) -> Settings -> Storage. Click the "+" button next to existing drives at the top. Select "D:\Games\Steam" as the new library folder. Set it as the default install location by clicking the three dots (...) next to the new library and selecting "Make Default".
- **Verify:** Steam -> Settings -> Storage shows D:\Games\Steam as a library folder with a star icon (default).
- **Notes:** New game installs will default to D:\Games\Steam. Existing games on C: can be moved: right-click game -> Properties -> Installed Files -> Move install folder.

## 3. Battle.net -- Set Install Location

- **Action:** Open Battle.net launcher. Click the Battle.net icon (top-left) -> Settings -> Downloads. Under "Default Install Directory", click "Change" and select `D:\Games\Battlenet`. Click Done.
- **Verify:** Battle.net Settings -> Downloads shows D:\Games\Battlenet as the default install directory.
- **Notes:** This only affects new installs. Existing games must be moved manually (uninstall + reinstall to new location, or use "Scan for Games" after copying folder). Battle.net also allows per-game install paths during installation.

## 4. Epic Games -- Set Install Location

- **Action:** Open Epic Games Launcher. Click your profile icon (top-right) -> Settings. Scroll down to "INSTALL LOCATION" section. Click "Edit Default Install Location" and select `D:\Games\Epic`. Close Settings.
- **Verify:** Epic Games Settings shows D:\Games\Epic as the default install location.
- **Notes:** New game installs will use this path. Epic does not support moving installed games -- to relocate existing games, uninstall and reinstall to D:\Games\Epic. Some community tools exist for moving Epic games but are not officially supported.
