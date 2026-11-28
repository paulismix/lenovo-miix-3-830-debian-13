# AGENTS.md - Lenovo MIIX 3-830 (80JB) reinstall to Debian 13: runbook for AI agents

This file lets an AI coding agent (Claude Code, Codex, etc.) reproduce the
installation of Debian 13 + Xfce on a **Lenovo MIIX 3-830 (model 80JB)**.
Follow the phases in order. Each step has a command, a **check** with the
expected result, and what to do on failure. Human-only actions are marked
**[HUMAN]** - stop and ask the user to do them; you cannot press tablet buttons.

Human-readable background for every step is in `docs/`.

## Ground rules

- Talk to the user in their language; keep instructions for **[HUMAN]** steps short and numbered.
- Never write to a disk you have not identified by size/model. The tablet's eMMC is ~29.1 GB
  (`mmcblk1` with `mmcblk1boot0/1`), the microSD is a separate `mmcblkN` without boot partitions,
  the USB stick is `sdX`.
- `sudo` on the tablet asks for a password. Either let the user run sudo commands
  (`ssh -t user@tablet 'sudo ...'`), or - only with the user's explicit consent - configure
  passwordless sudo (see Phase 5). Never ask the user to paste their password into the chat.
- Do not use `pkill -f <name>` over SSH: the pattern matches the SSH shell's own command line
  and kills your session (exit 255). Use `pkill -x`, or anchor the pattern (`pgrep -f '^/usr/bin/...'`).
- `swapon`, `iw` etc. live in `/usr/sbin`, which is not in a normal user's PATH over SSH; use
  `cat /proc/swaps` or `sudo`.
- When running GUI commands over SSH, export:
  `DISPLAY=:0 XAUTHORITY=$HOME/.Xauthority DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u)/bus`
- `udisksctl mount` and `systemctl reboot` without sudo fail over SSH (polkit: not an active
  session). Use `sudo`.
- Sandboxed agents: downloads from `cdimage.debian.org` redirect to a mirror host
  (e.g. `*.ftp.acc.umu.se`); allow it. SSH/ping to the tablet's LAN IP may need to run outside
  the sandbox.

## Phase 0 - Facts you can rely on (verified)

| Item | Value |
|---|---|
| CPU / firmware | Atom Z3735F, **32-bit UEFI** (`/sys/firmware/efi/fw_platform_size` = `32`) |
| Firmware menu | Power off -> hold **Volume +**, press **Power** -> "Novo Menu" (Normal Startup / BIOS Setup / Boot Menu / System Recovery). Navigate with Volume +/-, select with Power. |
| Display | X output `DSI-1`, 768x1024, native portrait |
| Touchscreen | input name `GDIX1000:00 27C6:1002` (Goodix via i2c-hid/hid-multitouch, no firmware file needed), range 0-4096, ~34 units/mm, reported as XI2 touch (`XITouchClass`) |
| Audio | ALSA card `bytcr-rt5640`; works with PipeWire, **not** with PulseAudio |
| Wi-Fi/BT | RTL8723BS (`r8723bs`, `hci_uart`), firmware `firmware-realtek` |
| Backlight | needs `pwm-lpss`, `pwm-lpss-platform` in initramfs -> `/sys/class/backlight/intel_backlight` |
| Volume keys | gpio-keys -> `XF86AudioRaiseVolume`/`XF86AudioLowerVolume` |
| eMMC layout after guided install | `mmcblk1p1` EFI (vfat), `mmcblk1p2` / (ext4), `mmcblk1p3` swap |

## Phase 1 - Build the installer ISO (on the user's computer)

1. Find the current DVD-1 image and its checksum:
   ```bash
   curl -s https://cdimage.debian.org/debian-cd/current/amd64/iso-dvd/SHA256SUMS | grep -- '-DVD-1.iso'
   ```
2. Download it into `iso/` (git-ignored) and verify:
   ```bash
   mkdir -p iso && cd iso
   curl -fL -C - -O https://cdimage.debian.org/debian-cd/current/amd64/iso-dvd/debian-13.X.Y-amd64-DVD-1.iso
   shasum -a 256 debian-13.X.Y-amd64-DVD-1.iso   # must equal the SHA256SUMS line
   ```
3. Tools: macOS `brew install xorriso mtools` (may need **[HUMAN]** if your sandbox blocks Homebrew);
   Linux `apt install xorriso mtools libarchive-tools`.
