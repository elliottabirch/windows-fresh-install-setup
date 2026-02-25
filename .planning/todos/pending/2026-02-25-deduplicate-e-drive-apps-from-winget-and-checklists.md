---
created: 2026-02-25T00:13:55.926Z
title: Deduplicate E: drive apps from winget and checklists
area: tooling
files:
  - config/packages.json
  - checklists/manual-installs.md
  - .planning/phases/06-e-drive-re-registration/edrive-discovery.md
---

**Completed:** 2026-02-25 (Phase 06, Plan 01, Task 2)

## Problem

During Phase 6 discussion, we identified ~18 programs that overlap between E:\Utilities (portable apps) and the winget packages / manual-installs checklist. The decision was to use E: drive versions for these apps and remove them from the automated install pipeline. Without this cleanup, fresh installs would install winget copies of apps that already exist on E:.

Additionally, when E: drive isn't present (different machine), these removed programs would be silently missed. A fallback mechanism is needed to warn the user and provide install commands.

**Remove from `config/packages.json`:**
- DBeaver.DBeaver.Community
- Microsoft.VisualStudioCode
- darktable.darktable
- DupeGuru.DupeGuru

**Remove from `checklists/manual-installs.md`:**
- VLC
- OBS
- FanControl
- MSI Afterburner
- RivaTuner Statistics Server (RTSS)
- Core Temp
- IMatch
- Creative Sound Blaster Connect 2

## Solution

1. Edit `config/packages.json` — remove the 4 winget package entries
2. Edit `checklists/manual-installs.md` — remove the 8 checklist entries
3. In Phase 6 E: drive module config, include `fallback` field per app with winget ID or download URL
4. When E:\Utilities is absent at runtime, the module prints a "missing programs" summary with install commands/URLs as fallback
