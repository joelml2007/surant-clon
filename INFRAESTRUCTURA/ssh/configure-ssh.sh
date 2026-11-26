#!/usr/bin/env bash

set -euo pipefail

if [[ $# -gt 0 ]]; then
    echo "Este script solo funciona en modo interactivo. Ejecútalo sin argumentos." >&2
    exit 2
fi

read -r -p "Ruta absoluta de la clave privada (.pem): " KEY
read -r -p "IP pública o elástica del servidor web: " WEB_IP
read -r -p "IP privada del servidor interno: " INTERNAL_IP

if [[ -z "$KEY" || -z "$WEB_IP" || -z "$INTERNAL_IP" ]]; then
    echo "[-] La ruta de la clave y las dos IPs son obligatorias." >&2
    exit 2
fi

if [[ "$KEY" != /* ]]; then
    echo "[-] Introduce la ruta absoluta de la clave privada." >&2
    exit 2
fi

if [[ ! -f "$KEY" ]]; then
    echo "[-] No se encuentra la clave privada: $KEY" >&2
    exit 2
fi

chmod 400 "$KEY"

mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"

SSH_CONFIG="$HOME/.ssh/config"
touch "$SSH_CONFIG"
chmod 600 "$SSH_CONFIG"

tmp="$(mktemp)"
trap 'rm -f "$tmp"' EXIT

awk '
    /^Host[[:space:]]+/ {
        if ($2 == "surant-web" || $2 == "surant-interno") {
            skip = 1
            next
        }
        skip = 0
    }
    !skip { print }
' "$SSH_CONFIG" > "$tmp"

cat >> "$tmp" <<EOF

# Surant - configuración local
Host surant-web
    HostName $WEB_IP
    User ubuntu
    IdentityFile $KEY
    IdentitiesOnly yes
    ServerAliveInterval 30
    ServerAliveCountMax 3

Host surant-interno
    HostName $INTERNAL_IP
    User ubuntu
    IdentityFile $KEY
    IdentitiesOnly yes
    ProxyJump surant-web
EOF

mv "$tmp" "$SSH_CONFIG"
chmod 600 "$SSH_CONFIG"

echo "[✓] Configuración SSH guardada en $SSH_CONFIG"
echo "[✓] Prueba con: ssh surant-web"
echo "[✓] Prueba con: ssh surant-interno"
