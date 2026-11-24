#!/usr/bin/env bash
# ==============================================================================
# setup.sh — Preparación inicial del equipo para Terraform
#
# Instala Terraform y crea la carpeta necesaria para las credenciales AWS.
# La clave SSH y ~/.ssh/config se gestionan fuera de esta carpeta.
# ==============================================================================

set -euo pipefail

echo "=========================================================="
echo "   CONFIGURACIÓN INICIAL DEL EQUIPO                       "
echo "=========================================================="
echo ""

# ------------------------------------------------------------------------------
# 1. Instalar Terraform si no está instalado
# ------------------------------------------------------------------------------
if command -v terraform &>/dev/null; then
    echo "[✓] Terraform ya está instalado: $(terraform version | head -1)"
else
    echo "[*] Instalando Terraform..."
    sudo apt-get update -y
    sudo apt-get install -y gnupg software-properties-common curl

    curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg 2>/dev/null
    echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" \
        | sudo tee /etc/apt/sources.list.d/hashicorp.list > /dev/null
    sudo apt-get update -y
    sudo apt-get install -y terraform

    if command -v terraform &>/dev/null; then
        echo "[✓] Terraform instalado correctamente: $(terraform version | head -1)"
    else
        echo "[-] Error: No se pudo instalar Terraform."
        exit 1
    fi
fi

# ------------------------------------------------------------------------------
# 2. Crear directorios necesarios
# ------------------------------------------------------------------------------
mkdir -p "$HOME/.aws"
echo "[✓] Directorio ~/.aws listo."

echo ""
echo "[✓] Configuración inicial completada."
