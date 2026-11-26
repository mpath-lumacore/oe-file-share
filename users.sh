#!/usr/bin/env bash
# Manage download logins.  bash users.sh add|remove|list [name]
set -euo pipefail
HTPASSWD=/etc/nginx/.htpasswd-files
case "${1:-}" in
  add)
    [ -n "${2:-}" ] || { echo "Usage: bash users.sh add <name>"; exit 1; }
    PASS="$(openssl rand -base64 18 | tr -dc 'A-Za-z0-9' | cut -c1-14)"
    htpasswd -b "$HTPASSWD" "$2" "$PASS" >/dev/null
    echo "Username: $2"; echo "Password: $PASS" ;;
  remove)
    htpasswd -D "$HTPASSWD" "$2" ;;
  list)
    cut -d: -f1 "$HTPASSWD" ;;
  *) echo "Usage: bash users.sh add|remove|list [name]"; exit 1 ;;
esac
