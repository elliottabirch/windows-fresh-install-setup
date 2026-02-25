# Manual Installation Checklist

Programs that require manual download and installation -- either because they have no winget ID,
are user-level installs, Steam apps, or need special installation steps. Grouped by category.

Run interactively: `.\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\manual-installs.md`

## 1. Discord

- **Download:** https://discord.com/download
- **Action:** Download the Discord installer from the website. Run the installer -- Discord installs to the user profile directory (not Program Files). Sign in with your account after launch.
- **Verify:** Discord launches and you can see your servers and channels.
- **Notes:** Discord is a user-level install (installs to %LOCALAPPDATA%). It auto-updates independently. No winget ID available for the user-level installer.

## 2. Java SE Development Kit 8

- **Download:** https://www.oracle.com/java/technologies/javase/javase8u211-later-archive-downloads.html
- **Action:** Download JDK 8 from the Oracle archive page. You may need an Oracle account. Run the installer and accept defaults. Ensure JAVA_HOME is set if needed for development.
- **Verify:** Open a terminal and run `java -version` -- confirm it shows 1.8.x. If JDK tools are needed, also verify `javac -version`.
- **Notes:** JDK 8 is separate from the Java 8 Runtime (JRE) which is installed via winget. JDK is needed for Java development; JRE is sufficient for running Java applications.

## 3. Amazon Photos

- **Download:** https://www.amazon.com/photos/download
- **Action:** Download the Amazon Photos desktop app. Run the installer and sign in with your Amazon account. Configure backup folders for your photo library.
- **Verify:** Launch Amazon Photos and confirm it connects to your Amazon account and shows your photo library.
- **Notes:** User-level install. Provides automatic photo backup to Amazon cloud storage (included with Prime).

## 4. Imaging Edge Webcam (Sony)

- **Download:** https://support.d-imaging.sony.co.jp/app/webcam/
- **Action:** Download the Imaging Edge Webcam software from Sony. Install and follow the setup instructions to configure your Sony camera as a webcam.
- **Verify:** Connect your Sony camera via USB, open Windows camera settings or a video call app, and confirm "Sony Camera (Imaging Edge)" appears as a video source.
- **Notes:** Allows compatible Sony cameras (Alpha series) to be used as high-quality webcams. Requires USB connection to the camera.

## 5. Battle.net

- **Download:** https://www.blizzard.com/download/
- **Action:** Download the Battle.net launcher from Blizzard. Run the installer and sign in with your Battle.net account. Install World of Warcraft and other Blizzard games from within the launcher.
- **Verify:** Launch Battle.net and confirm you can see your game library and account.
- **Notes:** No winget ID available. Battle.net manages Blizzard game installations, updates, and social features.

## 6. Overwolf

- **Download:** https://www.overwolf.com/download
- **Action:** Download the Overwolf platform from the website. Run the installer and sign in. After Overwolf is installed, install the sub-apps you need from within Overwolf: CurseForge (addon manager), RaiderIO, Warcraft Logs Companion, and Porofessor.gg.
- **Verify:** Launch Overwolf and confirm it is running. Open the Overwolf app store and install CurseForge, RaiderIO, Warcraft Logs Companion, and Porofessor.gg.
- **Notes:** Overwolf is the platform that hosts several gaming overlay apps. CurseForge, RaiderIO, Warcraft Logs Companion, and Porofessor.gg are all Overwolf sub-apps -- they are installed and managed through Overwolf, not independently.

## 7. League of Legends

- **Download:** https://www.leagueoflegends.com/en-us/
- **Action:** Download the Riot Client / League of Legends installer from the official website. Run the installer, sign in with your Riot account, and let it download the full game.
- **Verify:** Launch League of Legends from the Riot Client and confirm you reach the login/lobby screen.
- **Notes:** User-level install. The Riot Client also manages Valorant, TFT, and other Riot games if needed.

## 8. Wallpaper Engine

- **Download:** https://store.steampowered.com/app/431960/Wallpaper_Engine/
- **Action:** Purchase and install Wallpaper Engine through Steam. Launch it from Steam and configure your preferred wallpapers.
- **Verify:** Wallpaper Engine is running (system tray icon) and your desktop shows the configured animated wallpaper.
- **Notes:** Steam app -- requires Steam to be installed first. Paid software. Supports animated, interactive, and video wallpapers.

## 9. Azeron Software

- **Download:** https://www.azeron.eu/downloads/
- **Action:** Download the Azeron software from the official site for your Azeron keypad model (Cyborg, Cyborg II, Classic). Install and connect your Azeron device via USB.
- **Verify:** Launch Azeron Software and confirm it detects your keypad. Check that your key bindings and profiles load correctly.
- **Notes:** Required for configuring the Azeron gaming keypad (key mappings, analog stick settings, profiles).

## 10. L-Connect 3 (Lian Li)

- **Download:** https://lian-li.com/l-connect3/
- **Action:** Download L-Connect 3 from the Lian Li website. Install and launch. Connect your Lian Li fans and controllers via USB.
- **Verify:** Launch L-Connect 3 and confirm it detects your Lian Li fans/controllers. Adjust RGB lighting and fan speeds.
- **Notes:** Required for controlling Lian Li UNI FAN, AL, and SL series fans and their RGB lighting. Also manages Lian Li pump/AIO settings if applicable.
