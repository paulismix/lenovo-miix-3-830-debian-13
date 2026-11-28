# 5. Post-install setup

## Get the scripts onto the tablet

Either over the network (recommended, see [08-remote-management.md](08-remote-management.md)):

```bash
scp scripts/* user@tablet-ip:~/
```

or with a FAT32 USB stick: copy `scripts/` to it, then on the tablet
`cp -r /media/$USER/<stick>/scripts ~/`.

## Run it

```bash
bash ~/collect-info.sh          # optional: hardware report in ~/miix3-info-*.txt
sudo bash ~/post-install.sh     # ~5-10 minutes with Wi-Fi
sudo reboot
```

Options: `ROTATE=right|left|normal|inverted` (default `right` = landscape with
the tested orientation), `AUDIO=keep` to keep PulseAudio, `CLEANUP=no` to skip
step 7. The script is idempotent; run it again to change the rotation:
`sudo ROTATE=left bash ~/post-install.sh && sudo reboot`.

## What it does

| Step | What | Why |
|---|---|---|
| 1 | Ensures `non-free-firmware` in APT sources; installs `firmware-realtek`, `firmware-intel-sound`, `firmware-sof-signed`, `alsa-ucm-conf`, `onboard`, `zram-tools`, `tlp`, `exfatprogs`, `xinput`, … | firmware and tools used later |
| 2 | Replaces PulseAudio with **PipeWire** + WirePlumber | PulseAudio logs *"Failed to find a working profile"* for `bytcr-rt5640`; PipeWire picks the UCM profile → "Built-in Audio Mono Speaker" + internal microphone |
| 3 | zram swap (zstd, 60 % of RAM) | only 2 GB RAM |
| 4 | Kernel parameters `intel_idle.max_cstate=1` and `fbcon=rotate:N`; GRUB reinstalled to the removable path | known Bay Trail C-state freezes; console rotation; firmware fallback boot path |
| 5 | Adds `pwm-lpss`, `pwm-lpss-platform` to the initramfs | otherwise `i915 … Failed to get the SoC PWM chip` and no working brightness control; afterwards `/sys/class/backlight/intel_backlight` exists |
| 6 | NetworkManager: Wi-Fi power saving off, no MAC randomisation while scanning | RTL8723BS stability; removes a warning |
| 7 | Cleanup: purge ModemManager, fix `/etc/bluetooth` mode, mask `obex.service`, fix a Debian `90-alsa-restore.rules` typo | silences boot warnings - see [09-boot-warnings.md](09-boot-warnings.md) |
| 8 | `/etc/X11/xorg.conf.d/30-miix-rotate.conf`: `Monitor "DSI-1"` with `Option "Rotate" "right"` | landscape everywhere, including the LightDM login screen |
| 9 | `/etc/udev/rules.d/99-miix-touch.rules`: `LIBINPUT_CALIBRATION_MATRIX` for `GDIX1000:00 27C6:1002` | touch follows the rotated picture |
| + | `/usr/local/bin/miix-rotate normal\|right\|left\|inverted` | change rotation at runtime (until reboot) |

Rotation matrices used (libinput, first two rows):

| ROTATE | Matrix | fbcon |
|---|---|---|
| normal | `1 0 0 0 1 0` | 0 |
| right | `0 1 0 -1 0 1` | 1 |
| inverted | `-1 0 1 0 -1 1` | 2 |
| left | `0 -1 1 1 0 0` | 3 |

## Checks after reboot

```bash
xrandr | grep DSI-1                         # ... 1024x768+0+0 right ...
ls /sys/class/backlight/                    # intel_backlight
wpctl status | sed -n '/Sinks/,/Sources/p'  # Built-in Audio ... Speaker
pw-play /usr/share/sounds/alsa/Front_Center.wav
cat /proc/swaps                             # /dev/zram0
systemctl --failed                          # nothing
```
