#!/bin/bash
# Automatic login into Xfce via LightDM.
# Run: sudo bash enable-autologin.sh [user]      (default: the user who called sudo)
# Undo: sudo rm /etc/lightdm/lightdm.conf.d/50-autologin.conf && sudo systemctl restart lightdm
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run with sudo." >&2; exit 1; }
U="${1:-${SUDO_USER:-}}"
[[ -n "$U" ]] && id "$U" >/dev/null || { echo "Unknown user: '$U'" >&2; exit 1; }

mkdir -p /etc/lightdm/lightdm.conf.d
cat > /etc/lightdm/lightdm.conf.d/50-autologin.conf <<EOF
[Seat:*]
autologin-user=$U
autologin-user-timeout=0
autologin-session=xfce
user-session=xfce
EOF
# some distributions require the autologin group - harmless on Debian
groupadd -f -r autologin
gpasswd -a "$U" autologin >/dev/null

echo "Autologin enabled for '$U'. Takes effect after reboot (sudo reboot)."
