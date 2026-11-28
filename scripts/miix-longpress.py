#!/usr/bin/env python3
"""Long-press -> right click for the Lenovo MIIX 3-830 touchscreen (Goodix).

Why: on X11 the touchscreen is reported as an XI2 touch device (XITouchClass),
so libinput only emulates a left button and the evdev driver's
"EmulateThirdButton" never triggers. This daemon reads the touchscreen events
directly (no exclusive grab, normal touch keeps working). When a finger stays
in place for at least HOLD seconds and is then lifted, it sends a right click
through a virtual mouse (uinput) at the current pointer position. The context
menu opens on finger release, similar to Windows tablets.

Works independently of X11/Wayland; runs as a systemd service (see
install-longpress.sh).

Environment: MIIX_TOUCH_NAME, MIIX_HOLD (seconds), MIIX_MOVE (touch units,
~34 units/mm on this panel), MIIX_DEBUG (log every touch).
"""
import os
import sys
import time

import evdev
from evdev import UInput, ecodes as e

NAME = os.environ.get("MIIX_TOUCH_NAME", "GDIX1000:00 27C6:1002")
HOLD = float(os.environ.get("MIIX_HOLD", "0.7"))
MOVE = int(os.environ.get("MIIX_MOVE", "150"))
DEBUG = bool(os.environ.get("MIIX_DEBUG"))


def log(*a):
    print(*a, file=sys.stderr, flush=True)


def find_device():
    while True:
        for path in evdev.list_devices():
            try:
                d = evdev.InputDevice(path)
            except OSError:
                continue
            if d.name == NAME:
                return d
            d.close()
        log(f"Waiting for device '{NAME}'...")
        time.sleep(3)


def main():
    ui = UInput(
        {e.EV_KEY: [e.BTN_LEFT, e.BTN_RIGHT], e.EV_REL: [e.REL_X, e.REL_Y]},
        name="miix-longpress-rightclick",
    )
    while True:
        dev = find_device()
        log(f"Watching {dev.path} ({dev.name}), hold={HOLD}s move={MOVE}")
        try:
            run(dev, ui)
        except OSError as exc:  # device vanished (suspend etc.)
            log(f"Device error: {exc}; retrying in 2 s")
            time.sleep(2)


def run(dev, ui):
    down = False
    cancelled = False
    t0 = 0.0
    x = y = None
    x0 = y0 = None
    fingers = set()
    slot = 0
    for ev in dev.read_loop():
        if ev.type == e.EV_ABS:
            if ev.code == e.ABS_X:
                x = ev.value
            elif ev.code == e.ABS_Y:
                y = ev.value
            elif ev.code == e.ABS_MT_SLOT:
                slot = ev.value
            elif ev.code == e.ABS_MT_TRACKING_ID:
                if ev.value == -1:
                    fingers.discard(slot)
                else:
                    fingers.add(slot)
        elif ev.type == e.EV_KEY and ev.code == e.BTN_TOUCH:
            if ev.value == 1:
                down, cancelled, t0 = True, False, time.monotonic()
                x0 = y0 = None
            else:
                held = time.monotonic() - t0
                if down and not cancelled and held >= HOLD:
                    time.sleep(0.03)  # let the left-button release go through first
                    ui.write(e.EV_KEY, e.BTN_RIGHT, 1)
                    ui.syn()
                    ui.write(e.EV_KEY, e.BTN_RIGHT, 0)
                    ui.syn()
                    log(f"Right click (held {held:.2f} s)")
                elif down and DEBUG:
                    log(f"touch {held:.2f} s, cancelled={cancelled}")
                down = False
        elif ev.type == e.EV_SYN and ev.code == e.SYN_REPORT and down and not cancelled:
            if len(fingers) > 1:
                cancelled = True  # more fingers = gesture, not a long-press
            elif x is not None and y is not None:
                if x0 is None:
                    x0, y0 = x, y
                elif abs(x - x0) > MOVE or abs(y - y0) > MOVE:
                    cancelled = True  # finger moved = drag/scroll


if __name__ == "__main__":
    main()
