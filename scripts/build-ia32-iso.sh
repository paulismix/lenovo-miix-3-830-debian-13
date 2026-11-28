#!/bin/bash
# Add a 32-bit UEFI boot loader (bootia32.efi) to a Debian amd64 installer ISO,
# so it can boot on Intel Bay Trail tablets with 32-bit UEFI firmware.
#
# Result: <iso>-ia32.iso that boots on 32-bit AND 64-bit UEFI (and legacy BIOS)
# and installs a 64-bit Debian. The installer itself already ships grub-efi-ia32
# on the DVD, so only the ISO boot loader is missing.
#
# Requires (macOS): brew install xorriso mtools   (bsdtar and curl ship with macOS)
# Works on Linux too (apt install xorriso mtools libarchive-tools curl).
#
# Usage: ./build-ia32-iso.sh debian-13.x.x-amd64-DVD-1.iso [output.iso]
set -euo pipefail

ISO="${1:?Usage: $0 debian-amd64.iso [output.iso]}"
OUT="${2:-${ISO%.iso}-ia32.iso}"
[[ -f "$ISO" ]] || { echo "File not found: $ISO" >&2; exit 1; }
ISO="$(cd "$(dirname "$ISO")" && pwd)/$(basename "$ISO")"
case "$OUT" in /*) ;; *) OUT="$PWD/$OUT";; esac

for t in xorriso mcopy mformat mdir bsdtar curl; do
  command -v "$t" >/dev/null || { echo "Missing tool: $t (brew install xorriso mtools)" >&2; exit 1; }
done

WORK="$(mktemp -d "${TMPDIR:-/tmp}/ia32iso.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT
echo "== Work dir: $WORK"

# 1) GRUB version on the ISO -> matching signed ia32 GRUB from the Debian archive
BIN_DEB="$(bsdtar -tf "$ISO" | grep -E '^pool/main/g/grub2/grub-efi-ia32-bin_.*_amd64\.deb$' | head -1)"
[[ -n "$BIN_DEB" ]] || { echo "grub-efi-ia32-bin not found on the ISO - unsupported image." >&2; exit 1; }
VER="$(basename "$BIN_DEB" | sed -E 's/^grub-efi-ia32-bin_(.*)_amd64\.deb$/\1/')"   # e.g. 2.12-9+deb13u4
SVER="1+${VER//-/+}"                                                             # e.g. 1+2.12+9+deb13u4
SIGNED="grub-efi-ia32-signed_${SVER}_i386.deb"
echo "== GRUB $VER, downloading $SIGNED"
mkdir -p "$WORK/signed" "$WORK/bin"
curl -fsSL -o "$WORK/signed/$SIGNED" "https://deb.debian.org/debian/pool/main/g/grub-efi-ia32-signed/$SIGNED"
(cd "$WORK/signed" && bsdtar -xf "$SIGNED" && bsdtar -xf data.tar.*)
GCD="$WORK/signed/usr/lib/grub/i386-efi-signed/gcdia32.efi.signed"
[[ -f "$GCD" ]] || { echo "gcdia32.efi.signed missing in the package" >&2; exit 1; }

# 2) i386-efi GRUB modules, taken from the package that is already on the ISO
(cd "$WORK/bin" && bsdtar -xf "$ISO" "$BIN_DEB" && bsdtar -xf "$BIN_DEB" && bsdtar -xf data.tar.*)
MODS="$WORK/bin/usr/lib/grub/i386-efi"
[[ -d "$MODS" ]] || { echo "Could not unpack i386-efi modules" >&2; exit 1; }
mkdir -p "$WORK/i386-efi"
cp "$MODS"/*.mod "$MODS"/*.lst "$WORK/i386-efi/" 2>/dev/null || true
echo "source /boot/grub/grub.cfg" > "$WORK/i386-efi/grub.cfg"

# 3) New, larger efi.img = original content + EFI/boot/bootia32.efi
#    (the original FAT image has only ~14 kB free)
xorriso -osirrox on -indev "$ISO" -extract /boot/grub/efi.img "$WORK/efi-old.img" >/dev/null 2>&1
mkdir -p "$WORK/esp"
mcopy -s -n -i "$WORK/efi-old.img" "::*" "$WORK/esp/"
EFIDIR="$(find "$WORK/esp" -maxdepth 1 -type d -iname efi | head -1)"
BOOTDIR="$(find "$EFIDIR" -maxdepth 1 -type d -iname boot | head -1)"
[[ -n "$BOOTDIR" ]] || { echo "EFI/boot not found in the original efi.img" >&2; exit 1; }
cp "$GCD" "$BOOTDIR/bootia32.efi"
echo "== New EFI partition content:"; (cd "$WORK/esp" && find . -type f | sort)

dd if=/dev/zero of="$WORK/efi.img" bs=1048576 count=12 2>/dev/null
mformat -i "$WORK/efi.img" -T 24576 -h 64 -s 32 ::
(cd "$WORK/esp" && mcopy -s -i "$WORK/efi.img" ./* ::/)

# 4) Rebuild the ISO, replaying the original boot setup (BIOS, UEFI, hybrid USB)
echo "== Original boot setup:"
xorriso -indev "$ISO" -report_el_torito as_mkisofs 2>/dev/null
rm -f "$OUT"
xorriso -indev "$ISO" -outdev "$OUT" \
  -map "$WORK/efi.img" /boot/grub/efi.img \
  -map "$WORK/i386-efi" /boot/grub/i386-efi \
  -boot_image any replay

# 5) Verify
echo "== Verifying result:"
xorriso -indev "$OUT" -report_el_torito plain 2>/dev/null | grep -iE 'El Torito|efi|boot img' || true
xorriso -osirrox on -indev "$OUT" -extract /boot/grub/efi.img "$WORK/efi-check.img" >/dev/null 2>&1
if mdir -/ -i "$WORK/efi-check.img" ::/ | grep -qi bootia32; then
  echo "OK: bootia32.efi is present in the EFI partition"
else
  echo "ERROR: bootia32.efi not found in the new ISO" >&2; exit 1
fi
ls -lh "$OUT"
echo "Done: $OUT"
echo "Write it to a USB stick, e.g.: scripts/make-usb-macos.sh \"$OUT\""
