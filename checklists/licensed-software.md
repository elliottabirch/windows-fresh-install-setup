# Licensed Software Checklist

Install and activate software that requires license keys or paid subscriptions.
Restore config backups BEFORE first launch where noted to preserve presets and preferences.
The automated config restore (config-backup.psm1) handles most of these if run before first app launch.

Run interactively: `.\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\licensed-software.md`

## 1. Adobe Creative Cloud

- **Download:** https://creativecloud.adobe.com/apps/download/creative-cloud
- **Action:** Download and install the Creative Cloud Desktop app. Sign in with your Adobe ID. Install individual apps (Photoshop, Lightroom Classic) from the CC Desktop app. After Lightroom installs, restore Lightroom preferences from `E:\Backups\Adobe Lightroom` to `%APPDATA%\Adobe\Lightroom` and Camera Raw settings from `E:\Backups\Adobe CameraRaw` to `%APPDATA%\Adobe\CameraRaw` (if backups exist).
- **Verify:** CC Desktop shows your subscription status and installed apps. Lightroom Classic opens with your presets and develop settings intact.
- **Notes:** Adobe subscription login activates all licensed apps automatically. Develop presets and Camera Raw settings are the most valuable configs to restore. The automated config restore (config-backup.psm1) handles this if run before first Lightroom launch.

## 2. IMatch 6

- **Download:** https://www.photools.com/imatch/ (or run from `E:\Utilities\imatch6\` if portable install exists)
- **Action:** Install IMatch 6 or launch from `E:\Utilities`. Enter your license key via Help > License. Restore config from `E:\Backups\IMatch 6` to `%APPDATA%\photools.com\IMatch6` (if backup exists). Point IMatch to your photo database location.
- **Verify:** IMatch launches, license is activated, and you can browse your photo database.
- **Notes:** Config location: `%APPDATA%\photools.com\IMatch6` (settings database, presets, templates). License key is separate from config -- you need both.

## 3. Lightroom Classic

- **Action:** Installed via Adobe Creative Cloud (step 1). Launch Lightroom Classic from the CC Desktop app. If config was not already restored in step 1, restore preferences from `E:\Backups\Adobe Lightroom` to `%APPDATA%\Adobe\Lightroom`. Import your Lightroom catalog from your data drive.
- **Verify:** Lightroom Classic opens, develop presets appear in the Develop module, and your catalog loads.
- **Notes:** Lightroom catalog (.lrcat) is separate from config -- typically stored on a data drive, not in AppData. Presets and preferences are in `%APPDATA%\Adobe\Lightroom`.

## 4. darktable

- **Action:** Already on `E:\Utilities` as portable app, or install via winget: `winget install darktable.darktable`. Restore config from `E:\Backups\darktable` to `%LOCALAPPDATA%\darktable` before first launch (if backup exists). Launch darktable and verify your database loads.
- **Verify:** darktable opens, library.db and data.db load correctly, custom styles and presets are available.
- **Notes:** Config location: `%LOCALAPPDATA%\darktable` (library.db, data.db, darktablerc, styles). The automated config restore (config-backup.psm1) handles this if run before first darktable launch. Exe is on `E:\Utilities` but config is in AppData.
