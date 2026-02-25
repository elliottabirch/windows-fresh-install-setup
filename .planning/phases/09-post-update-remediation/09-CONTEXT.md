# Phase 9: Post-Update Remediation - Context

**Gathered:** 2026-02-25
**Status:** Ready for planning

<domain>
## Phase Boundary

A scheduled task automatically detects when Windows Update has reverted debloating, privacy, or UI changes and re-applies them. The remediation script is idempotent and can also be triggered manually via the orchestrator.

</domain>

<decisions>
## Implementation Decisions

### Trigger mechanism
- Event log trigger: Windows Update success event (Event ID 19 in System log)
- Scheduled task runs at **next user logon** after the event fires (not immediately, not on a delay)
- Task runs as **SYSTEM** — elevated automatically, works without active session, can modify HKLM
- **Lockfile debounce**: drop a timestamp lockfile on run; skip if last run was within 30 minutes (prevents duplicate runs from multiple update events)

### What gets re-applied
- **Targeted categories only** — not a full re-run of all modules. Only categories Windows Update is known to revert:
  - Bloatware reinstall (check if apps came back before removing)
  - Telemetry re-enable (services, registry keys)
  - UI setting resets (context menu, Start menu, taskbar, Explorer defaults)
- New **remediation.psm1** module — dedicated module with Invoke-Remediation export
- **Check-then-fix** approach for bloatware: query installed packages, only remove ones that reappeared. Provides accurate reporting.
- Scheduled task registration lives **inside** remediation.psm1 — auto-registers on first Invoke-Remediation call, idempotent (skips if task already exists)

### Notification and logging
- **Toast notification** when remediation runs and finds items to fix (user sees what was reverted)
- **Summary log** at E:\Backups\remediation.log — timestamp, what was detected as reverted, what was re-applied, pass/fail
- Log file **appends forever** — grows slowly (one entry per update), easy to grep history
- Fallback: if E: drive absent, researcher should determine fallback log path

### Manual trigger option
- Available via **orchestrator** menu and run-all — same as any other module
- **Same check-first behavior** whether triggered manually or by scheduled task — consistent output
- **Included in run-all** — remediation runs last in module order. On fresh install it registers the task; on re-run it checks for reverts
- **Auto-registers** scheduled task on first run — idempotent, skips if already exists

### Claude's Discretion
- Specific registry keys to check for reversion detection (researcher should identify known revert targets)
- Toast notification implementation (BurntToast module vs native PowerShell)
- Lockfile path and format
- Log entry format (structured vs plain text)
- Module order number in modules.json (should be highest/last)
- Which specific telemetry services and scheduled tasks to re-check (reference Phases 2, 3, 4 implementations)

</decisions>

<specifics>
## Specific Ideas

- Follows existing module pattern: Write-Status output, Write-ModuleSummary, called by orchestrator
- Remediation should reference the actual registry keys/values from debloat.psm1, privacy.psm1, and ui-tweaks.psm1 rather than duplicating logic
- Researcher should investigate which specific changes Windows Update is known to revert on 24H2
- The logon trigger + SYSTEM context means it runs silently after reboot post-update

</specifics>

<deferred>
## Deferred Ideas

None — discussion stayed within phase scope

</deferred>

---

*Phase: 09-post-update-remediation*
*Context gathered: 2026-02-25*
