# Lenovo MIIX 3-830 (80JB) - reinstall to Debian 13

**Reinstall the Lenovo MIIX 3-830 tablet (model 80JB) from Windows to Debian 13
"trixie" with Xfce** - a tested, step-by-step guide plus helper scripts for this
Intel Atom Z3735F "Bay Trail" tablet (2 GB RAM, 32 GB eMMC, 32-bit UEFI), with a working touchscreen,
right-click by long-press, on-screen keyboard, audio, Wi-Fi, Bluetooth,
backlight and SD card.

The tablet in this project stopped booting after a Windows update. Five years
later the hardware is perfectly usable with Linux - this repo documents exactly
how it was brought back to life.

> 🤖 **AI agents:** follow [`AGENTS.md`](AGENTS.md) - a strict runbook with
> verification commands, expected outputs and the steps that need a human.

## The one hard problem: 32-bit UEFI

Like most Bay Trail tablets, the MIIX 3-830 has a **64-bit CPU but a 32-bit UEFI
firmware**. Official Debian amd64 ISOs only contain a 64-bit EFI loader
(`bootx64.efi`), so the tablet does not even see the USB stick.

`scripts/build-ia32-iso.sh` fixes that: it adds Debian's own signed 32-bit GRUB
(`grub-efi-ia32-signed`) to the ISO's EFI partition. The installer on the DVD
already contains `grub-efi-ia32` and installs it automatically on 32-bit UEFI,
so the rest of the installation is standard.

## Status

| Component | Hardware (verified) | Status |
|---|---|---|
| Firmware | 32-bit UEFI, BIOS BCCN15WW (2014) | ✅ boots via patched ISO / `grub-efi-ia32` |
| Display | DSI-1, 768×1024, native portrait | ✅ rotated to landscape incl. login screen |
| GPU | Intel HD (Bay Trail), i915 | ✅ |
| Backlight | LPSS PWM | ✅ after loading `pwm-lpss` early (`intel_backlight`) |
| Touchscreen | Goodix `GDIX1000` (i2c-hid, no firmware needed) | ✅ incl. rotation |
| Right click | – | ✅ long-press via `miix-longpress` service |
| On-screen keyboard | Onboard | ✅ auto-show + floating icon |
| Wi-Fi | Realtek RTL8723BS (SDIO, `r8723bs`) | ✅ |
| Bluetooth | RTL8723BS (`hci_uart`) | ✅ BT keyboard tested |
| Audio | Realtek RT5640 (`bytcr-rt5640`) | ✅ with PipeWire (PulseAudio fails) |
| Volume buttons | gpio-keys | ✅ via Xfce PulseAudio panel plugin |
| Accelerometer | Kionix KXCJ9 (`kxcjk_1013`) | ⚠️ detected; auto-rotation not used |
| Battery / charging | AXP288 PMIC | ✅ |
| microSD | SDIO | ✅ (cannot be booted from) |
| Cameras | Himax HIMX2056 (atomisp) | ❌ not supported in Linux |

## Quick start

| # | Step | Guide |
|---|---|---|
| 1 | Get a micro-USB OTG hub, USB keyboard, USB stick ≥ 8 GB | [docs/01-requirements-and-hardware.md](docs/01-requirements-and-hardware.md) |
| 2 | Download Debian 13 amd64 DVD-1, add the 32-bit loader, write to USB | [docs/02-prepare-usb.md](docs/02-prepare-usb.md) |
| 3 | Novo menu (Volume + and Power), disable Secure Boot, boot USB | [docs/03-firmware-and-boot.md](docs/03-firmware-and-boot.md) |
| 4 | Install Debian + Xfce | [docs/04-install-debian.md](docs/04-install-debian.md) |
| 5 | Run `post-install.sh` (rotation, audio, backlight, Wi-Fi, cleanup) | [docs/05-post-install.md](docs/05-post-install.md) |
| 6 | Touch & desktop: long-press right click, keyboard, volume keys, autologin | [docs/06-touch-and-desktop.md](docs/06-touch-and-desktop.md) |
| 7 | (optional) SD card as extra storage | [docs/07-sd-card.md](docs/07-sd-card.md) |
| 8 | (optional) Manage the tablet over SSH | [docs/08-remote-management.md](docs/08-remote-management.md) |
| – | Boot log warnings explained | [docs/09-boot-warnings.md](docs/09-boot-warnings.md) |
| – | Troubleshooting | [docs/10-troubleshooting.md](docs/10-troubleshooting.md) |

Short version, once Debian is installed and the scripts are on the tablet:

```bash
sudo bash post-install.sh          # rotation, PipeWire, zram, backlight, Wi-Fi, cleanup
sudo bash install-longpress.sh     # long-press = right click
sudo bash enable-autologin.sh      # optional: log in automatically
bash user-tweaks.sh                # no sudo: Onboard, volume keys, no screen lock
sudo reboot
```

## Repository layout

```
README.md                 this overview
AGENTS.md                 runbook for AI agents (exact commands + checks)
docs/                     step-by-step guides
scripts/
  build-ia32-iso.sh       add bootia32.efi to a Debian amd64 ISO (macOS/Linux)
  make-usb-macos.sh       write the ISO to a USB stick on macOS, with safety checks
  collect-info.sh         hardware/diagnostic report on the tablet
  post-install.sh         system setup after installation (sudo)
  install-longpress.sh    installs the long-press right-click service (sudo)
  miix-longpress.py       the long-press daemon (python3-evdev + uinput)
  enable-autologin.sh     LightDM autologin into Xfce (sudo)
  user-tweaks.sh          per-user Xfce tweaks (no sudo)
```

## Tested with

- Lenovo MIIX 3-830, model 80JB, BIOS BCCN15WW
- Debian 13.8 amd64 DVD-1 (`debian-13.8.0-amd64-DVD-1.iso`), kernel 6.12, GRUB 2.12-9+deb13u4
- Xfce 4.20 on X11 (LightDM), PipeWire 1.4
- ISO prepared on macOS (Apple Silicon) with Homebrew `xorriso` 1.5.8 and `mtools` 4.0.50

Other Bay Trail tablets with 32-bit UEFI (MIIX 3-1030, many 8"/10" Atom Z37xx
tablets) should work with the same ISO approach; device-specific parts
(touchscreen name, display output, rotation) will differ - use
`scripts/collect-info.sh` to find out.

## Disclaimer

Installing Linux erases Windows and all data on the tablet. Scripts that write
disks ask for confirmation, but double-check device names. Use at your own risk.

## License

[MIT](LICENSE)
