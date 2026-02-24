# WoW Development Prerequisites Checklist

Tools required for World of Warcraft addon development, WeakAuras scripting, and related
automation. All items have winget IDs and can be installed via the interactive checklist runner
or manually with the commands below.

Some of these prerequisites may also appear in `config/packages.json` for bulk install. This
checklist serves as both a standalone guide and a reference for post-install verification steps
that winget cannot automate.

Run interactively: `.\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\wow-dev-prereqs.md`

## 1. Lua Runtime

- **Command:** winget install --id DEVCOM.Lua --exact --accept-source-agreements
- **Action:** Install the Lua runtime for local addon development and testing. This provides lua.exe and the Lua headers for compiling native modules.
- **Verify:** Open a new terminal and run `lua -v` -- it should output the Lua version (e.g. Lua 5.4.x)
- **Notes:** WoW uses a modified Lua 5.1, but having the latest Lua runtime is useful for linting tools (luacheck) and local testing. If lua.exe is not on PATH after install, add the install directory to your system PATH.

## 2. AutoHotkey v2

- **Command:** winget install --id AutoHotkey.AutoHotkey --exact --accept-source-agreements
- **Action:** Install AutoHotkey v2 for keyboard/mouse automation scripts used alongside WoW gameplay (e.g. key remapping, macro sequences).
- **Verify:** Run `AutoHotkey.exe --help` in a terminal, or check Add/Remove Programs for AutoHotkey v2.x
- **Notes:** AutoHotkey v2 is a breaking change from v1 -- scripts are not backwards compatible. Ensure any existing AHK scripts are v2 syntax.

## 3. Volta (Node.js Manager)

- **Command:** winget install --id Volta.Volta --exact --accept-source-agreements
- **Action:** Install Volta, then use it to install the latest LTS Node.js. Volta manages Node.js versions per-project and is the preferred Node.js manager per project conventions (not nvm or direct Node.js install).
- **Verify:** Open a new terminal and run `volta --version` to confirm Volta is installed, then run `volta install node` to install the latest LTS Node.js, then verify with `node --version`
- **Notes:** Per project convention (CLAUDE.md), use Volta instead of installing Node.js directly. Volta pins Node.js versions per-project via package.json, ensuring consistent toolchain across machines. After winget installs Volta, you must run `volta install node` separately to get Node.js.

## 4. Python

- **Command:** winget install --id Python.Python.3.12 --exact --accept-source-agreements
- **Action:** Install Python 3.12 for Windows-side scripting and tools. Also install the Python Launcher for version management.
- **Verify:** Open a new terminal and run `py --list` to see installed Python versions. Also verify `python --version` outputs 3.12.x.
- **Notes:** This is Windows-side Python; WSL2 Python is managed separately via pyenv. Also install the Python Launcher: `winget install --id Python.Launcher --exact --accept-source-agreements` -- the `py` command lets you switch between Python versions on Windows.

## 5. C++ Build Tools (Visual Studio 2022)

- **Command:** winget install --id Microsoft.VisualStudio.2022.BuildTools --exact --accept-source-agreements --override "--passive --wait --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
- **Action:** Install Visual Studio 2022 Build Tools with the C++ desktop development workload. The --override flag selects the VCTools workload with recommended components (MSVC compiler, Windows SDK, CMake tools). The --wait flag is critical -- without it, winget returns immediately while the VS installer continues in the background.
- **Verify:** Open "Developer Command Prompt for VS 2022" from the Start menu and run `cl.exe` -- it should display the MSVC compiler version. Alternatively, run `msbuild --version`.
- **Notes:** The --wait flag ensures winget blocks until the VS installer finishes. Without it, the install appears to complete instantly but is actually still running. This install can take 10-15 minutes depending on network speed. Required for compiling native Node.js addons and Lua C modules.
