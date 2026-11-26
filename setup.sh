#!/usr/bin/env bash
# Password-protected file download server (nginx + basic auth + HTTPS).
# Usage (as root):  DOMAIN=oe.maomeoagency.com bash setup.sh
set -euo pipefail

DOMAIN="${DOMAIN:-oe.maomeoagency.com}"
FIRST_USER="${FIRST_USER:-guest}"
ROOT_DIR=/var/www/files
HTPASSWD=/etc/nginx/.htpasswd-files
SITE=/etc/nginx/sites-available/files

[ "$(id -u)" -eq 0 ] || { echo "Run as root"; exit 1; }

# Stop if something other than nginx already owns port 80
if command -v ss >/dev/null && ss -ltnp | grep -q ':80 ' && ! ss -ltnp | grep ':80 ' | grep -q nginx; then
  echo "Port 80 is used by another program. Stopping so nothing breaks."; ss -ltnp | grep ':80 '; exit 1
fi

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y nginx apache2-utils certbot python3-certbot-nginx openssl

mkdir -p "$ROOT_DIR"
chmod 755 "$ROOT_DIR"

cat > "$SITE" <<NGINX
server {
    listen 80;
    listen [::]:80;
    server_name $DOMAIN;

    root $ROOT_DIR;
    auth_basic "Private files";
    auth_basic_user_file $HTPASSWD;

    add_header X-Robots-Tag "noindex, nofollow" always;
    sendfile on;
    tcp_nopush on;

    location / {
        autoindex on;
        autoindex_exact_size off;
        autoindex_localtime on;
    }

    # Videos download instead of playing in the browser
    location ~* \.(mp4|mov|mkv|zip)\$ {
        add_header Content-Disposition "attachment" always;
        add_header X-Robots-Tag "noindex, nofollow" always;
    }
}
NGINX

ln -sf "$SITE" /etc/nginx/sites-enabled/files
rm -f /etc/nginx/sites-enabled/default

# First login, only on first run
if [ ! -s "$HTPASSWD" ]; then
  PASS="$(openssl rand -base64 18 | tr -dc 'A-Za-z0-9' | cut -c1-14)"
  htpasswd -bc "$HTPASSWD" "$FIRST_USER" "$PASS" >/dev/null
  chown root:www-data "$HTPASSWD"; chmod 640 "$HTPASSWD"
  CREATED_PASS="$PASS"
fi

nginx -t
systemctl enable --now nginx
systemctl reload nginx

# Open firewall ports if ufw is active
if command -v ufw >/dev/null && ufw status | grep -q "Status: active"; then
  ufw allow 'Nginx Full' || true
fi

# HTTPS (needs DNS pointing here)
if certbot --nginx -d "$DOMAIN" --non-interactive --agree-tos \
     --register-unsafely-without-email --redirect; then
  HTTPS=ok
else
  HTTPS=failed
fi

echo
echo "=============================================="
echo " Upload folder : $ROOT_DIR"
if [ "$HTTPS" = ok ]; then echo " Link          : https://$DOMAIN/"; else
  echo " Link          : http://$DOMAIN/  (HTTPS failed: check DNS, then run: certbot --nginx -d $DOMAIN --redirect)"; fi
if [ -n "${CREATED_PASS:-}" ]; then
  echo " Username      : $FIRST_USER"
  echo " Password      : $CREATED_PASS"
fi
echo " Add a person  : bash users.sh add <name>"
echo " Remove person : bash users.sh remove <name>"
echo "=============================================="
