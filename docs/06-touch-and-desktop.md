# 6. Touch and desktop

## Right click by long-press

### The problem

Xfce runs on X11. The touchscreen reaches X as an **XI2 touch device**
(`xinput list --long` shows `XITouchClass`, *direct*, 10 touches). With the
default libinput driver every touch is just a left click; X11 has no built-in
"hold for right click".

### What did NOT work

Switching the touchscreen to the **evdev** X driver with
`Option "EmulateThirdButton"` (even with the movement threshold raised from 30
to 150 units - the panel has ~34 units/mm). evdev's emulation only acts on
button events, but this device delivers touch events, so it never fires.
`install-longpress.sh` removes such a configuration if present.

### What works: `miix-longpress` service

`scripts/miix-longpress.py` is a small daemon (Python + `python3-evdev`) that
reads the touchscreen events directly - without grabbing the device, so normal
touch keeps working - and:

- when a finger stays within ~4-5 mm (150 units) for **≥ 0.7 s** and is lifted,
  it sends a **right click** through a virtual mouse (`uinput` device
  `miix-longpress-rightclick`) at the current pointer position;
- moving the finger (scroll/drag) or using two fingers cancels it.

The menu opens when the finger is lifted (like on Windows tablets). Side
effect: the touch itself is still a normal tap, so long-pressing a button also
clicks it.

```bash
sudo bash ~/install-longpress.sh        # installs python3-evdev, the service, enables it
journalctl -u miix-longpress -f         # shows "Right click (held 1.01 s)"
```

Tuning: edit `Environment=MIIX_HOLD=0.7 MIIX_MOVE=150` in
`/etc/systemd/system/miix-longpress.service` (add `MIIX_DEBUG=1` to log every
touch), then `sudo systemctl daemon-reload && sudo systemctl restart miix-longpress`.

## On-screen keyboard (Onboard)

Debian's `/etc/xdg/autostart/onboard-autostart.desktop` contains
`OnlyShowIn=Unity;MATE;`, so Onboard never starts in Xfce. `user-tweaks.sh`:

- adds `~/.config/autostart/onboard-xfce.desktop`,
- enables assistive technologies (`xfce4-session /general/StartAssistiveTechnologies`)
  and `org.onboard.auto-show` (keyboard appears when a text field gets focus -
  works in GTK apps, not reliably everywhere),
- enables the **floating keyboard icon** (`org.onboard.icon-palette`) to toggle
  it manually, docking, and "force to top".

## Hardware volume buttons

The buttons work at kernel level (`gpio-keys` → `XF86AudioRaiseVolume` /
`XF86AudioLowerVolume`), but Xfce only reacts to them through the **PulseAudio
panel plugin**, which is not in the default panel. `user-tweaks.sh` adds it with
`enable-keyboard-shortcuts=true` (works with PipeWire's pulse server too).

## No screen lock

`user-tweaks.sh` hides `light-locker` from autostart and sets
`xfce4-power-manager/lock-screen-suspend-hibernate=false` and
`xfce4-session/shutdown/LockScreen=false`.

## Automatic login

```bash
sudo bash ~/enable-autologin.sh          # current sudo user, session xfce
```

Writes `/etc/lightdm/lightdm.conf.d/50-autologin.conf`. Undo:
`sudo rm /etc/lightdm/lightdm.conf.d/50-autologin.conf`.

⚠️ Autologin + no screen lock means anyone holding the tablet uses your account.

## Run the user tweaks

```bash
bash ~/user-tweaks.sh      # no sudo; inside the session or over SSH
```

## Tips

- Xfce Settings → Appearance → Fonts → DPI 110-130 for the 8" screen.
- Settings → Panel: increase the row size for bigger touch targets.
- Firefox ESR: `about:config` → `browser.tabs.unloadOnLowMemory = true`.
