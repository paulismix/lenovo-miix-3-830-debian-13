# 2. Prepare the installation USB stick

## Why the official ISO does not boot

The tablet's firmware is **32-bit UEFI**. It only starts `\EFI\BOOT\BOOTIA32.EFI`.
Debian 13 amd64 images (checked: `debian-13.8.0-amd64-DVD-1.iso`) contain only
`bootx64.efi` / `grubx64.efi`, so the USB stick does not even appear in the
boot menu. The DVD *does* contain the `grub-efi-ia32` packages, so once the
installer is running it installs a 32-bit GRUB on the tablet by itself.

`scripts/build-ia32-iso.sh` adds the missing loader:

1. reads the GRUB version shipped on the ISO (e.g. `2.12-9+deb13u4`),
2. downloads the matching official signed package
   `grub-efi-ia32-signed_1+2.12+9+deb13u4_i386.deb` from deb.debian.org and
   takes `gcdia32.efi.signed` (the CD/USB variant of GRUB),
3. builds a new, larger EFI image (the original `efi.img` has only ~14 kB free)
   containing the original files plus `EFI/boot/bootia32.efi`,
4. adds the `i386-efi` GRUB modules from the ISO's own `grub-efi-ia32-bin` package,
5. rebuilds the ISO with `xorriso -boot_image any replay`, which keeps the
   original BIOS/UEFI/hybrid-USB boot setup and points the EFI partition at the
   new image,
6. verifies that `bootia32.efi` is present.

The resulting ISO still boots on normal 64-bit UEFI PCs and legacy BIOS.

## Which image

Use the **DVD-1** image: it contains Xfce and all firmware, so the installation
works without network access.

- Index: <https://cdimage.debian.org/debian-cd/current/amd64/iso-dvd/>
- File: `debian-13.X.Y-amd64-DVD-1.iso` (~3.7 GB) and `SHA256SUMS`

The netinst image would also work after patching, but then the installer
needs a working network connection (Wi-Fi works in the installer, but DVD-1
avoids the dependency).

## Steps (macOS)

```bash
# tools (once)
brew install xorriso mtools

# download + verify (replace X.Y with the current version)
mkdir -p iso && cd iso
curl -fL -C - -O https://cdimage.debian.org/debian-cd/current/amd64/iso-dvd/debian-13.X.Y-amd64-DVD-1.iso
curl -fsSL -O https://cdimage.debian.org/debian-cd/current/amd64/iso-dvd/SHA256SUMS
shasum -a 256 -c SHA256SUMS --ignore-missing
cd ..

# patch
scripts/build-ia32-iso.sh iso/debian-13.X.Y-amd64-DVD-1.iso
# -> iso/debian-13.X.Y-amd64-DVD-1-ia32.iso

# write to the USB stick (lists external disks, asks twice, uses sudo dd)
scripts/make-usb-macos.sh iso/debian-13.X.Y-amd64-DVD-1-ia32.iso
```

After writing, macOS may say the disk is not readable → choose **Ignore/Eject**,
never "Initialize".

## Steps (Linux)

```bash
sudo apt install xorriso mtools libarchive-tools curl
scripts/build-ia32-iso.sh debian-13.X.Y-amd64-DVD-1.iso
lsblk                                   # identify the USB stick, e.g. /dev/sdb
sudo dd if=debian-13.X.Y-amd64-DVD-1-ia32.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

⚠️ Writing to the wrong device destroys its data. Check size and model first.
