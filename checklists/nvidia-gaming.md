# NVIDIA Control Panel Gaming Settings

Configure NVIDIA Control Panel for gaming performance on a G-Sync monitor with water-cooled hardware.
These settings apply to the Global Settings profile (not per-game overrides). Per-game overrides can be
configured in Program Settings if needed, but Global Settings cover the common case for all games.
This checklist is triggered by gaming.psm1 after automated Windows tweaks complete.

Run interactively: `.\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\nvidia-gaming.md`

## 1. Open NVIDIA Control Panel

- **Action:** Right-click desktop -> NVIDIA Control Panel (or search for it in Start). Navigate to "Manage 3D settings" -> "Global Settings" tab.
- **Verify:** NVIDIA Control Panel is open with Global Settings selected.
- **Notes:** If NVIDIA Control Panel is missing, ensure GPU drivers are installed (see checklists/drivers.md step 2). Settings here apply to ALL games unless overridden in Program Settings.

## 2. Power Management Mode

- **Action:** Find "Power management mode" in the settings list. Set to "Prefer maximum performance".
- **Verify:** Setting shows "Prefer maximum performance" in the dropdown.
- **Notes:** Prevents the GPU from downclocking during gaming. Safe for water-cooled systems -- no thermal concerns.

## 3. Low Latency Mode

- **Action:** Find "Low Latency Mode" in the settings list. Set to "On".
- **Verify:** Setting shows "On" (not "Ultra" and not "Off").
- **Notes:** Limits pre-rendered frames to reduce input lag. "Ultra" can cause stuttering in some games -- "On" is the recommended balance. Works best with G-Sync.

## 4. Shader Cache Size

- **Action:** Find "Shader Cache Size" in the settings list. Set to "Unlimited".
- **Verify:** Setting shows "Unlimited".
- **Notes:** Allows the driver to cache all compiled shaders. Prevents stutter from shader recompilation in games. Uses disk space (typically 1-5 GB per game) but eliminates hitching.

## 5. Texture Filtering Quality

- **Action:** Find "Texture Filtering - Quality" in the settings list. Set to "High performance".
- **Verify:** Setting shows "High performance".
- **Notes:** Slightly reduces texture filtering quality for better performance. Difference is visually negligible at high resolutions.

## 6. Threaded Optimization

- **Action:** Find "Threaded optimization" in the settings list. Set to "On".
- **Verify:** Setting shows "On".
- **Notes:** Enables multi-threaded shader compilation and driver operations. Beneficial on Ryzen multi-core CPUs.

## 7. Triple Buffering and V-Sync

- **Action:** Find "Triple buffering" and set to "Off". Find "Vertical sync" and set to "Off".
- **Verify:** Both Triple buffering and Vertical sync show "Off".
- **Notes:** G-Sync replaces V-Sync for tear-free gaming. Leaving V-Sync on with G-Sync adds input lag. Triple buffering is only useful with V-Sync so it's disabled too.

## 8. Max Frame Rate / Pre-Rendered Frames

- **Action:** Find "Low Latency Mode" is already set to "On" (step 3 handles this -- it sets max pre-rendered frames to 1 internally). If there is a separate "Maximum pre-rendered frames" setting visible, set it to "1".
- **Verify:** Low Latency Mode is On. If separate pre-rendered frames setting exists, it shows "1".
- **Notes:** On newer drivers, "Low Latency Mode: On" implicitly sets pre-rendered frames to 1. Some older driver UIs show it as a separate setting.

## 9. G-Sync Configuration

- **Action:** Navigate to "Set up G-SYNC" in the left panel. Check "Enable G-SYNC, G-SYNC Compatible". Select "Enable for full screen and windowed mode". Select your primary monitor if multiple monitors are connected.
- **Verify:** G-Sync is enabled for full screen and windowed mode on the primary gaming monitor.
- **Notes:** Native G-Sync monitor -- this should already work. Enabling for windowed mode allows G-Sync in borderless windowed games.

## 10. Preferred Refresh Rate

- **Action:** Find "Preferred refresh rate" in the Global Settings list. Set to "Highest available".
- **Verify:** Setting shows "Highest available".
- **Notes:** Ensures the GPU targets the monitor's maximum refresh rate. Important for high-refresh G-Sync monitors.

## 11. Apply and Close

- **Action:** Click "Apply" at the bottom of NVIDIA Control Panel to save all Global Settings changes.
- **Verify:** Settings are saved (no "Apply" button remaining). Reopen Manage 3D Settings to confirm settings persisted.
- **Notes:** Settings take effect immediately for newly launched games. Already-running games may need to be restarted.

## 12. Restore NVIDIA DRS Profiles (Optional)

- **Action:** If you have a DRS backup from a previous install at `E:\Backups\NVIDIA\Drs`, run: `pwsh -Command "Import-Module ./lib/common.psm1; Import-Module ./lib/registry.psm1; Import-Module ./modules/gaming.psm1; Restore-NvidiaDRS"`
- **Verify:** Check that `C:\ProgramData\NVIDIA Corporation\Drs\nvdrsdb0.bin` was updated (compare file date to backup date).
- **Notes:** This restores per-game NVIDIA profiles from your backup. Only do this AFTER installing drivers and configuring Global Settings above. If you don't have a backup, skip this step -- the Global Settings above are sufficient.
