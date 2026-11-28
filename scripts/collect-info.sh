#!/bin/bash
# Collect hardware/diagnostic info on the tablet (Debian installed or live).
# Output: ~/miix3-info-DATE.txt
# Run: bash collect-info.sh   (as root you also get the full kernel log)
#
# PRIVACY: the report contains your hostname, user name, MAC addresses, Wi-Fi
# network name and device IDs. Review/redact it before posting it publicly.
OUT="${HOME}/miix3-info-$(date +%Y%m%d-%H%M).txt"
export PATH="$PATH:/usr/sbin:/sbin"

run() { echo; echo "===== $* ====="; eval "$@" 2>&1; }

{
  run 'date; uname -a; cat /etc/os-release'
  run 'cat /sys/class/dmi/id/{sys_vendor,product_name,product_version,board_name,bios_version,bios_date} 2>/dev/null'
  run '[ -d /sys/firmware/efi ] && echo "UEFI, bitness: $(cat /sys/firmware/efi/fw_platform_size 2>/dev/null)" || echo "Legacy BIOS"'
  run 'cat /proc/cmdline'
  run 'lscpu | head -20; free -h'
  run 'lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT,LABEL'
  run 'lsusb 2>/dev/null; lspci -nn 2>/dev/null'
  run 'for d in /sys/bus/i2c/devices/*; do echo "$d: $(cat $d/name 2>/dev/null)"; done'
  run 'ls /sys/bus/acpi/devices/ | grep -iE "MSSL|GSL|GDIX|GOOD|BOSC|KIOX|SMO|BMA|10EC|INT33|80860F" | sort -u'
  run 'cat /proc/bus/input/devices'
  run 'lsmod'
  run 'ip -br link; nmcli device 2>/dev/null; rfkill list 2>/dev/null'
  run 'aplay -l 2>/dev/null; cat /proc/asound/cards'
  run 'ls /sys/class/backlight/'
  run 'DISPLAY=${DISPLAY:-:0} xrandr 2>/dev/null; DISPLAY=${DISPLAY:-:0} xinput list 2>/dev/null'
  run 'upower -i $(upower -e 2>/dev/null | grep -i bat) 2>/dev/null'
  run 'swapon --show'
  run 'dmesg 2>/dev/null | grep -iE "firmware|silead|gsl|goodix|touch|8723|sst|sof|rt56|i915|error|fail" | tail -150'
  run 'journalctl -b -p err --no-pager 2>/dev/null | tail -80'
} > "$OUT"

echo "Saved: $OUT"
echo "Note: it contains hostname, user name and MAC addresses - redact before sharing."
