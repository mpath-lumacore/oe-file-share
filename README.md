# oe-file-share

Password-protected file downloads on a VPS, using nginx with one login per person and HTTPS.

## Setup (on the VPS, as root)
```bash
curl -fsSL https://raw.githubusercontent.com/mpath-lumacore/oe-file-share/main/setup.sh -o setup.sh
curl -fsSL https://raw.githubusercontent.com/mpath-lumacore/oe-file-share/main/users.sh -o users.sh
DOMAIN=oe.maomeoagency.com bash setup.sh
```
Before running, point the domain's A record at the VPS IP so HTTPS works.

## Upload a file (from your Mac's Terminal)
```bash
scp "/path/to/video.mp4" root@<VPS_IP>:/var/www/files/
```

## Logins
```bash
bash users.sh add alice      # prints a new password
bash users.sh remove alice
bash users.sh list
```
No passwords or files live in this repo.
