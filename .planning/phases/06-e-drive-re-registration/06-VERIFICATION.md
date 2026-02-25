---
phase: 06-e-drive-re-registration
verified: 2026-02-24T00:00:00Z
status: human_needed
score: 9/10 must-haves verified
re_verification: false
human_verification:
  - test: "Confirm EDRV-01 PATH substitution is acceptable"
    expected: "User confirms that Start Menu shortcuts (M flag) + Uninstall registry (U flag) satisfy the intent of EDRV-01, which was originally written as PATH restoration but has PATH explicitly removed by user decision"
    why_human: "The requirement text says 'restores PATH environment variable entries' but the implementation deliberately substitutes Start Menu shortcut registration. REQUIREMENTS.md marks it Complete, but no formal requirement amendment was recorded. Only the user can confirm the substitution closes the requirement."
  - test: "Confirm EDRV-03 S-flag coverage is complete"
    expected: "User confirms that only FanControl needs startup (S flag), and that HWiNFO64, MSI Afterburner, and RTSS intentionally lack S flags despite the requirement text mentioning them"
    why_human: "EDRV-03 requirement text lists 'FanControl, HWiNFO, MSI Afterburner, RTSS' as needing auto-start. The discovery list and edrive.json only give S flag to FanControl. The user marked HWiNFO64 and MSI Afterburner/RTSS without S flag. This appears intentional but the requirement text conflict should be confirmed."
---

# Phase 6: E: Drive Re-Registration Verification Report

**Phase Goal:** Portable applications on E:\Utilities are visible to Windows -- on the PATH, in Defender exclusion lists, and starting automatically where needed
**Verified:** 2026-02-24
**Status:** human_needed
**Re-verification:** No -- initial verification

## Goal Achievement

### Observable Truths

| #  | Truth | Status | Evidence |
|----|-------|--------|----------|
| 1  | config/edrive.json contains all 17 active apps from edrive-discovery.md with correct flags | VERIFIED | File exists with 17 apps; all match edrive-discovery.md active list |
| 2  | Each app entry has name, path, exe, flags, and optional fallback field | VERIFIED | All 17 entries validated via Python script |
| 3  | D-flagged apps are exactly: Core Temp, FanControl, HWiNFO64, MSI Afterburner, RTSS | VERIFIED | 5 D-flagged apps confirmed: `['Core Temp', 'FanControl', 'HWiNFO64', 'MSI Afterburner', 'RivaTuner Statistics Server']` |
| 4  | S-flagged apps include FanControl (at minimum) | VERIFIED | FanControl is the sole S-flagged app; matches user's discovery list markings |
| 5  | Overlapping apps are removed from packages.json and manual-installs.md | VERIFIED | All 4 winget packages and 8 checklist entries confirmed absent |
| 6  | Apps removed from packages.json have winget fallback in edrive.json | VERIFIED | DBeaver, darktable, DupeGuru all have `fallback.winget` entries |
| 7  | Apps removed from manual-installs.md have url fallback in edrive.json | VERIFIED | OBS, FanControl, MSI Afterburner, RTSS, Core Temp, IMatch, Creative Sound Blaster all have `fallback.url` |
| 8  | modules/edrive.psm1 implements all 4 registration types (M, S, D, U) | VERIFIED | All 4 functions confirmed present and called: New-StartMenuShortcut, New-StartupEntry, Add-DefenderExclusion, New-UninstallEntry |
| 9  | D-flag processed before S-flag in main loop | VERIFIED | Lines 265-268: explicit D->S->M->U ordering with comment explaining WinRing0 quarantine rationale |
| 10 | EDRV-01 PATH requirement vs actual Start Menu implementation | NEEDS HUMAN | Requirement says PATH; implementation uses Start Menu shortcuts + Uninstall registry; user decision documented but not formally amended |

