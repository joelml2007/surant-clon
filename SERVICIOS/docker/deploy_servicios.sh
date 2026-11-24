#!/usr/bin/env bash
# ==============================================================================
# Wrapper independiente de Terraform para el despliegue Docker.
# Uso: ./deploy_servicios.sh [--internal-host HOST] [--web-host HOST]
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INTERNAL_HOST="${SURANT_INTERNAL_HOST:-surant-interno}"
WEB_HOST="${SURANT_WEB_HOST:-surant-web}"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --internal-host) INTERNAL_HOST="${2:-}"; shift 2 ;;
        --web-host) WEB_HOST="${2:-}"; shift 2 ;;
        -h|--help)
            echo "Uso: $0 [--internal-host HOST] [--web-host HOST]"
            exit 0
            ;;
        *) echo "[-] Opción desconocida: $1" >&2; exit 2 ;;
    esac
done

for HOST in "$INTERNAL_HOST" "$WEB_HOST"; do
    ssh -o BatchMode=yes "$HOST" true
done

"$SCRIPT_DIR/instalar-docker.sh" "$INTERNAL_HOST" "$WEB_HOST"
"$SCRIPT_DIR/desplegar-interno.sh" "$INTERNAL_HOST"
"$SCRIPT_DIR/desplegar-web.sh" "$WEB_HOST"
