---
status: testing
phase: 05-testing
source: 05-01-SUMMARY.md, 05-02-SUMMARY.md, 05-03-SUMMARY.md
started: 2026-02-24T22:00:00Z
updated: 2026-02-24T22:00:00Z
---

## Current Test

number: 1
name: packages.json schema and real data
expected: |
  Open `config/packages.json`. Should have `version: 1`, 9 categories (Browsers, Dev Tools, Communication, Productivity, AI/LLM, Media & Photography, Gaming, System Utilities, Peripheral Software), and 23 packages total. Each package has `id` (winget ID) and `name`. At least one has `depends_on` and at least one has `override`.
awaiting: user response

## Tests

### 1. packages.json schema and real data
expected: Open `config/packages.json`. Should have `version: 1`, 9 categories, 23 packages total. Each package has `id` and `name`. At least one has `depends_on` and at least one has `override`.
result: [pending]

### 2. install.psm1 module structure
expected: Open `modules/install.psm1`. Should contain 6 functions: Get-InstallConfig, Initialize-WinGet, Get-InstallOrder, Install-WinGetPackage, Invoke-BulkInstall, Invoke-Install. Only `Invoke-Install` is exported. No `--silent` or `--accept-package-agreements` flags anywhere in the file. `--accept-source-agreements` IS present.
result: [pending]

### 3. WinGet bootstrap layers
expected: In `modules/install.psm1`, the `Initialize-WinGet` function should have 3 bootstrap layers: (1) check if winget is on PATH via Test-CommandExists, (2) Install Microsoft.WinGet.Client from PSGallery then Repair-WinGetPackageManager, (3) Add-AppxPackage fallback with DesktopAppInstaller family name.
result: [pending]

### 4. Topological sort for dependencies
expected: In `modules/install.psm1`, `Get-InstallOrder` implements Kahn's algorithm. Packages with `depends_on` fields get installed after their dependencies. If a cycle is detected, it falls back to the original order.
result: [pending]

### 5. Failure tracking and retry
expected: In `modules/install.psm1`, `Invoke-BulkInstall` maintains a failed list and a skipped-due-to-deps list. When a package fails, all its dependents are skipped. After all packages, failures are displayed and user is prompted to retry.
result: [pending]

### 6. Driver checklist content and order
expected: Open `checklists/drivers.md`. Should have 14 driver sections as numbered H2 headers. AMD Chipset is first (bus initialization), NVIDIA GPU second, audio interfaces last. Each section has **Download:** URL, **Action:**, **Verify:**, and optionally **Notes:** fields. URLs point to stable landing pages (not version-specific).
result: [pending]

### 7. WoW dev prerequisites checklist
expected: Open `checklists/wow-dev-prereqs.md`. Should have 5 sections: Lua (DEVCOM.Lua), AutoHotkey v2, Volta/Node.js (NOT direct Node install), Python 3.12 + Launcher, C++ Build Tools (with --override for VCTools workload). Each has **Command:**, **Action:**, **Verify:** fields.
result: [pending]

### 8. ASUS motherboard checklist
expected: Open `checklists/asus-motherboard.md`. Should have 8 ASUS/ROG entries (Armoury Crate, AURA, Framework Service, etc.) with install order and download URLs. Follows same parseable markdown format as drivers.md.
result: [pending]

### 9. Manual installs catch-all checklist
expected: Open `checklists/manual-installs.md`. Should have 17 entries covering C-marked programs: Discord, Battle.net, Overwolf (with sub-app instructions), gaming tools, media apps, etc. No N-marked or E-marked programs should appear.
result: [pending]

### 10. Checklist runner script
expected: Open `scripts/Invoke-Checklist.ps1`. Takes `-ChecklistPath` parameter. Parses H2 sections from markdown. For Download URLs: offers to open in browser. For Commands: offers to execute. Shows verification steps. Tracks completed/skipped/failed and shows summary at end. Standalone (no lib/common.psm1 dependency).
result: [pending]

### 11. VM: WinGet bootstrap on fresh Windows 11
expected: On the Hyper-V test VM (fresh-install checkpoint), run the install module. WinGet should be bootstrapped automatically if not on PATH. This requires deploying the repo to the VM and running Invoke-Install.
result: [pending]

### 12. VM: Bulk install end-to-end
expected: After WinGet bootstrap, the install module should read packages.json, resolve install order via topo sort, and install packages sequentially with interactive installer UIs. Already-installed packages should be skipped. Failures should be logged with retry prompt.
result: [pending]

### 13. VM: Checklist runner interactive flow
expected: Run `.\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\drivers.md` on the VM. Should walk through each driver step, offer to open URLs in browser, show verification instructions, and allow skipping. Summary shown at end.
result: [pending]

## Summary

total: 13
passed: 0
issues: 0
pending: 13
skipped: 0

## Gaps

[none yet]