4. Build:
   ```bash
   scripts/build-ia32-iso.sh iso/debian-13.X.Y-amd64-DVD-1.iso
   ```
   **Check:** output ends with `OK: bootia32.efi is present in the EFI partition` and
   `iso/debian-13.X.Y-amd64-DVD-1-ia32.iso` exists (~3.7 GB).
   Optional deeper check: `xorriso -indev <out.iso> -report_system_area plain` shows MBR partition 2
   type `0xef` pointing to `/boot/grub/efi.img` with 24576 blocks.
5. **[HUMAN]** Write it to a USB stick (interactive, needs sudo):
   `scripts/make-usb-macos.sh iso/debian-13.X.Y-amd64-DVD-1-ia32.iso`
   (Linux: `sudo dd if=... of=/dev/sdX bs=4M status=progress conv=fsync`).

## Phase 2 - Firmware and first boot **[HUMAN]**

Ask the user to:
1. Charge the tablet (it does not charge through most OTG hubs).
2. Connect OTG hub + USB stick + USB keyboard.
3. Power off, hold Volume +, press Power -> Novo Menu -> **BIOS Setup** -> Security -> **Secure Boot: Disabled** -> save (F10 / Save & Exit).
4. Novo Menu -> **Boot Menu** -> the USB stick.

**Check:** the user sees the Debian GRUB menu ("Graphical install / Install / Advanced options").
If the USB is not listed: Secure Boot still on, ISO not patched, or try another stick/port.

Optional sanity check in the installer: choose **Install**, at the language screen press
Ctrl+Alt+F2, Enter, and run:
```
cat /sys/firmware/efi/fw_platform_size              # expect 32
ls /sys/bus/acpi/devices/ | grep -iE 'GDIX|MSSL|GSL' # expect GDIX1000:00 (Goodix)
```
Ctrl+Alt+F1 returns to the installer. If the result is `MSSL`/`GSL` (Silead) instead of Goodix,
the touchscreen needs a firmware file - a different tablet revision; see docs/10-troubleshooting.md.

## Phase 3 - Installation **[HUMAN, guided by you]**

1. In GRUB highlight **Install**, press `e`, append to the `linux` line:
   `grub-installer/force-efi-extra-removable=true`, boot with Ctrl+X.
2. Installer choices: language/keyboard as the user likes; Wi-Fi may be configured (works) or
   skipped (DVD-1 is enough); **root password empty** (user gets sudo); partitioning
   **Guided - use entire disk** on the ~29 GB `mmcblk` device (NOT `sda`), all files in one
   partition; software: **untick GNOME**, tick **Xfce**, **SSH server**, standard utilities.
3. Known issue: during "Select and install software" the installer may ask to
   *"insert the disc labeled 'Debian GNU/Linux ... DVD Binary-1'"*. Fix (Ctrl+Alt+F2, Enter):
   ```
   ls /cdrom            # if empty: ls /dev/sd*; mount -t iso9660 -o ro /dev/sdX /cdrom
   mkdir -p /target/media/cdrom
   mount --bind /cdrom /target/media/cdrom
   ls /target/media/cdrom   # expect dists pool ...
   ```
   Ctrl+Alt+F1 -> Continue. Repeat if it appears again.
4. Before the final reboot (at "Installation complete"), Ctrl+Alt+F2:
   `ls /target/boot/efi/EFI/*` -> **expect `BOOTIA32.EFI`** in `BOOT/`. Then remove the USB stick, Continue.

**Check:** tablet boots from eMMC into the LightDM login (portrait orientation is expected at this point).

## Phase 4 - Remote access

1. **[HUMAN]** On the tablet: `hostname -I` -> tell you the IP; the computer running the agent
   must be on the **same network** (a different VLAN/guest Wi-Fi makes SSH hang at "connecting").
2. **[HUMAN]** On the agent's computer: `ssh-copy-id <user>@<tablet-ip>` (creates key-based login;
   run `ssh-keygen -t ed25519` first if there is no key).
3. **Check:** `ssh -o BatchMode=yes <user>@<tablet-ip> 'hostname; uname -r'` prints without a password prompt.
4. Copy the scripts: `scp scripts/* <user>@<tablet-ip>:~/`
5. Baseline report: `ssh <user>@<tablet-ip> 'bash ~/collect-info.sh'` and inspect it
   (it contains private data - never commit or publish it unredacted).

