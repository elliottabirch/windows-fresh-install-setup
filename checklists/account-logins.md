# Account Logins and Sync Setup Checklist

Sign in to apps that sync settings, data, and libraries via cloud accounts.
No file backup is needed for these -- signing in restores everything.
Complete this checklist after all automated setup scripts have finished.

Run interactively: `.\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\account-logins.md`

## 1. Google Chrome

- **Action:** Launch Chrome (installed via winget). Sign in with your Google account. Enable sync for bookmarks, extensions, passwords, and settings.
- **Verify:** Bookmarks bar populates, extensions install automatically, saved passwords are available.
- **Notes:** All Chrome data syncs via Google account. No file backup needed.

## 2. 1Password

- **Action:** Launch 1Password (installed via winget). Sign in with your 1Password account (email + secret key + master password).
- **Verify:** Vaults sync and you can access stored passwords and secure notes.
- **Notes:** All vault data syncs via 1Password cloud. Secret key is required for first sign-in on a new device.

## 3. VS Code

- **Action:** Launch VS Code. Sign in with your GitHub or Microsoft account. Enable Settings Sync (Settings > Turn on Settings Sync). Wait for extensions and settings to sync.
- **Verify:** Extensions install, keybindings and settings match your preferences, theme and font (Fira Code) are applied.
- **Notes:** Settings Sync restores extensions, keybindings, settings.json, snippets, and UI state. Dotfiles management is handled separately by the windows-dev-setup repo.

## 4. Steam

- **Action:** Launch Steam (installed via winget). Sign in with your Steam account. Complete Steam Guard verification. Go to Settings > Storage and add `D:\Games\Steam` as a library folder.
- **Verify:** Game library shows your owned games. `D:\Games\Steam` appears as a library folder.
- **Notes:** Cloud saves sync per-game automatically. Library path config is the main post-login step.

## 5. Battle.net

- **Action:** Launch Battle.net (installed via checklists/manual-installs.md). Sign in with your Battle.net account. Set game install paths to `D:\Games` in Settings > Downloads.
- **Verify:** Game library shows your Blizzard games. Install location points to `D:\Games`.
- **Notes:** Account login restores game library visibility. Game files need to be scanned or re-downloaded.

## 6. Epic Games Launcher

- **Action:** Launch Epic Games (installed via winget). Sign in with your Epic account. Go to Settings and verify `D:\Games\Epic Games` is the default install location.
- **Verify:** Game library shows your Epic games. Install location points to `D:\Games`.
- **Notes:** Account login restores library. Games may need verification or re-download.

## 7. Discord

- **Action:** Launch Discord (installed via checklists/manual-installs.md). Sign in with your Discord account.
- **Verify:** Server list populates, you can see your channels and DMs.
- **Notes:** All settings sync via Discord account. No file backup needed.

## 8. Slack

- **Action:** Launch Slack (installed via winget). Sign in to each workspace.
- **Verify:** Workspace channels and message history load.
- **Notes:** All data syncs via Slack cloud. Sign in to each workspace separately.

## 9. Tailscale

- **Action:** Launch Tailscale (installed via winget). Sign in with your Tailscale account (SSO). Authorize the machine on your tailnet.
- **Verify:** Tailscale system tray shows "Connected." You can reach other tailnet devices (e.g., `ping 100.118.165.100`).
- **Notes:** Machine re-registers on your tailnet after sign-in. Check that the machine name is correct in the Tailscale admin console.

## 10. Parsec

- **Action:** Launch Parsec (installed via winget). If config backup exists, restore from `E:\Backups\Parsec` to `%APPDATA%\Parsec` before sign-in. Sign in with your Parsec account.
- **Verify:** Parsec shows your computer list and you can establish a remote connection.
- **Notes:** Config (config.json) contains custom settings -- restore before sign-in if backup exists. The automated config restore (config-backup.psm1) handles this.

## 11. Claude Desktop

- **Action:** Launch Claude Desktop (installed via winget). Sign in with your Anthropic account.
- **Verify:** Claude Desktop loads and you can start a conversation.
- **Notes:** Cloud-synced -- login restores conversations.