**Score:** 9/10 truths verified (1 needs human confirmation)

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `config/edrive.json` | E: drive app manifest with 17 apps | VERIFIED | 17 apps, version 1, base_path E:\Utilities, correct flags and fallbacks |
| `config/packages.json` | 4 winget packages removed (no DBeaver, VS Code, darktable, DupeGuru) | VERIFIED | 19 total packages; all 4 E: drive overlaps absent |
| `checklists/manual-installs.md` | 7-8 checklist entries removed and renumbered | VERIFIED | 10 sections (## 1. through ## 10.); all 8 E: drive entries absent |
| `modules/edrive.psm1` | Full implementation, 150+ lines, exports Invoke-EDrive | VERIFIED | 279 lines; 6 private functions + 1 exported; no stubs or TODOs |

### Key Link Verification

| From | To | Via | Status | Details |
|------|-----|-----|--------|---------|
| `modules/edrive.psm1` | `config/edrive.json` | `Get-EDriveConfig` reads JSON at `Join-Path $PSScriptRoot "..\config\edrive.json"` | WIRED | Line 16: path construction confirmed |
| `modules/edrive.psm1` | `lib/registry.psm1` | `Set-RegistryTweak` called for startup Run keys | WIRED | Line 90: `Set-RegistryTweak -Path $runKeyPath -Name $AppName ...` |
| `modules/edrive.psm1` | `lib/common.psm1` | `Write-Status` and `Write-ModuleSummary` used throughout | WIRED | Lines 18, 48, 61, 64, etc.; Write-ModuleSummary at lines 239 and 276 |
| `modules/edrive.psm1` | `C:\ProgramData\Microsoft\Windows\Start Menu\Programs` | `WScript.Shell` COM creates `.lnk` shortcuts | WIRED | Line 55: `$wshShell.CreateShortcut($shortcutPath)` |
| `modules/edrive.psm1` | `Add-MpPreference` | Defender folder exclusions for D-flagged apps | WIRED | Line 118: `Add-MpPreference -ExclusionPath $FolderPath -Force -ErrorAction Stop` |
| `modules/edrive.psm1` | `config/modules.json` | Module registered as "edrive" entry with `Invoke-EDrive` function | WIRED | modules.json line: `"id": "edrive"`, `"function": "Invoke-EDrive"`, `"phase": 6` |
| `config/edrive.json` | `edrive-discovery.md` | Config built from discovery list markings | VERIFIED | All 17 Y-marked apps present; no N-marked apps included |

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|------------|-------------|--------|----------|
| EDRV-01 | 06-01, 06-02 | Script restores PATH environment variable entries for all E:\Utilities programs from a config manifest | NEEDS HUMAN | PATH implementation explicitly removed per user decision (CONTEXT.md: "P flag removed -- user doesn't need CLI tools on PATH from E: drive"). Substituted with M-flag Start Menu shortcuts and U-flag Uninstall registry. RESEARCH.md notes this "superseded" the requirement. REQUIREMENTS.md marks it [x] Complete, but the literal requirement (PATH) is not implemented. |
| EDRV-02 | 06-01, 06-02 | Script adds Windows Defender exclusions for flagged E:\Utilities programs | SATISFIED | Add-DefenderExclusion function confirmed. 5 D-flagged apps: Core Temp, FanControl, HWiNFO64, MSI Afterburner, RTSS. Idempotent guard (Get-MpPreference check before Add-MpPreference). |
| EDRV-03 | 06-01, 06-02 | Script creates startup entries for E:\Utilities programs that need auto-start (FanControl, HWiNFO, MSI Afterburner, RTSS) | NEEDS HUMAN | S flag implemented via HKCU Run key. FanControl is the only S-flagged app. Requirement text lists HWiNFO, MSI Afterburner, RTSS but user's discovery list only marks FanControl with S. Appears intentional -- but requirement text conflict unresolved. |

**Orphaned requirements:** None. All Phase 6 EDRV IDs appear in plan frontmatter. REQUIREMENTS.md traceability table maps all three to Phase 6.

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| None | - | - | - | - |

No TODOs, FIXMEs, placeholders, empty returns, or stub implementations found in any modified file.

### Human Verification Required

#### 1. EDRV-01 PATH Substitution Acceptance

**Test:** Review EDRV-01 requirement text and confirm the user accepts Start Menu shortcuts + Uninstall registry as the implementation
**Expected:** User confirms "yes, I explicitly removed PATH registration (P flag) and Start Menu shortcuts fulfill what I need for E: drive app visibility"
**Why human:** REQUIREMENTS.md marks EDRV-01 as `[x] Complete`, but the literal text says "restores PATH environment variable entries." The implementation does not manipulate PATH at all -- it creates Start Menu .lnk shortcuts and HKLM Uninstall entries instead. This substitution was a documented user decision (CONTEXT.md, RESEARCH.md), but no formal amendment to the requirement text was recorded. If the user intends PATH to still be implemented, it is missing. If the user intentionally superseded PATH with Start Menu shortcuts, EDRV-01 should be amended to reflect the actual implementation.

#### 2. EDRV-03 S-Flag Coverage Confirmation

**Test:** Review the edrive.json S-flagged apps and confirm only FanControl needs auto-start on boot
**Expected:** User confirms HWiNFO64, MSI Afterburner, and RTSS were intentionally left without S flag (e.g., they will be started manually, or started by FanControl)
**Why human:** The EDRV-03 requirement text explicitly names "FanControl, HWiNFO, MSI Afterburner, RTSS" as needing auto-start. The edrive-discovery.md (authored by the user) only marks FanControl with S. The current edrive.json reflects the discovery list correctly -- FanControl is the only S-flagged app. This could mean (a) the user changed their mind between writing the requirement and filling in the discovery list, or (b) the requirement text is aspirational/approximate and the discovery list is the authoritative decision. Either way, a human needs to confirm the intent.

### Module Implementation Quality (Automated)

All implementation-level checks pass:

- **Line count:** 279 lines (minimum 150 required -- PASS)
- **All 7 functions present:** Get-EDriveConfig, New-StartMenuShortcut, New-StartupEntry, Add-DefenderExclusion, New-UninstallEntry, Show-FallbackSummary, Invoke-EDrive (PASS)
- **Export-ModuleMember:** `Export-ModuleMember -Function Invoke-EDrive` at line 279 (PASS)
- **Idempotency guards:** Test-Path guards in New-StartMenuShortcut (line 47), New-UninstallEntry (line 148); Get-MpPreference check in Add-DefenderExclusion (line 111-113); Set-RegistryTweak handles idempotency for startup entries (PASS)
- **COM object cleanup:** `ReleaseComObject($wshShell)` in finally block at line 68 (PASS)
- **EDrive_ prefix:** Used in uninstall key path at line 146 (PASS)
- **D-before-S ordering:** Lines 265-268 -- explicit if-checks in D, S, M, U order (PASS)
- **Write-ModuleSummary:** Called at lines 239 (early return path) and 276 (normal completion) (PASS)
- **Fallback absent-drive path:** When base_path not found, calls Show-FallbackSummary for all apps and returns (lines 237-241) (PASS)
- **Commits verified:** 83ac137 (edrive.json), a59cda0 (deduplication), d902073 (module) all present in git log (PASS)

### Gaps Summary

No automated gaps found. All artifacts exist, are substantive (not stubs), and are wired correctly. The two human verification items concern requirement text conflicts against user decisions that were made verbally during context/research but not formally amended in REQUIREMENTS.md:

1. **EDRV-01:** Requirement says PATH; implementation does Start Menu shortcuts. Both CONTEXT.md and RESEARCH.md document this as an explicit user decision to drop PATH. If that decision stands, EDRV-01 should be amended to read "Script registers E:\Utilities programs via Start Menu shortcuts (M), Uninstall registry (U), Defender exclusions (D), and startup entries (S) from a config manifest." If PATH restoration is still wanted, it is genuinely missing.

2. **EDRV-03:** Requirement mentions four apps for auto-start; only one (FanControl) has S flag. The user's own discovery list confirms this -- the other three were not marked S. If the intent was always "just FanControl for now," the requirement text is imprecise rather than unimplemented.

Neither issue blocks the phase from being operationally functional. The module as implemented will correctly register all 17 apps on a fresh install.

---

_Verified: 2026-02-24_
_Verifier: Claude (gsd-verifier)_
