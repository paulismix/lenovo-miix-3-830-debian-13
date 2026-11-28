# 8. Remote management over SSH (optional)

Typing on an 8" tablet is tedious. With the **SSH server** selected during the
installation you can run everything from your computer (and let an AI agent
do it, see [AGENTS.md](../AGENTS.md)).

## 1. Same network

On the tablet: `hostname -I` → e.g. `192.0.2.57`.
Your computer must be on the **same network**. If the tablet is on a guest /
IoT Wi-Fi and the computer on another LAN or VLAN, SSH just hangs at
"connecting" - move one of them.

```bash
ping -c 2 192.0.2.57
nc -z -w 4 192.0.2.57 22 && echo "SSH port open"
```

On the tablet `systemctl is-active ssh` must print `active`
(otherwise `sudo apt install openssh-server`).

## 2. Key-based login

```bash
ssh-keygen -t ed25519          # only if you have no key yet (~/.ssh/id_ed25519.pub)
ssh-copy-id user@192.0.2.57    # asks for the tablet password once
ssh user@192.0.2.57            # now without a password
```

`ssh-copy-id` copies your **public** key to `~/.ssh/authorized_keys` on the
tablet. Remove that line to revoke access.

## 3. Copy and run the scripts

```bash
scp scripts/* user@192.0.2.57:~/
ssh -t user@192.0.2.57 'sudo bash ~/post-install.sh && sudo reboot'
```

`-t` gives you a terminal so `sudo` can ask for the password.

## GUI commands over SSH

```bash
ssh user@192.0.2.57 'export DISPLAY=:0 XAUTHORITY=$HOME/.Xauthority \
  DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u)/bus; xrandr; wpctl status'
```

Pitfalls:
- `pkill -f something` over SSH can match and kill your own SSH command → use `pkill -x`.
- `systemctl reboot` / `udisksctl mount` without sudo are refused over SSH
  (polkit: not an active local session).

## Optional: passwordless sudo

Convenient for automation, but with autologin and no screen lock anyone holding
the tablet becomes root. Only if you accept that:

```bash
ssh -t user@192.0.2.57 'echo "user ALL=(ALL) NOPASSWD:ALL" | sudo tee /etc/sudoers.d/90-user-nopasswd >/dev/null && sudo chmod 440 /etc/sudoers.d/90-user-nopasswd && sudo visudo -c'
```

Undo: `sudo rm /etc/sudoers.d/90-user-nopasswd`.
