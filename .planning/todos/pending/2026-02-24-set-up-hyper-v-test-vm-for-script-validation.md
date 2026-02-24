---
created: 2026-02-24T08:57:59.358Z
title: Set up Hyper-V test VM for script validation
area: testing
files:
  - setup.ps1
  - modules/debloat.psm1
  - modules/privacy.psm1
  - modules/ui-tweaks.psm1
---

## Problem

Phases 1-4 have been implemented (framework, debloat, privacy, UI tweaks) but all code has only been verified by static analysis. The scripts need to be tested on a real Windows 11 24H2 fresh install to confirm registry tweaks, service disables, app removal, and UI changes actually take effect.

Running untested scripts on live machines risks unexpected behavior. A Hyper-V VM with a clean Windows 11 24H2 ISO provides a safe, snapshotable test environment.

## Solution

1. Hyper-V is already enabled on the host (Windows 11 Pro, build 26100 / 24H2)
2. Download Windows 11 24H2 ISO from Microsoft
3. Create a Hyper-V VM (Generation 2, TPM enabled, ~4GB RAM, ~50GB disk)
4. Install Windows 11 fresh in the VM
5. Copy the repo into the VM
6. Run setup.ps1 and validate all phases end-to-end
7. Check the human verification items from Phase 3 and Phase 4 VERIFICATION.md files:
   - Privacy toggles policy-enforced in Settings UI
   - Lock screen shows no Spotlight after reboot
   - Delivery Optimization shows "This PC only"
   - DiagTrack service stopped/disabled
   - Classic context menu works on 24H2
   - Start Recommended section hidden
   - Taskbar never-combine with labels
   - Edge shows no first-run wizard or nags
