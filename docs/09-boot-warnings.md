# 9. Boot log warnings explained

Collected with `sudo dmesg --level=err,warn` and `sudo journalctl -b -p 4`
on a fresh install. Fixes are applied by `post-install.sh` (steps 5-7).

## Fixed

| Message | Cause | Fix |
|---|---|---|
| `i915 … [drm] *ERROR* [CONNECTOR:…:DSI-1] Failed to get the SoC PWM chip` | the LPSS PWM driver loads after i915 → no `intel_backlight` (only a non-working `acpi_video0`) | `pwm-lpss`, `pwm-lpss-platform` in `/etc/initramfs-tools/modules` + `update-initramfs -u` |
| `pulseaudio: Failed to find a working profile` | PulseAudio + `bytcr-rt5640` UCM | PipeWire + WirePlumber |
| `ModemManager … port context already scheduled` | no modem in this tablet | `apt purge modemmanager` |
| `NetworkManager … set-hw-addr: new MAC address … not successfully set (scanning)` | RTL8723BS cannot randomise the MAC while scanning | `wifi.scan-rand-mac-address=no` |
| `bluetooth.service: ConfigurationDirectory 'bluetooth' already exists but the mode is different` | `/etc/bluetooth` is 755, unit wants 555 | `chmod 555 /etc/bluetooth` |
| `Unable to acquire registry: … org.gnome.evolution.dataserver.Sources5: Unit evolution-source-registry.service not found` | `obexd` (Bluetooth file transfer) looks for Evolution contacts | `systemctl --global mask obex.service` (undo with `unmask`; BT file transfer is disabled) |
| `90-alsa-restore.rules:18 GOTO="alsa_restore_std" has no matching label` | typo in Debian alsa-utils 1.2.14: the second label is `alsa_restore_go` instead of `alsa_restore_std` | fixed copy in `/etc/udev/rules.d/90-alsa-restore.rules` (overrides `/usr/lib`; remove it once Debian fixes the package) |

## Harmless / cannot be fixed

| Message | Why it is fine |
|---|---|
| `ACPI Error: No handler for Region [XSCG] … [GenericSerialBus]`, `Aborting method \_SB.I2C4._PS0`, `\_SB.GPO2._E12` (4 lines) | BIOS ACPI tables (2014) reference an I2C/PMIC opregion Linux does not implement. Everything works; no BIOS updates exist. |
| `[Firmware Bug]: TSC ADJUST …`, `ACPI: thermal: [Firmware Bug]: No valid trip points!`, `hpet: number irqs doesn't agree…`, `esrt: ESRT header is not in the memory map` | firmware quirks the kernel works around |
| `r8723bs: module is from the staging directory` | informational, the driver works |
| `bgscan simple: Failed to enable signal strength monitoring` | r8723bs lacks this feature; Wi-Fi works |
| `kxcjk1013 … supply vdd not found, using dummy regulator` | normal for ACPI devices |
| `iio-sensor-proxy: Could not find trigger name…`, `Unable to enable ring buffer…` | accelerometer has no trigger; iio-sensor-proxy falls back to polling (auto-rotation is not used here) |
| `mei_txe … can't derive routing for PCI INT A` | TXE (TPM-like) engine, unused |
| `colord: failed to get edid data: EDID length is too small` | DSI panels have no EDID |
| `upowerd: USB power supply … axp288_charger without usb_type property` | kernel driver detail; battery reporting works |
| `wireplumber: wp-node: failed to create node from factory 'spa-node-factory'` | an optional node (no camera support); audio works |
| `gpio gpiochip3: (INT0002 Virtual GPIO): not an immutable chip` | kernel developer warning |

After the fixes, the test unit showed no failed systemd units, and the only
`-p 3` (error) lines left were the 4 ACPI lines (`bgscan simple` appears on some boots).