## Phase 5 - (optional) passwordless sudo

Only if the user explicitly agrees (security trade-off: with autologin and no screen lock, anyone
holding the tablet gets root). **[HUMAN]** runs once:
```bash
ssh -t <user>@<tablet-ip> 'echo "<user> ALL=(ALL) NOPASSWD:ALL" | sudo tee /etc/sudoers.d/90-<user>-nopasswd >/dev/null && sudo chmod 440 /etc/sudoers.d/90-<user>-nopasswd && sudo visudo -c'
```
**Check:** `ssh <user>@<tablet-ip> 'sudo -n true && echo OK'` -> `OK`.
Offer to remove it at the end: `sudo rm /etc/sudoers.d/90-<user>-nopasswd`.

Without it, prefix every sudo step below with `ssh -t ... 'sudo ...'` and let the user type the password.

## Phase 6 - System setup

```bash
ssh <user>@<tablet-ip> 'sudo bash ~/post-install.sh'        # ROTATE=right by default
ssh <user>@<tablet-ip> 'sudo bash ~/install-longpress.sh'
ssh <user>@<tablet-ip> 'sudo bash ~/enable-autologin.sh'    # only if the user wants autologin
ssh <user>@<tablet-ip> '(sleep 1; sudo systemctl reboot) >/dev/null 2>&1 &'
```
Wait until port 22 answers again (~60-90 s), then:
```bash
ssh <user>@<tablet-ip> 'bash ~/user-tweaks.sh'
```

## Phase 7 - Verification (all must pass)

Run on the tablet (via SSH, with the GUI env exported):

| Check | Command | Expected |
|---|---|---|
| Rotation config | `grep Rotate /etc/X11/xorg.conf.d/30-miix-rotate.conf` | `"Rotate" "right"` |
| Screen | `xrandr \| grep DSI-1` | `DSI-1 connected 1024x768+0+0 right (...)` |
| Touch driver | `xinput list-props "GDIX1000:00 27C6:1002" \| grep "libinput Calibration Matrix ("` | `0.000000, 1.000000, 0.000000, -1.000000, 0.000000, 1.000000, ...` |
| Long-press service | `systemctl is-active miix-longpress` and `xinput list \| grep miix-longpress` | `active`, device present |
| Audio | `wpctl status` | sink "Built-in Audio ... Speaker" |
| Backlight | `ls /sys/class/backlight/` | `intel_backlight` |
| Wi-Fi | `nmcli -t -f DEVICE,STATE device \| grep wlan0` | `wlan0:connected` |
| zram | `cat /proc/swaps` | `/dev/zram0` listed |
| Failed units | `systemctl --failed --no-legend` | empty |
| Boot errors | `sudo journalctl -b -p 3 -o cat` | only the 4 known `ACPI Error` lines, sometimes also `bgscan simple` (see docs/09-boot-warnings.md) |
| Onboard | `pgrep -af "^/usr/bin/python3 /usr/bin/onboard"` | exactly one process |
| Volume plugin | `xfconf-query -c xfce4-panel -l -v \| grep pulseaudio` | a `pulseaudio` plugin |

**[HUMAN]** confirms: picture is landscape and readable; tap hits the right spot; holding a finger
~1 s and lifting opens a context menu (`journalctl -u miix-longpress` shows `Right click (held ...)`);
a test sound is audible (`pw-play /usr/share/sounds/alsa/Front_Center.wav`); volume buttons show
an OSD; the Onboard keyboard icon toggles the keyboard. If the picture is upside down:
`sudo ROTATE=left bash ~/post-install.sh && sudo reboot`.

## Phase 8 - Optional extras

- SD card: identify it first (`lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINT`,
  `cat /sys/block/mmcblkN/device/type` -> `SD`), check its content with the user before
  formatting; then follow docs/07-sd-card.md.
- Updates: `sudo apt update && sudo apt full-upgrade`.

## Do not

- Do not use the evdev X driver to get right-click (`EmulateThirdButton`): it was tested and does
  not work because the touchscreen is an XI2 touch device. `install-longpress.sh` removes such a config.
- Do not install GNOME/KDE on this 2 GB device unless the user asks (it works but is slow).
- Do not publish `collect-info.sh` output, photos, or notes with IPs/hostnames/serial numbers.
