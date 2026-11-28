#!/bin/bash
# Write an ISO image to a USB stick on macOS (with safety checks).
# Usage: ./make-usb-macos.sh /path/to/image.iso
# On Linux use: sudo dd if=image.iso of=/dev/sdX bs=4M status=progress conv=fsync
set -euo pipefail

ISO="${1:-}"
if [[ -z "$ISO" || ! -f "$ISO" ]]; then
  echo "Usage: $0 /path/to/image.iso" >&2
  exit 1
fi

echo "== ISO: $ISO ($(du -h "$ISO" | cut -f1))"
echo
echo "== External physical disks:"
diskutil list external physical
echo
read -r -p "Enter the USB disk identifier (e.g. disk4): " DISK
DISK="${DISK#/dev/}"

if [[ ! "$DISK" =~ ^disk[0-9]+$ ]]; then
  echo "Invalid identifier: $DISK" >&2; exit 1
fi

INFO="$(diskutil info "/dev/$DISK")" || { echo "Disk /dev/$DISK does not exist." >&2; exit 1; }
if ! grep -qE 'Device Location:\s+External|Removable Media:\s+Removable' <<<"$INFO"; then
  echo "/dev/$DISK does not look like an external/removable disk. Aborting to be safe." >&2
  exit 1
fi
if grep -qE 'Internal:\s+Yes' <<<"$INFO"; then
  echo "/dev/$DISK is an internal disk. Aborting." >&2; exit 1
fi

echo
grep -E 'Device / Media Name|Disk Size|Device Location|Protocol' <<<"$INFO" || true
echo
echo "!!! ALL DATA on /dev/$DISK will be ERASED !!!"
read -r -p "Type '$DISK' again to confirm: " CONFIRM
[[ "$CONFIRM" == "$DISK" ]] || { echo "Not confirmed, aborting."; exit 1; }

diskutil unmountDisk "/dev/$DISK"
echo "== Writing (5-20 min, sudo will ask for your password)..."
sudo dd if="$ISO" of="/dev/r$DISK" bs=4m status=progress
sync
echo "== Done, ejecting."
diskutil eject "/dev/$DISK" || true
echo "If macOS says the disk is not readable, choose Ignore/Eject - do NOT initialize it."
