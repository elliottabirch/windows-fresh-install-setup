# Peripheral Software Checklist

Install and configure software for gaming peripherals (Logitech, SteelSeries, Azeron).
Each app should be installed and configured before connecting devices for the best experience.
Restore config backups BEFORE first launch to prevent defaults from overwriting your settings.

Run interactively: `.\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\peripherals.md`

## 1. Logitech G Hub

- **Download:** https://www.logitechg.com/en-us/innovation/g-hub.html
- **Action:** Download and install G Hub. BEFORE first launch, restore config from `E:\Backups\LGHUB` to `%LOCALAPPDATA%\LGHUB` (if backup exists) -- this preserves your profiles and RGB settings. Then launch G Hub and sign in with your Logitech account (optional, for cloud sync). Connect Logitech devices via USB or wireless receiver.
- **Verify:** G Hub detects connected devices and shows correct profiles and RGB settings.
- **Notes:** Config location: `%LOCALAPPDATA%\LGHUB` (settings.db, settings.json, profiles). Restoring before first launch prevents the default config from overwriting user settings. Cloud sync via Logitech account is an optional secondary backup.

## 2. SteelSeries GG

- **Download:** https://steelseries.com/gg
- **Action:** Download and install SteelSeries GG. BEFORE first launch, restore config from `E:\Backups\SteelSeries GG` to `%LOCALAPPDATA%\SteelSeries\GG` (if backup exists) -- this preserves your PRISM profiles and key bindings. Launch GG and sign in with your SteelSeries ID (optional, for CloudSync). Connect SteelSeries devices.
- **Verify:** GG detects devices and shows correct PRISM profiles and key bindings.
- **Notes:** Config location: `%LOCALAPPDATA%\SteelSeries\GG\apps\` (PRISM profiles). CloudSync via SteelSeries ID is optional.

## 3. Azeron Software

- **Download:** https://www.azeron.eu/downloads/
- **Action:** Download Azeron software for your keypad model (Cyborg, Cyborg II, or Classic). Install and connect your Azeron device via USB. Import profiles from your backup JSON files (`E:\Backups\Azeron\*.json`) using the built-in Import feature in the app.
- **Verify:** Azeron software detects the keypad and imported profiles show correct key bindings and analog stick settings.
- **Notes:** Azeron uses its own built-in export/import for profiles (JSON files). No AppData backup needed -- the app's export mechanism is the backup method. Keep backup JSON files at `E:\Backups\Azeron\`.
