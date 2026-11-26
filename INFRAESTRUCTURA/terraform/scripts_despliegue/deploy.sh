#!/usr/bin/env bash
# ==============================================================================
# deploy.sh — Despliegue de la infraestructura en AWS Academy Learner Lab
#
# Ejecutar para crear o recrear la infraestructura.
# Si encuentra un estado anterior, destruye esos recursos antes del despliegue.
# Pide las credenciales (pegar bloque [default]) y despliega con Terraform.
#
# Recibe como argumento $1 la ruta al directorio de Terraform.
# ==============================================================================

set -euo pipefail

TERRAFORM_DIR="${1:?Error: Se necesita la ruta al directorio de Terraform como argumento.}"
AWS_CREDENTIALS_FILE="$HOME/.aws/credentials"

echo ""
echo "=========================================================="
echo "   DESPLIEGUE EN AWS ACADEMY LEARNER LAB                  "
echo "=========================================================="

# ------------------------------------------------------------------------------
# 1. Pegar bloque completo de credenciales [default]
# ------------------------------------------------------------------------------
echo ""
echo "En AWS Academy: ve a 'AWS Details' -> 'AWS CLI' (pulsa 'Show')."
echo "Selecciona y copia TODO el bloque, incluyendo la línea [default]."
echo ""
echo "Pégalo aquí abajo y pulsa ENTER dos veces para continuar:"
echo "----------------------------------------------------------"

mkdir -p "$HOME/.aws"
TEMP_CREDS="$(mktemp)"

EMPTY_COUNT=0
while IFS= read -r line; do
    if [ -z "$line" ]; then
        EMPTY_COUNT=$((EMPTY_COUNT + 1))
        [ "$EMPTY_COUNT" -ge 2 ] && break
    else
        EMPTY_COUNT=0
    fi
    echo "$line" >> "$TEMP_CREDS"
done

# Validar contenido
if ! grep -qi "aws_access_key_id" "$TEMP_CREDS"; then
    echo ""
    echo "[-] Error: No se detectó 'aws_access_key_id' en el texto pegado."
    echo "    Asegúrate de copiar el bloque completo desde AWS Details."
    rm -f "$TEMP_CREDS"
    exit 1
fi

# Asegurar cabecera [default]
if ! grep -qi "\[default\]" "$TEMP_CREDS"; then
    sed -i '1i [default]' "$TEMP_CREDS"
fi

mv "$TEMP_CREDS" "$AWS_CREDENTIALS_FILE"
chmod 600 "$AWS_CREDENTIALS_FILE"
echo ""
echo "[✓] Credenciales guardadas en $AWS_CREDENTIALS_FILE"

# Limpiar variables de entorno que podrían sobreescribir el archivo
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN 2>/dev/null || true

# ------------------------------------------------------------------------------
# 2. Preparar terraform.tfvars si no existe
# ------------------------------------------------------------------------------
cd "$TERRAFORM_DIR"
if [ ! -f "terraform.tfvars" ] && [ -f "terraform.tfvars.example" ]; then
    cp terraform.tfvars.example terraform.tfvars
    echo "[✓] Creado terraform.tfvars a partir de terraform.tfvars.example"
fi

# ------------------------------------------------------------------------------
# 3. Destruir infraestructura anterior si existe
# ------------------------------------------------------------------------------
echo ""
echo "=========================================================="
echo "   COMPROBANDO INFRAESTRUCTURA ANTERIOR                   "
echo "=========================================================="

terraform init -input=false

# Comprobar si hay recursos en el state actual
if [ -f "terraform.tfstate" ] && terraform state list 2>/dev/null | grep -q .; then
    echo ""
    echo "[!] Se ha detectado infraestructura existente de un despliegue anterior."
    echo "[*] Destruyendo todos los recursos antes de recrear..."
    echo ""
    terraform destroy -auto-approve || true
    echo ""
    echo "[✓] Infraestructura anterior destruida."
else
    echo "[✓] No hay infraestructura anterior. Se creará desde cero."
fi

# Limpiar ficheros de state antiguos para evitar conflictos
rm -f terraform.tfstate terraform.tfstate.backup

# Re-inicializar tras la limpieza
terraform init -input=false

# ------------------------------------------------------------------------------
# 4. Terraform Apply
# ------------------------------------------------------------------------------
echo ""
echo "=========================================================="
echo "   CREANDO INFRAESTRUCTURA NUEVA                          "
echo "=========================================================="

echo ""
echo "[*] Creando la infraestructura..."
echo ""
terraform apply -auto-approve

# ------------------------------------------------------------------------------
# 5. Resumen final
# ------------------------------------------------------------------------------
NAT_IP="$(terraform output -raw nat_public_ip)"
WEB_IP="$(terraform output -raw web_elastic_ip)"
INTERNO_IP="$(terraform output -raw interno_private_ip)"

echo ""
echo "=========================================================="
echo "   ¡DESPLIEGUE COMPLETADO CON ÉXITO!                      "
echo "=========================================================="
echo ""
echo "   VPC:              $(terraform output -raw vpc_id)"
echo "   NAT-G6:           $NAT_IP (IP pública temporal)"
echo "   Servidor-Web_G6:  $WEB_IP (Elastic IP fija)"
echo "   Servidor-Interno: $INTERNO_IP (IP privada fija)"
echo ""
echo "   Espera ~60 segundos a que NAT-G6 termine cloud-init."
echo ""
echo "   Configura el acceso SSH por separado:"
echo "     cd INFRAESTRUCTURA/ssh"
echo "     ./configure-ssh.sh"
echo ""
echo "   Destruir al terminar la clase:"
echo "     cd \"$TERRAFORM_DIR\" && terraform destroy -auto-approve"
echo "=========================================================="
