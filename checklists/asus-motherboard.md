# ASUS Motherboard Software Checklist

ASUS motherboard software provides RGB lighting control, firmware updates, fan management,
and hardware monitoring. Install after chipset and GPU drivers are in place.

All items are manual downloads from the ASUS support site or Microsoft Store. Install Armoury
Crate first as it manages several of the other components.

Run interactively: `.\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\asus-motherboard.md`

## 1. Armoury Crate

- **Download:** https://www.asus.com/supportonly/armoury-crate/helpdesk_download/
- **Action:** Download and install Armoury Crate from the ASUS support page. This is the main hub for ASUS hardware management -- it handles driver updates, BIOS updates, RGB lighting, fan profiles, and system monitoring. Run the installer and follow the setup wizard.
- **Verify:** Launch Armoury Crate from the Start menu or system tray. Confirm it detects your motherboard model and shows hardware information.
- **Notes:** Armoury Crate is distributed as an MSIX package on the Microsoft Store as well. The standalone installer is preferred for full functionality. It will install several supporting services automatically.

## 2. ARMOURY CRATE Lite Service

- **Download:** https://www.asus.com/supportonly/armoury-crate/helpdesk_download/
- **Action:** This service is usually installed automatically with Armoury Crate. If not, download the Armoury Crate Lite Service separately from the ASUS support page and install it.
- **Verify:** Open Services (services.msc) and confirm "ARMOURY CRATE Lite Service" is running.
- **Notes:** This background service enables Armoury Crate functionality. It should start automatically with Windows.

## 3. ASUS Framework Service

- **Download:** https://www.asus.com/supportonly/armoury-crate/helpdesk_download/
- **Action:** This service is usually installed as part of the Armoury Crate package. If missing, download it separately from the ASUS support page for your motherboard model.
- **Verify:** Open Services (services.msc) and confirm "ASUS Framework Service" is running.
- **Notes:** Required by Armoury Crate and AURA Sync for hardware communication.

## 4. ASUS Motherboard Utilities

- **Download:** https://www.asus.com/support/ (navigate to your motherboard model)
- **Action:** Go to the ASUS support page for your specific motherboard (e.g. ROG Crosshair X670E Hero), navigate to Drivers & Tools, and download any additional motherboard-specific utilities not covered by Armoury Crate.
- **Verify:** Check that any downloaded utilities launch and detect your hardware correctly.
- **Notes:** This may include AI Suite, AI Overclocking, or other model-specific tools. Not all motherboards have additional utilities beyond Armoury Crate.

## 5. AURA Service

- **Download:** https://www.asus.com/supportonly/armoury-crate/helpdesk_download/
- **Action:** AURA Service is typically installed with Armoury Crate. If RGB sync is not working, download the standalone AURA package from the ASUS support page. Install and reboot.
- **Verify:** Open Armoury Crate, navigate to the AURA Sync tab, and confirm RGB zones are detected and controllable.
- **Notes:** Controls RGB lighting on the motherboard, RAM, and connected ARGB headers/strips.

## 6. AURA Lighting Effect Add-on

- **Download:** https://www.asus.com/supportonly/armoury-crate/helpdesk_download/
- **Action:** Download the AURA lighting effect add-on pack from the ASUS support page. This adds additional RGB lighting effects and patterns to AURA Sync.
- **Verify:** Open Armoury Crate AURA Sync tab and confirm additional lighting effects are available in the effect picker.
- **Notes:** Optional cosmetic add-on. Install after AURA Service is working.

## 7. ROG Live Service

- **Download:** https://www.asus.com/supportonly/armoury-crate/helpdesk_download/
- **Action:** Usually installed with Armoury Crate on ROG motherboards. If missing, download separately from the ASUS support page.
- **Verify:** Open Services (services.msc) and confirm "ROG Live Service" is present.
- **Notes:** Provides real-time hardware monitoring data to Armoury Crate dashboard. Only applicable to ROG-series motherboards.

## 8. ROGFontInstaller

- **Download:** https://www.asus.com/supportonly/armoury-crate/helpdesk_download/
- **Action:** Install the ROG font pack. This is usually bundled with Armoury Crate. If the ROG fonts are missing from the Armoury Crate UI, download and install separately.
- **Verify:** Open Armoury Crate and confirm the UI renders with the correct ROG branding fonts.
- **Notes:** Cosmetic only. The ROG fonts are used in the Armoury Crate interface.
