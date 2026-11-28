# 4. Installing Debian 13

⚠️ This erases Windows and everything on the eMMC.

## Start the installer with one extra parameter

1. In the Debian GRUB menu highlight **Install** (text mode) and press **`e`**.
2. Go to the end of the line starting with `linux` (after `quiet`), add a space and:
   ```
   grub-installer/force-efi-extra-removable=true
   ```
3. Boot with **Ctrl+X**.

This preseeds the installer to also put GRUB at `\EFI\BOOT\BOOTIA32.EFI`
(the "removable media path"). Bay Trail firmware often ignores NVRAM boot
entries and only starts that file. Alternative: *Advanced options → Expert
install* and answer **Yes** to "Force GRUB installation to the EFI removable
media path?".

If the installer freezes or the screen goes black right after boot, add
`intel_idle.max_cstate=1` (and, only for the installation, `nomodeset`) the same way.
This was **not** needed on the test unit.

## Installer choices

| Screen | Choice |
|---|---|
| Language, location, keyboard | as you like |
| Network | Wi-Fi (`wlan0`) works in the installer - connect, or continue without network (DVD-1 has everything) |
| Hostname | e.g. `miix3`, domain empty |
| Root password | **leave empty** → your user gets `sudo` |
| User | your name and password |
| Partitioning | **Guided - use entire disk** → the **~29 GB `mmcblk` device** (NOT `sda`, that is the USB stick) → *All files in one partition* → write changes: Yes |
| Scan extra media | No |
| Network mirror | Yes if Wi-Fi works (gets updates), otherwise No |
| Popularity contest | your choice |
| **Software selection** | **untick GNOME** (space bar), tick **Xfce**, **SSH server**, **standard system utilities** |
| GRUB | installed automatically as `grub-efi-ia32` (32-bit UEFI is detected) |

Resulting layout on the test unit: `mmcblk1p1` EFI 976 MB (vfat),
`mmcblk1p2` / 26.7 GB (ext4), `mmcblk1p3` swap 1.5 GB.

## Known issue: "Please insert the disc labeled 'Debian GNU/Linux … DVD Binary-1'"

It appeared during *Select and install software* (after choosing Xfce):
the installation medium was no longer bind-mounted into the target system
(`/target/media/cdrom` missing). The ISO itself is fine. Fix:

1. **Ctrl+Alt+F2**, Enter:
   ```
   ls /cdrom                       # should list dists, pool, install.amd ...
   # if empty:  ls /dev/sd*   then   mount -t iso9660 -o ro /dev/sdX /cdrom
   mkdir -p /target/media/cdrom
   mount --bind /cdrom /target/media/cdrom
   ls /target/media/cdrom          # dists, pool ...
   ```
2. **Ctrl+Alt+F1** → **Continue**. Repeat if it shows up again.

Changing USB ports did not help - it is not a USB disconnect.

## Before the final reboot

When "Installation complete" appears, **do not press Continue yet**.
Press Ctrl+Alt+F2 and check:

```
ls /target/boot/efi/EFI/*
```

`BOOT/BOOTIA32.EFI` must exist (plus `debian/`). If it is missing:

```
chroot /target grub-install --target=i386-efi --efi-directory=/boot/efi --removable
```

Then Ctrl+Alt+F1, remove the USB stick, **Continue**.

## First boot

The tablet boots from eMMC into the LightDM login screen. The picture is in
**portrait** orientation and touch acts like a mouse - both are expected and
fixed in [05-post-install.md](05-post-install.md) and
[06-touch-and-desktop.md](06-touch-and-desktop.md).
