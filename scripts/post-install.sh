#!/bin/bash
# Post-install setup of Debian 13 (Xfce) on the Lenovo MIIX 3-830 (model 80JB).
# Run on the tablet: sudo bash post-install.sh
# Options (env): ROTATE=right|left|normal|inverted (default right = landscape)
#                AUDIO=pipewire|keep             (default pipewire)
#                CLEANUP=yes|no                  (default yes, boot-warning fixes, step 7)
#
# Verified hardware: display DSI-1 768x1024 (native portrait), touchscreen
# "GDIX1000:00 27C6:1002" (Goodix via i2c-hid/hid-multitouch), audio bytcr-rt5640,
# Wi-Fi/BT RTL8723BS, accelerometer KXCJ9 (kxcjk_1013), 32-bit UEFI.
# The script is idempotent - safe to run again (e.g. to change ROTATE).
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run with sudo." >&2; exit 1; }

ROTATE="${ROTATE:-right}"
AUDIO="${AUDIO:-pipewire}"
CLEANUP="${CLEANUP:-yes}"
OUTPUT="DSI-1"
TOUCH_NAME="GDIX1000:00 27C6:1002"

case "$ROTATE" in
  normal)   M="1 0 0 0 1 0";    FB=0;;
  right)    M="0 1 0 -1 0 1";   FB=1;;
  inverted) M="-1 0 1 0 -1 1";  FB=2;;
  left)     M="0 -1 1 1 0 0";   FB=3;;
  *) echo "Unknown ROTATE=$ROTATE" >&2; exit 1;;
esac

echo "== 1/9 APT sources (non-free-firmware) and packages"
for f in /etc/apt/sources.list /etc/apt/sources.list.d/debian.sources; do
  [[ -f "$f" ]] || continue
  sed -i -E '/^deb(-src)? http/ { /non-free-firmware/! s/$/ non-free-firmware/ }' "$f"
  sed -i -E '/^Components:/ { /non-free-firmware/! s/$/ non-free-firmware/ }' "$f"
  sed -i -E 's/^(deb cdrom:)/# \1/' "$f"
done
apt-get update
DEBIAN_FRONTEND=noninteractive apt-get install -y \
  firmware-realtek firmware-intel-sound firmware-sof-signed firmware-misc-nonfree \
  alsa-ucm-conf alsa-utils iio-sensor-proxy onboard zram-tools tlp exfatprogs \
  network-manager-gnome blueman pavucontrol xinput x11-xserver-utils util-linux

if [[ "$AUDIO" == "pipewire" ]]; then
  echo "== 2/9 Audio: PipeWire instead of PulseAudio"
  # PulseAudio fails on bytcr-rt5640 ("Failed to find a working profile"); PipeWire + UCM works.
  DEBIAN_FRONTEND=noninteractive apt-get install -y pipewire pipewire-pulse pipewire-alsa wireplumber
  DEBIAN_FRONTEND=noninteractive apt-get purge -y pulseaudio pulseaudio-module-bluetooth 2>/dev/null || true
  systemctl --global enable pipewire.socket pipewire-pulse.socket wireplumber.service || true
fi

echo "== 3/9 zram swap (2 GB RAM)"
cat > /etc/default/zramswap <<'EOF'
ALGO=zstd
PERCENT=60
PRIORITY=100
EOF
systemctl enable zramswap || true
systemctl restart zramswap || true

echo "== 4/9 Kernel parameters (Bay Trail stability + console rotation)"
GRUBF=/etc/default/grub
set_param() {  # add or replace key=value in GRUB_CMDLINE_LINUX_DEFAULT
  local key="${1%%=*}"
  sed -i -E "/^GRUB_CMDLINE_LINUX_DEFAULT=/ s/ ?${key//./\\.}=[^ \"]*//g" "$GRUBF"
  sed -i -E "s/^(GRUB_CMDLINE_LINUX_DEFAULT=\"[^\"]*)\"/\1 $1\"/" "$GRUBF"
}
set_param "intel_idle.max_cstate=1"
set_param "fbcon=rotate:$FB"
update-grub
# also install GRUB to the removable path \EFI\BOOT\BOOTIA32.EFI (firmware fallback)
grub-install --target=i386-efi --efi-directory=/boot/efi --removable || true

