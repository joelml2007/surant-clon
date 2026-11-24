#!/usr/bin/env bash

set -euo pipefail

HOST="${1:-${SURANT_INTERNAL_HOST:-surant-interno}}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICIOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

ssh -o BatchMode=yes "$HOST" "mkdir -p ~/servicios/mariadb ~/servicios/dns/zonas"
scp "$SERVICIOS_DIR/mariadb/docker-compose.yml" "$HOST:~/servicios/mariadb/"
scp "$SERVICIOS_DIR/mariadb/.env.example" "$HOST:~/servicios/mariadb/"
scp "$SERVICIOS_DIR/dns/docker-compose.yml" "$HOST:~/servicios/dns/"
scp "$SERVICIOS_DIR/dns/named.conf.local" "$HOST:~/servicios/dns/"
scp "$SERVICIOS_DIR/dns/named.conf.options" "$HOST:~/servicios/dns/"
scp -r "$SERVICIOS_DIR/dns/zonas/" "$HOST:~/servicios/dns/"

ssh -o BatchMode=yes "$HOST" bash -s <<'REMOTE_EOF'
set -euo pipefail

mkdir -p ~/servicios/mariadb ~/servicios/dns
if [[ ! -f ~/servicios/mariadb/.env ]]; then
    cp ~/servicios/mariadb/.env.example ~/servicios/mariadb/.env
fi

if sudo ss -tulpn | grep -q ":53 "; then
    sudo mkdir -p /etc/systemd/resolved.conf.d/
    printf "[Resolve]\nDNSStubListener=no\n" | sudo tee /etc/systemd/resolved.conf.d/bind9.conf >/dev/null
    sudo ln -sf /run/systemd/resolve/resolv.conf /etc/resolv.conf
    sudo systemctl restart systemd-resolved || true
fi

cd ~/servicios/mariadb
sudo docker compose up -d

cd ~/servicios/dns
sudo docker compose up -d

for _ in $(seq 1 30); do
    if sudo docker exec mariadb-g6 healthcheck.sh --connect --innodb_initialized >/dev/null 2>&1; then
        echo "[✓] MariaDB está listo"
        exit 0
    fi
    sleep 5
done

echo "[!] MariaDB no respondió dentro del tiempo esperado" >&2
exit 1
REMOTE_EOF
