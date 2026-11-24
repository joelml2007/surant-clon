#!/usr/bin/env bash

set -euo pipefail

HOST="${1:-${SURANT_WEB_HOST:-surant-web}}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVICIOS_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

ssh -o BatchMode=yes "$HOST" "mkdir -p ~/servicios/wordpress"
scp "$SERVICIOS_DIR/wordpress/docker-compose.yml" "$HOST:~/servicios/wordpress/"
scp "$SERVICIOS_DIR/wordpress/.env.example" "$HOST:~/servicios/wordpress/"

ssh -o BatchMode=yes "$HOST" bash -s <<'REMOTE_EOF'
set -euo pipefail

cd ~/servicios/wordpress
if [[ ! -f .env ]]; then
    cp .env.example .env
fi

sudo docker compose up -d
sudo docker compose ps
REMOTE_EOF
