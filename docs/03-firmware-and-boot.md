# 3. Firmware setup and booting the USB stick

## Novo menu

1. Power the tablet off completely (hold Power ~10 s if it hangs).
2. **Hold Volume +** and briefly press **Power**. Keep Volume + held until the menu appears.
3. The **Novo Menu** shows:
   - Normal Startup
   - BIOS Setup
   - Boot Menu
   - System Recovery

Navigate with **Volume + / Volume -**, select with **Power** (a USB keyboard also works).

## BIOS Setup

- **Security → Secure Boot → Disabled**
- Save & Exit (**F10** with a keyboard, or the Save & Exit menu entry)

Debian supports Secure Boot in general, but the patched ISO and 32-bit
firmware are simpler and verified with Secure Boot off.

## Boot the installer

1. Connect the OTG hub with the USB stick and the keyboard.
2. Novo Menu → **Boot Menu** → select the USB stick (`EFI USB Device` or its name).
3. The Debian GRUB menu appears (Graphical install / Install / Advanced options).
   Small font or a sideways picture are normal at this stage.

### If the stick is not listed

- Secure Boot is still enabled.
- The ISO was not patched (see [02-prepare-usb.md](02-prepare-usb.md)).
- Try another port or another (USB 2.0) stick, or connect the stick directly with
  an OTG adapter (no hub) and plug the keyboard in later.

## Optional: confirm the hardware before wiping Windows

In GRUB choose **Install**. At the language screen press **Ctrl+Alt+F2**, then Enter:

```
cat /sys/firmware/efi/fw_platform_size              # 32 = 32-bit UEFI
ls /sys/bus/acpi/devices/ | grep -iE 'GDIX|MSSL|GSL'
```

- `GDIX1000:00` → Goodix touchscreen: works out of the box, nothing to back up.
- `MSSL…` / `GSL…` → Silead touchscreen (other tablet revisions): it needs a
  firmware file, which can be extracted from the Windows driver. Back it up from
  the Windows partition **before** installing - see
  [10-troubleshooting.md](10-troubleshooting.md#silead-touchscreen).

**Ctrl+Alt+F1** returns to the installer.
