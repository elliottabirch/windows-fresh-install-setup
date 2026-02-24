# Phase 4: UI and Quality of Life — Context

## Phase Goal (from ROADMAP.md)

Windows 11 looks and behaves like a power user environment -- classic context menu, clean Explorer, decluttered Start and Taskbar, Edge tamed, dark mode everywhere.

## Starting Point

`modules/ui-tweaks.psm1` already exists from the Phase 1 hardening split with 165 lines covering:
- `Set-ExplorerDefaults` — file extensions, hidden files, nav pane expand, full path in title bar, classic context menu (CLSID InprocServer32 hack)
- `Set-TaskbarDefaults` — Widgets and Chat/Teams button removal
- `Suppress-EdgeNagging` — first-run, default browser nag, sidebar, startup boost, sign-in, Copilot, collections, new tab, recommendations, shopping, rewards
- `Set-DarkMode` — system UI and apps dark mode
- `Restart-ExplorerShell` — Explorer restart to apply changes
- `Invoke-UITweaks` — calls all five functions

This phase restructures and extends the module to cover all 14 requirements (UIQO-01 through UIQO-10, EDGE-01 through EDGE-03, DARK-01).

## Decisions

### 1. Classic Context Menu 24H2 Strategy

**Research the best currently-working 24H2 method.** The existing CLSID InprocServer32 hack may be broken or deprecated on 24H2. Claude should research what works now and use the most reliable registry-only approach.

- **Registry-only** — no third-party tools (no Nilesoft Shell, no ExplorerPatcher). Keep it native.
- If no registry method works on 24H2, **document it as a limitation** in the code with a comment explaining the situation. Do not silently fail.
- Existing code has the right defensive pattern (try/catch with SKIP/DONE/FAIL status messages) — extend that pattern for whatever approach research finds.

### 2. Explorer Navigation Pane and Defaults

**Remove all nav pane clutter: Gallery, Home, and OneDrive entries.**
- Gallery and Home are new in 24H2. Remove both.
- OneDrive nav entry should be cleaned up (may already be gone after Phase 2 debloat, but ensure it's handled).
- Quick Access stays (useful for pinned/frequent folders).

**Disable folder type auto-detection.**
- All folders use the General Items template. No surprise layout changes when a folder has media files.

**Enable compact view.**
- Use the tighter Windows 10-style spacing in Explorer lists (less padding between items).

**Existing defaults preserved:**
- Show file extensions (already in code)
- Show hidden files (already in code)
- Full path in title bar (already in code)
- Open to This PC (UIQO-04 — needs adding, not in current code)
- Expand nav pane to current folder (already in code)

### 3. Start Menu Customization

**Hide the Recommended section completely.** More space for pinned apps, no ads or suggested content.

**Clear all default pins** (bloatware shortcuts left from fresh install). User will pin their own apps manually after setup. Do NOT set a specific pinned layout — just clear the slate.

**Left-align the Start menu and taskbar** (Windows 10 style). Move from centered to left alignment.

### 4. Taskbar Preferences

**Remove Task View button.** User doesn't use virtual desktops; Win+Tab is available if needed. (This updates the old code comment that said "Search and Task View are intentionally preserved.")

**Search: icon only.** Small magnifying glass, not the full search box or hidden.

**Never combine taskbar buttons (show labels).** Each window gets its own button with text label. Windows 11 24H2 brought this option back natively.

**Disable News and Interests** (weather/news widget on taskbar, separate from the Widgets panel).

**Show all system tray icons.** No overflow arrow hiding icons — all notification area icons visible directly.

**Items already handled by Phase 2 debloat:** Copilot taskbar icon, Widgets panel (background process killed + taskbar button removed), Chat/Teams button.

### 5. Edge and Dark Mode

**Existing Edge suppression code covers EDGE-01/02/03 well.** Claude should research whether any new 24H2 Edge policies need adding (Microsoft frequently adds new nag features).

**Dark mode code is complete** (DARK-01). System UI + apps both set to dark.

### Claude's Discretion

- Exact registry paths for 24H2 nav pane item removal (Gallery, Home) — research will determine these
- Whether any new Edge policies exist for 24H2 beyond what's already in the code
- How to reliably clear default Start menu pins on 24H2
- Whether News and Interests on 24H2 is the same as the older "News and Interests" or uses a different mechanism

## Research Directives

1. **Classic context menu on 24H2** — Is the CLSID InprocServer32 hack still working? If not, what's the current registry-only method?
2. **Gallery nav pane removal** — Exact CLSID/registry approach to hide Gallery from Explorer nav pane on 24H2
3. **Home nav pane removal** — Exact CLSID/registry approach to hide Home from Explorer nav pane on 24H2
4. **Folder type auto-detection disable** — Registry key to force General Items template on all folders
5. **Start menu Recommended hide** — Registry or policy to completely hide the Recommended section (not just suppress content)
6. **Start menu default pins clear** — Method to clear the default pinned app layout on 24H2
7. **Never combine taskbar buttons** — 24H2 registry key (this was re-added natively)
8. **News and Interests disable** — Current mechanism on 24H2
9. **System tray icon overflow** — Registry to show all notification area icons
10. **New Edge policies for 24H2** — Any new nag/bloat policies Microsoft added since the existing code was written

## Deferred Ideas

None — discussion stayed within Phase 4 scope.

## Out of Scope for Phase 4

- Copilot removal, Widgets process kill, Bing search disable (Phase 2 debloat)
- Privacy toggles, telemetry, Spotlight (Phase 3 privacy)
- File associations (v2 — UserChoice hash protection too complex)
- Third-party shell extensions (ExplorerPatcher, Nilesoft Shell)
