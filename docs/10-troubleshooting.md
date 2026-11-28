# 10. Troubleshooting

## The USB stick is not in the Boot Menu
- Secure Boot must be disabled.
- The ISO must be patched with `scripts/build-ia32-iso.sh` (official ISOs lack `bootia32.efi`).
- Write the image with `dd`/`make-usb-macos.sh`, not a tool that copies files.
- Try another stick (USB 2.0 sticks are often more reliable) or connect it without a hub.

## "Please insert the disc labeled 'Debian GNU/Linux … DVD Binary-1'"
See [04-install-debian.md](04-install-debian.md#known-issue-please-insert-the-disc-labeled-debian-gnulinux--dvd-binary-1):
`mkdir -p /target/media/cdrom; mount --bind /cdrom /target/media/cdrom`.

## Installer or system freezes during boot
- Add `intel_idle.max_cstate=1` to the `linux` line in GRUB (`e`, then Ctrl+X).
- Black screen in the installer: also `nomodeset` (installation only).
- Permanently: `post-install.sh` sets `intel_idle.max_cstate=1`.

## "No bootable device" after the installation
The firmware does not find GRUB. Boot the USB stick → *Advanced options → Rescue mode* →
select the root partition (`/dev/mmcblk1p2`) → *Execute a shell in …*:
```sh
grub-install --target=i386-efi --efi-directory=/boot/efi --removable
grub-install --target=i386-efi --efi-directory=/boot/efi --bootloader-id=debian
update-grub
ls /boot/efi/EFI/BOOT/        # BOOTIA32.EFI
```

## Picture upside down / touch does not match
```bash
sudo ROTATE=left bash ~/post-install.sh && sudo reboot     # or right/normal/inverted
```
Runtime test without reboot: `miix-rotate left`.

## Long-press does not open a menu
```bash
systemctl status miix-longpress           # must be active
journalctl -u miix-longpress -b           # "Watching /dev/input/eventN (GDIX1000:00 27C6:1002)"
xinput list | grep miix-longpress         # virtual mouse must exist
```
If the log shows `Waiting for device`, check the touchscreen name with
`cat /proc/bus/input/devices` and set `MIIX_TOUCH_NAME` in the service file.
Holding but moving more than ~4 mm cancels the right click (`MIIX_MOVE`).

## No sound
```bash
aplay -l                              # card bytcr-rt5640 must exist
wpctl status                          # sink "Built-in Audio ... Speaker"
wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.8
pw-play /usr/share/sounds/alsa/Front_Center.wav
```
If PulseAudio is still installed and logs "Failed to find a working profile",
run `post-install.sh` (default `AUDIO=pipewire`).

## Volume buttons do nothing
Add the PulseAudio plugin to the panel (`bash ~/user-tweaks.sh`). Check the keys
arrive: `xmodmap -pke | grep -i audio` shows `XF86AudioRaiseVolume`.

## On-screen keyboard does not appear
`bash ~/user-tweaks.sh`, then use the floating keyboard icon. Auto-show depends on
the application's accessibility support (works in GTK apps).

## Brightness cannot be changed
`ls /sys/class/backlight/` must show `intel_backlight`. If only `acpi_video0`:
add `pwm-lpss` and `pwm-lpss-platform` to `/etc/initramfs-tools/modules`,
`sudo update-initramfs -u`, reboot (done by `post-install.sh`).

## Wi-Fi unstable
```bash
lsmod | grep r8723bs
sudo apt install firmware-realtek
cat /etc/NetworkManager/conf.d/wifi-powersave.conf     # wifi.powersave = 2
```

## Not charging / battery
- Most OTG hubs prevent charging - charge without the hub.
- `upower -i $(upower -e | grep -i bat)` shows capacity and state.

## Slow system
- `cat /proc/swaps` must list `/dev/zram0`.
- Stay with Xfce/LXQt, limit browser tabs, disable unneeded services.

## Silead touchscreen
Some Bay Trail tablets (possibly other MIIX revisions) use a Silead (`MSSL1680`,
`GSL…`) controller instead of Goodix. It needs a firmware file in
`/lib/firmware/silead/` (the exact name is in `dmesg`: *Direct firmware load for
silead/…fw failed*). Sources: <https://github.com/onitake/gsl-firmware>
(firmware and an extractor for the Windows driver). Back up the Windows driver
before installing, e.g. from the installer's rescue shell:
```sh
mkdir /win && mount -t ntfs3 -o ro /dev/mmcblk1pN /win   # the large NTFS partition
find /win/Windows/System32/DriverStore/FileRepository -iname '*sile*' -o -iname '*gsl*'
```
The test unit (Goodix) did not need this.