echo "== 5/9 Backlight: load the LPSS PWM driver before i915"
# Without it: "i915 ... [CONNECTOR:DSI-1] Failed to get the SoC PWM chip" and no intel_backlight.
for m in pwm-lpss pwm-lpss-platform; do
  grep -qx "$m" /etc/initramfs-tools/modules || echo "$m" >> /etc/initramfs-tools/modules
done
update-initramfs -u

echo "== 6/9 Wi-Fi (RTL8723BS): no power saving, no MAC randomisation while scanning"
mkdir -p /etc/NetworkManager/conf.d
printf '[connection]\nwifi.powersave = 2\n' > /etc/NetworkManager/conf.d/wifi-powersave.conf
printf '[device]\nwifi.scan-rand-mac-address=no\n' > /etc/NetworkManager/conf.d/wifi-no-scan-rand-mac.conf

if [[ "$CLEANUP" == "yes" ]]; then
  echo "== 7/9 Boot warning cleanup"
  # no modem in this tablet
  DEBIAN_FRONTEND=noninteractive apt-get purge -y modemmanager 2>/dev/null || true
  # bluetooth.service: "ConfigurationDirectory 'bluetooth' already exists but the mode is different"
  [[ -d /etc/bluetooth ]] && chmod 555 /etc/bluetooth
  # obexd (Bluetooth file transfer) logs "evolution-source-registry.service not found"
  # undo: sudo systemctl --global unmask obex.service
  systemctl --global mask obex.service || true
  # Debian alsa-utils bug: second LABEL="alsa_restore_go" should be "alsa_restore_std"
  SRC=/usr/lib/udev/rules.d/90-alsa-restore.rules
  if [[ -f "$SRC" && "$(grep -c '^LABEL="alsa_restore_go"' "$SRC")" -ge 2 ]] && ! grep -q '^LABEL="alsa_restore_std"' "$SRC"; then
    sed '0,/^LABEL="alsa_restore_go"/! s/^LABEL="alsa_restore_go"/LABEL="alsa_restore_std"/' "$SRC" \
      > /etc/udev/rules.d/90-alsa-restore.rules
    echo "   fixed copy written to /etc/udev/rules.d/90-alsa-restore.rules"
  fi
fi

echo "== 8/9 Display rotation ($ROTATE) - also applies to the login screen"
mkdir -p /etc/X11/xorg.conf.d
cat > /etc/X11/xorg.conf.d/30-miix-rotate.conf <<EOF
Section "Monitor"
    Identifier "$OUTPUT"
    Option     "Rotate" "$ROTATE"
EndSection
Section "Device"
    Identifier "Intel"
    Driver     "modesetting"
    Option     "Monitor-$OUTPUT" "$OUTPUT"
EndSection
EOF

echo "== 9/9 Touchscreen rotation (libinput calibration matrix)"
cat > /etc/udev/rules.d/99-miix-touch.rules <<EOF
# Lenovo MIIX 3-830: rotate the Goodix touchscreen to match the display ($ROTATE)
ACTION=="add|change", SUBSYSTEM=="input", KERNEL=="event*", ATTRS{name}=="$TOUCH_NAME", ENV{LIBINPUT_CALIBRATION_MATRIX}="$M"
EOF
udevadm control --reload
udevadm trigger --subsystem-match=input --action=change

# helper to change rotation at runtime (until reboot)
cat > /usr/local/bin/miix-rotate <<EOF
#!/bin/bash
# Usage: miix-rotate normal|right|left|inverted  (until reboot; permanent: sudo ROTATE=... bash post-install.sh)
O="\${1:?normal|right|left|inverted}"
case "\$O" in
  normal) M="1 0 0 0 1 0 0 0 1";; right) M="0 1 0 -1 0 1 0 0 1";;
  left) M="0 -1 1 1 0 0 0 0 1";; inverted) M="-1 0 1 0 -1 1 0 0 1";;
esac
xrandr --output $OUTPUT --rotate "\$O"
xinput set-prop "$TOUCH_NAME" "Coordinate Transformation Matrix" \$M 2>/dev/null || true
EOF
chmod +x /usr/local/bin/miix-rotate

echo
echo "Done. Reboot now: sudo reboot"
echo "Upside down? sudo ROTATE=left bash post-install.sh && sudo reboot"
