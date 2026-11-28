#!/bin/bash
# Per-user Xfce tweaks for the MIIX 3-830 (NO sudo needed).
# Run inside the user's graphical session, or over SSH:  ssh user@tablet 'bash ~/user-tweaks.sh'
#  - disable screen locking (light-locker, lock on suspend)
#  - Onboard on-screen keyboard: autostart in Xfce, auto-show, floating toggle icon
#  - hardware volume buttons: add the PulseAudio plugin to the Xfce panel
set -uo pipefail
export DISPLAY="${DISPLAY:-:0}" XAUTHORITY="${XAUTHORITY:-$HOME/.Xauthority}"
export DBUS_SESSION_BUS_ADDRESS="${DBUS_SESSION_BUS_ADDRESS:-unix:path=/run/user/$(id -u)/bus}"
mkdir -p ~/.config/autostart

echo "== Disable screen locking"
printf "[Desktop Entry]\nType=Application\nName=Screen Locker\nHidden=true\n" > ~/.config/autostart/light-locker.desktop
pkill -x light-locker 2>/dev/null
xfconf-query -c xfce4-power-manager -p /xfce4-power-manager/lock-screen-suspend-hibernate -n -t bool -s false
xfconf-query -c xfce4-session -p /shutdown/LockScreen -n -t bool -s false

echo "== Onboard on-screen keyboard"
# Debian's onboard-autostart.desktop has OnlyShowIn=Unity;MATE; -> never starts in Xfce
xfconf-query -c xfce4-session -p /general/StartAssistiveTechnologies -n -t bool -s true
gsettings set org.gnome.desktop.a11y.applications screen-keyboard-enabled true 2>/dev/null
gsettings set org.gnome.desktop.interface toolkit-accessibility true 2>/dev/null
gsettings set org.onboard.auto-show enabled true
gsettings set org.onboard.icon-palette in-use true
gsettings set org.onboard.window docking-enabled true
gsettings set org.onboard.window force-to-top true
gsettings set org.onboard start-minimized true 2>/dev/null
printf "[Desktop Entry]\nType=Application\nName=Onboard (Xfce)\nExec=onboard --startup-delay=3.0\n" > ~/.config/autostart/onboard-xfce.desktop
# note: never use "pkill -f onboard" over SSH - it matches the SSH shell's own command line
pgrep -f "^/usr/bin/python3 /usr/bin/onboard" >/dev/null || setsid -f onboard >/dev/null 2>&1 </dev/null

echo "== Volume buttons: PulseAudio plugin in the panel"
# The buttons send XF86AudioRaise/LowerVolume, but Xfce only handles them via this plugin.
if ! xfconf-query -c xfce4-panel -l -v | grep -qE ' pulseaudio$'; then
  ID=19
  while xfconf-query -c xfce4-panel -p /plugins/plugin-$ID >/dev/null 2>&1; do ID=$((ID+1)); done
  xfconf-query -c xfce4-panel -p /plugins/plugin-$ID -n -t string -s pulseaudio
  xfconf-query -c xfce4-panel -p /plugins/plugin-$ID/enable-keyboard-shortcuts -n -t bool -s true
  xfconf-query -c xfce4-panel -p /plugins/plugin-$ID/show-notifications -n -t bool -s true
  ids=$(xfconf-query -c xfce4-panel -p /panels/panel-1/plugin-ids | grep -E '^[0-9]+$')
  args=(); for i in $ids $ID; do args+=(-t int -s "$i"); done
  xfconf-query -c xfce4-panel -p /panels/panel-1/plugin-ids --force-array "${args[@]}"
  setsid -f xfce4-panel -r >/dev/null 2>&1 </dev/null
fi
echo "Done."
