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

## 3. NVIDIA App

- **Download:** https://www.nvidia.com/en-us/software/nvidia-app/
- **Action:** Download and install NVIDIA App. This replaces the older GeForce Experience and provides driver update notifications, game optimization, and ShadowPlay recording.
- **Verify:** Launch NVIDIA App from the system tray or Start menu and confirm it detects your GPU and current driver version.
- **Notes:** Install after the GPU driver. Optional if you chose a clean driver-only install, but recommended for ShadowPlay and driver update notifications.

## 4. NVIDIA PhysX

- **Download:** https://www.nvidia.com/en-us/drivers/physx/physx-9-21-0713-driver/
- **Action:** Download and run the PhysX System Software installer. Accept defaults.
- **Verify:** Check Add/Remove Programs for NVIDIA PhysX System Software entry.
- **Notes:** Required by some games and physics-intensive applications. Usually bundled with the GPU driver installer but may need a separate install if you did a minimal GPU driver install.

## 5. NVIDIA HD Audio Driver

- **Download:** https://www.nvidia.com/en-us/geforce/drivers/
- **Action:** The NVIDIA HD Audio driver is included in the GPU driver package. If it was deselected during custom GPU driver install, re-run the GPU driver installer and ensure HD Audio is checked.
- **Verify:** Open Device Manager and confirm "NVIDIA High Definition Audio" appears under Sound, video and game controllers without errors.
- **Notes:** Required for audio output over HDMI/DisplayPort from the GPU. If you only use dedicated audio devices (Focusrite, Sound Blaster), this can be skipped.

## 6. Realtek Ethernet Controller Driver

- **Download:** https://www.realtek.com/Download/List?cate_id=584
- **Action:** Download the latest Realtek Ethernet driver for your motherboard's LAN chipset (usually 2.5GbE for modern boards). Run the installer and reboot when prompted.
- **Verify:** Open Device Manager and confirm the Realtek Ethernet adapter appears under Network adapters without errors. Check network connectivity.
- **Notes:** Windows Update usually installs a functional Realtek driver, but the manufacturer driver may offer better performance and additional features. Install after chipset drivers.

## 7. Marvell FastLinQ Edge Network Adapter

- **Download:** https://www.marvell.com/support/downloads.html
- **Action:** Navigate to the FastLinQ (QLogic) section, select your adapter model, download the driver package, and run the installer.
- **Verify:** Open Device Manager and confirm the Marvell network adapter appears under Network adapters without errors.
- **Notes:** Only needed if your motherboard has a Marvell 10GbE or AQtion network interface in addition to the Realtek LAN.

## 8. Realtek Audio Driver

- **Download:** https://www.realtek.com/Download/List?cate_id=593
- **Action:** Download the latest Realtek High Definition Audio driver for your motherboard codec (check motherboard specs for the exact codec, e.g. ALC4080, ALC1220). Run the installer and reboot.
- **Verify:** Open Device Manager and confirm "Realtek High Definition Audio" appears under Sound, video and game controllers without errors.
- **Notes:** Install after chipset drivers. The motherboard manufacturer may also provide a customized Realtek driver on their support page.

## 9. Realtek Audio Control

- **Download:** https://apps.microsoft.com/detail/9p2b8mcsvpln
- **Action:** Install Realtek Audio Control from the Microsoft Store (or it may auto-install with the Realtek audio driver). This provides the configuration UI for the onboard Realtek audio codec.
- **Verify:** Launch Realtek Audio Control from the Start menu and confirm it detects your audio outputs and inputs.
- **Notes:** This is the MSIX/Store version of the Realtek audio control panel. It replaces the older Realtek HD Audio Manager.

## 10. Focusrite Audio Interface Drivers

- **Download:** https://downloads.focusrite.com/focusrite
- **Action:** Select your Focusrite model (e.g. Scarlett 2i2, Scarlett 4i4). Download and install the Focusrite Control software bundle, which includes the USB audio drivers. Follow the on-screen instructions and connect the interface when prompted.
- **Verify:** Open Focusrite Control and confirm the interface is detected. Check Windows Sound Settings to verify the Focusrite appears as an audio input/output device.
- **Notes:** Install after chipset drivers so USB controller support is in place. If the interface is not detected, try a different USB port (prefer rear motherboard USB ports over front panel).

## 11. Creative Sound Blaster Drivers

- **Download:** https://support.creative.com/
- **Action:** Navigate to Downloads, select your Sound Blaster model, and download the latest driver package. Run the installer and follow prompts. The Creative App may also be installed for configuration.
- **Verify:** Open Device Manager and confirm the Sound Blaster appears under "Sound, video and game controllers" without errors. Check Windows Sound Settings to verify it appears as an audio device.
- **Notes:** Install after chipset drivers. If using both Focusrite and Sound Blaster, configure default audio devices in Windows Sound Settings after both are installed. The Focusrite is typically preferred for recording; Sound Blaster for speakers/headphones.

## 12. Creative Sound Blaster USB Audio Driver

- **Download:** https://support.creative.com/
- **Action:** If your Sound Blaster connects via USB (e.g. Sound Blaster X3, X4, G6), download the USB-specific driver from Creative Support for your model. Run the installer.
- **Verify:** Open Device Manager and confirm the USB Sound Blaster appears under Sound devices without errors. Check that it is selectable as an audio output in Windows Sound Settings.
- **Notes:** This is separate from the PCIe Sound Blaster driver. Only needed for USB-connected Creative audio devices.

## 13. Creative Sound Blaster Connect 2

- **Download:** https://support.creative.com/
- **Action:** Download Sound Blaster Connect 2 software from Creative Support for your Sound Blaster model. This provides the configuration UI, EQ settings, and audio profiles.
- **Verify:** Launch Sound Blaster Connect 2 and confirm it detects your Sound Blaster device and allows configuration changes.
- **Notes:** This is the companion app for Sound Blaster devices. Install after the Sound Blaster driver is installed.

## 14. Creative USB Native ASIO

- **Download:** https://support.creative.com/
- **Action:** Download the Creative USB Native ASIO driver from Creative Support. This provides low-latency ASIO support for USB Sound Blaster devices used in audio production.
- **Verify:** Open your DAW (e.g. Reaper, Ableton) and confirm Creative ASIO appears as an available audio driver option.
- **Notes:** Only needed if using the Sound Blaster for audio production/recording workflows that require ASIO. Not needed for general audio playback.
