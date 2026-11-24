#!/usr/bin/env bash
# ==============================================================================
# iniciar.sh — Script principal para desplegar la infraestructura SURANT
#
# Uso:  ./iniciar.sh
#
# 1. Comprueba si Terraform está instalado.
#    Si no lo está, ejecuta setup.sh automáticamente.
# 2. Ejecuta deploy.sh para pedir credenciales y crear la infraestructura.
# ==============================================================================

set -euo pipefail

# Localizar las carpetas del proyecto
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TERRAFORM_DIR="$SCRIPT_DIR"
SCRIPTS_DIR="$SCRIPT_DIR/scripts_despliegue"

echo "=========================================================="
echo "        SURANT — Grupo 6 — AWS Learner Lab                "
echo "=========================================================="

# ------------------------------------------------------------------------------
# 1. Comprobar si el equipo ya está configurado
# ------------------------------------------------------------------------------
NECESITA_SETUP=false

if ! command -v terraform &>/dev/null; then
    echo "[!] Terraform no está instalado."
    NECESITA_SETUP=true
fi

if [ "$NECESITA_SETUP" = true ]; then
    echo ""
    echo ">> Se necesita configurar el equipo. Ejecutando setup.sh ..."
    echo ""
    bash "$SCRIPTS_DIR/setup.sh"
    echo ""
fi

# Verificar que todo quedó bien tras el setup
if ! command -v terraform &>/dev/null; then
    echo "[-] Error: Terraform sigue sin estar instalado tras ejecutar setup.sh."
    exit 1
fi

echo "[✓] Equipo configurado correctamente."

# ------------------------------------------------------------------------------
# 2. Ejecutar el despliegue de Terraform
# ------------------------------------------------------------------------------
bash "$SCRIPTS_DIR/deploy.sh" "$TERRAFORM_DIR"
