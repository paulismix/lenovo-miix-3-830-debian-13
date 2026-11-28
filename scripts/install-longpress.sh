#!/bin/bash
# Install the "long-press = right click" service (miix-longpress).
# Run: sudo bash install-longpress.sh   (miix-longpress.py must be in the same directory)
# Tuning: edit Environment= in /etc/systemd/system/miix-longpress.service, then
#         sudo systemctl daemon-reload && sudo systemctl restart miix-longpress
# Logs:   journalctl -u miix-longpress
# Uninstall:
#   sudo systemctl disable --now miix-longpress
#   sudo rm /etc/systemd/system/miix-longpress.service /usr/local/bin/miix-longpress.py
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo "Run with sudo." >&2; exit 1; }
DIR="$(cd "$(dirname "$0")" && pwd)"
[[ -f "$DIR/miix-longpress.py" ]] || { echo "Missing $DIR/miix-longpress.py" >&2; exit 1; }

DEBIAN_FRONTEND=noninteractive apt-get install -y python3-evdev
install -m 755 "$DIR/miix-longpress.py" /usr/local/bin/miix-longpress.py

cat > /etc/systemd/system/miix-longpress.service <<'EOF'
[Unit]
Description=MIIX 3-830: touchscreen long-press = right click
After=systemd-udevd.service

[Service]
ExecStart=/usr/bin/python3 /usr/local/bin/miix-longpress.py
Environment=MIIX_HOLD=0.7 MIIX_MOVE=150
Restart=always
RestartSec=2

[Install]
WantedBy=multi-user.target
EOF

# An earlier attempt used the evdev X driver; it does not work with XI2 touch.
# Make sure the touchscreen stays on libinput.
rm -f /etc/X11/xorg.conf.d/99-miix-touch-evdev.conf

systemctl daemon-reload
systemctl enable --now miix-longpress.service
sleep 2
systemctl --no-pager --lines=5 status miix-longpress.service || true
echo "Done. Hold a finger ~1 s and lift it to get a right click."
