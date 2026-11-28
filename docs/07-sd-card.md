# 7. microSD card as extra storage

The firmware cannot boot from microSD, but the card works fine as storage.
In Linux it appears as an extra `mmcblkN` device (on the test unit `mmcblk2`;
the eMMC is `mmcblk1`).

## 1. Identify the card - do not guess

```bash
lsblk -o NAME,SIZE,TYPE,FSTYPE,LABEL,MOUNTPOINT
cat /sys/block/mmcblk2/device/type      # SD   (the eMMC says MMC)
cat /sys/block/mmcblk2/device/name      # e.g. SD32G
```

The eMMC has `mmcblk1boot0`/`mmcblk1boot1` partitions; the SD card does not.
Look at the card's content before formatting (it may be auto-mounted under
`/media/$USER/...`).

## 2. Format as exFAT

exFAT can be read by Linux, macOS and Windows.

```bash
sudo apt install exfatprogs
sudo umount /dev/mmcblk2p1 2>/dev/null
echo "type=7" | sudo sfdisk --wipe always --label dos /dev/mmcblk2    # one partition, whole card
sudo wipefs -a /dev/mmcblk2p1
sudo mkfs.exfat -L SDKARTA /dev/mmcblk2p1
```

(Use `ext4` instead if the card will only ever be used in this tablet.)

## 3. Mount at boot

```bash
sudo mkdir -p /media/sdkarta
echo "LABEL=SDKARTA /media/sdkarta exfat defaults,nofail,x-systemd.device-timeout=5s,uid=1000,gid=1000,umask=022,x-gvfs-show,x-gvfs-name=SD%20card 0 0" | sudo tee -a /etc/fstab
sudo systemctl daemon-reload
sudo mount /media/sdkarta
df -h /media/sdkarta
```

`nofail` + a 5 s timeout keep the boot fast when the card is removed.
`x-gvfs-show` makes it appear in the file manager. Adjust `uid`/`gid` if your
user is not 1000 (`id -u`).
