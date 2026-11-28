# 1. Requirements and hardware

## What you need

| Item | Why | Notes |
|---|---|---|
| **micro-USB OTG hub** (or OTG adapter + regular USB hub) | the tablet has a single micro-USB port; you need USB stick + keyboard at the same time | the tablet usually does **not** charge through the hub |
| **USB keyboard** (wired, or wireless with a USB receiver) | the Debian installer is not touch-friendly | a Logitech Unifying receiver worked fine |
| **USB stick ≥ 8 GB** | installation medium | it will be erased |
| Charger, battery charged to 100 % | installation takes 30-60 minutes | |
| A computer to prepare the USB | macOS or Linux (scripts provided for macOS) | needs `xorriso` and `mtools` |
| microSD card (optional) | extra storage later | the firmware cannot boot from microSD - use USB |

## The tablet

| Component | Chip | Linux driver | Notes |
|---|---|---|---|
| SoC | Intel Atom Z3735F (Bay Trail), 4 cores, 64-bit | – | |
| Firmware | **32-bit UEFI**, BIOS BCCN15WW (2014) | – | no Legacy/CSM; needs `bootia32.efi` |
| RAM / storage | 2 GB / 32 GB eMMC (`mmcblk1`, ~29.1 GB) | `sdhci_acpi` | |
| Display | 8", 768×1024, DSI, native portrait | `i915` | X output `DSI-1` |
| Backlight | LPSS PWM | `pwm_lpss_platform` | must load before i915 |
| Touchscreen | Goodix, ACPI `GDIX1000`, USB-like ID 27C6:1002 | `i2c_hid_acpi` + `hid_multitouch` | no firmware file needed |
| Wi-Fi + Bluetooth | Realtek RTL8723BS (SDIO) | `r8723bs` (staging), `hci_uart` | `firmware-realtek` |
| Audio | Realtek RT5640 via Intel SST | `snd_soc_sst_bytcr_rt5640` | card `bytcr-rt5640`, mono speaker |
| Accelerometer | Kionix KXCJ9, ACPI `SMO8500` | `kxcjk_1013` | |
| PMIC / battery | X-Powers AXP288 | `axp288_*` | ~18 Wh full capacity on the test unit |
| Buttons | Power, Volume +/- | `gpio_keys`, `axp20x_pek` | |
| Cameras | Himax HIMX2056 ×2 | atomisp | ❌ not supported |
| Ports | 1× micro-USB (OTG + charging), microSD, 3.5 mm jack | | |

Run `scripts/collect-info.sh` on the tablet to get the same information for
your unit (some tablet revisions may use a different touchscreen controller).

## Expectations

- **2 GB RAM** → use a light desktop (Xfce, LXQt). zram swap is enabled by
  `post-install.sh`. GNOME/KDE will work but feel slow.
- **32 GB eMMC** → the system uses ~6-10 GB. A microSD card can add storage.
- Good for: reading, notes, media playback, a dashboard/remote-control panel,
  light browsing. Heavy modern websites with many tabs will be slow.
