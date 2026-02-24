# Driver Installation Checklist

Install order matters -- chipset drivers should be installed first as they control bus communication
for all other hardware. GPU drivers depend on PCIe initialization from the chipset, and audio
interfaces depend on USB/PCIe subsystem support.

Run interactively: `.\scripts\Invoke-Checklist.ps1 -ChecklistPath .\checklists\drivers.md`

## 1. AMD Chipset Drivers

- **Download:** https://www.amd.com/en/support/download/drivers.html
- **Action:** Select your chipset model (AM5 / B650 / X670E / X870E), download the installer, and run it. Accept defaults unless you have a reason to customize. Reboot when prompted.
- **Verify:** Open Device Manager and confirm no yellow exclamation marks on chipset devices (PCI bus, USB controllers, SMBus, etc.)
- **Notes:** Use the AMD Auto-Detect Tool if unsure which chipset you have. This must be installed first because the chipset controls PCIe lanes, USB controllers, and other bus communication that all subsequent drivers depend on.

## 2. NVIDIA GeForce GPU Drivers

- **Download:** https://www.nvidia.com/en-us/geforce/drivers/
- **Action:** Select your GPU model (e.g. RTX 4090, RTX 4080) and download the Game Ready or Studio driver. Run the installer and choose Custom Install to deselect GeForce Experience/NVIDIA App if you prefer a clean driver-only install. Reboot when prompted.
- **Verify:** Open NVIDIA Control Panel (right-click desktop) or NVIDIA App and confirm the driver version is current. Run `nvidia-smi` in a terminal to verify the driver is loaded.
- **Notes:** Install after chipset drivers so PCIe lanes are properly initialized. Studio drivers are recommended for content creation workloads; Game Ready for latest game optimizations.

## 3. Focusrite Audio Interface Drivers

- **Download:** https://downloads.focusrite.com/focusrite
- **Action:** Select your Focusrite model (e.g. Scarlett 2i2, Scarlett 4i4). Download and install the Focusrite Control software bundle, which includes the USB audio drivers. Follow the on-screen instructions and connect the interface when prompted.
- **Verify:** Open Focusrite Control and confirm the interface is detected. Check Windows Sound Settings to verify the Focusrite appears as an audio input/output device.
- **Notes:** Install after chipset drivers so USB controller support is in place. If the interface is not detected, try a different USB port (prefer rear motherboard USB ports over front panel).

## 4. Creative Sound Blaster Drivers

- **Download:** https://support.creative.com/
- **Action:** Navigate to Downloads, select your Sound Blaster model, and download the latest driver package. Run the installer and follow prompts. The Creative App may also be installed for configuration.
- **Verify:** Open Device Manager and confirm the Sound Blaster appears under "Sound, video and game controllers" without errors. Check Windows Sound Settings to verify it appears as an audio device.
- **Notes:** Install after chipset drivers. If using both Focusrite and Sound Blaster, configure default audio devices in Windows Sound Settings after both are installed. The Focusrite is typically preferred for recording; Sound Blaster for speakers/headphones.
