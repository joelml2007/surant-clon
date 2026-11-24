#!/usr/bin/env bash

set -euo pipefail

usage() {
    cat <<'EOF'
Uso interactivo:
  ./configure-ssh.sh

Uso con argumentos:
  ./configure-ssh.sh --key /ruta/a/labsuser.pem --web-ip 203.0.113.10 --internal-ip 10.6.2.10

Opciones:
  --key          Ruta absoluta a la clave privada SSH local
  --web-ip       IP elástica o pública del servidor web
  --internal-ip  IP privada del servidor interno
  --web-host     Alias del servidor web (por defecto: surant-web)
  --internal-host Alias del servidor interno (por defecto: surant-interno)
  --dry-run      Mostrar la configuración sin modificar ~/.ssh/config
EOF
}

KEY=""
WEB_IP=""
INTERNAL_IP=""
WEB_HOST="surant-web"
INTERNAL_HOST="surant-interno"
DRY_RUN=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --key) KEY="${2:-}"; shift 2 ;;
        --web-ip) WEB_IP="${2:-}"; shift 2 ;;
        --internal-ip) INTERNAL_IP="${2:-}"; shift 2 ;;
        --web-host) WEB_HOST="${2:-}"; shift 2 ;;
        --internal-host) INTERNAL_HOST="${2:-}"; shift 2 ;;
        --dry-run) DRY_RUN=true; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "[-] Opción desconocida: $1" >&2; usage; exit 2 ;;
    esac
done

prompt_value() {
    local prompt="$1"
    local default="${2:-}"
    local value=""

    if [[ -n "$default" ]]; then
        read -r -p "$prompt [$default]: " value
        value="${value:-$default}"
    else
        read -r -p "$prompt: " value
    fi
    printf '%s' "$value"
}

if [[ -z "$KEY" ]]; then
    DEFAULT_KEY="$HOME/.ssh/labsuser.pem"
    [[ -f "$DEFAULT_KEY" ]] || DEFAULT_KEY="$HOME/Downloads/labsuser.pem"
    [[ -f "$DEFAULT_KEY" ]] || DEFAULT_KEY="$HOME/Descargas/labsuser.pem"
    KEY="$(prompt_value "Ruta de la clave privada" "$DEFAULT_KEY")"
fi
if [[ -z "$WEB_IP" ]]; then
    WEB_IP="$(prompt_value "IP pública o elástica del servidor web")"
fi
if [[ -z "$INTERNAL_IP" ]]; then
    INTERNAL_IP="$(prompt_value "IP privada del servidor interno")"
fi

if [[ -z "$KEY" || -z "$WEB_IP" || -z "$INTERNAL_IP" ]]; then
    echo "[-] La clave y las dos IPs son obligatorias." >&2
    exit 2
fi

KEY="${KEY/#\~/$HOME}"
if [[ "$KEY" != /* ]]; then
    KEY="$(cd "$(dirname "$KEY")" 2>/dev/null && pwd)/$(basename "$KEY")"
fi
if [[ ! -f "$KEY" ]]; then
    echo "[-] No se encuentra la clave privada: $KEY" >&2
    exit 2
fi
chmod 400 "$KEY"

CONFIG=$(cat <<EOF
# Surant - configuración local generada
Host $WEB_HOST
    HostName $WEB_IP
    User ubuntu
    IdentityFile $KEY
    IdentitiesOnly yes
    ServerAliveInterval 30
    ServerAliveCountMax 3

Host $INTERNAL_HOST
    HostName $INTERNAL_IP
    User ubuntu
    IdentityFile $KEY
    IdentitiesOnly yes
    ProxyJump $WEB_HOST
EOF
)

if [[ "$DRY_RUN" == true ]]; then
    printf '%s\n' "$CONFIG"
    exit 0
fi

mkdir -p "$HOME/.ssh"
chmod 700 "$HOME/.ssh"

SSH_CONFIG="$HOME/.ssh/config"
touch "$SSH_CONFIG"
chmod 600 "$SSH_CONFIG"

tmp="$(mktemp)"
awk -v web="$WEB_HOST" -v internal="$INTERNAL_HOST" '
    /^Host[[:space:]]+/ {
        if ($2 == web || $2 == internal) { skip=1; next }
        skip=0
    }
    !skip { print }
' "$SSH_CONFIG" > "$tmp"
printf '\n%s\n' "$CONFIG" >> "$tmp"
mv "$tmp" "$SSH_CONFIG"
chmod 600 "$SSH_CONFIG"

echo "[✓] Configuración SSH escrita en $SSH_CONFIG"
echo "[✓] Prueba: ssh $WEB_HOST"
echo "[✓] Prueba: ssh $INTERNAL_HOST"
