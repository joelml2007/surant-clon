# ==============================================================================
# deploy.ps1 — Despliegue de la infraestructura en AWS Academy Learner Lab (Windows)
#
# Se ejecuta CADA VEZ que se inicia o reinicia el Learner Lab.
# Pide las credenciales (pegar bloque [default]), despliega con Terraform
# y configura el acceso SSH con ProxyJump automáticamente.
#
# Recibe como parámetro -TerraformDir la ruta al directorio de Terraform.
# ==============================================================================

param(
    [Parameter(Mandatory = $true)]
    [string]$TerraformDir
)

$ErrorActionPreference = 'Stop'

$SshDir             = Join-Path $HOME '.ssh'
$AwsDir             = Join-Path $HOME '.aws'
$AwsCredentialsFile = Join-Path $AwsDir 'credentials'
$SshConfigFile      = Join-Path $SshDir 'config'
$Utf8SinBom         = New-Object System.Text.UTF8Encoding $false

# Ejecuta terraform y para el script si falla (equivale a "set -e" para comandos externos)
function Invoke-Terraform {
    & terraform @args
    if ($LASTEXITCODE -ne 0) {
        throw "Falló: terraform $($args -join ' ') (código $LASTEXITCODE)"
    }
}

Write-Host ""
Write-Host "=========================================================="
Write-Host "   DESPLIEGUE EN AWS ACADEMY LEARNER LAB                  "
Write-Host "=========================================================="

# ------------------------------------------------------------------------------
# 1. Pegar bloque completo de credenciales [default]
# ------------------------------------------------------------------------------
Write-Host ""
Write-Host "En AWS Academy: ve a 'AWS Details' -> 'AWS CLI' (pulsa 'Show')."
Write-Host "Selecciona y copia TODO el bloque, incluyendo la línea [default]."
Write-Host ""
Write-Host "Pégalo aquí abajo (clic derecho para pegar) y pulsa ENTER dos veces para continuar:"
Write-Host "----------------------------------------------------------"

New-Item -ItemType Directory -Force -Path $AwsDir | Out-Null

$lineas = New-Object System.Collections.Generic.List[string]
$vacias = 0
while ($true) {
    $linea = Read-Host
    if ([string]::IsNullOrWhiteSpace($linea)) {
        $vacias++
        if ($vacias -ge 2) { break }
    }
    else {
        $vacias = 0
        $lineas.Add($linea.Trim())
    }
}

# Validar contenido
if (-not ($lineas | Select-String -Pattern 'aws_access_key_id' -Quiet)) {
    Write-Host ""
    Write-Host "[-] Error: No se detectó 'aws_access_key_id' en el texto pegado."
    Write-Host "    Asegúrate de copiar el bloque completo desde AWS Details."
    exit 1
}

# Asegurar cabecera [default]
if (-not ($lineas | Select-String -Pattern '[default]' -SimpleMatch -Quiet)) {
    $lineas.Insert(0, '[default]')
}

# Guardar en UTF-8 SIN BOM (con BOM, Terraform/AWS no reconocen el perfil [default])
[System.IO.File]::WriteAllLines($AwsCredentialsFile, $lineas, $Utf8SinBom)
icacls $AwsCredentialsFile /inheritance:r /grant:r "${env:USERNAME}:(F)" | Out-Null
Write-Host ""
Write-Host "[OK] Credenciales guardadas en $AwsCredentialsFile"

# Limpiar variables de entorno que podrían sobreescribir el archivo
Remove-Item Env:AWS_ACCESS_KEY_ID, Env:AWS_SECRET_ACCESS_KEY, Env:AWS_SESSION_TOKEN -ErrorAction SilentlyContinue

# ------------------------------------------------------------------------------
# 2. Detectar IP pública actual
# ------------------------------------------------------------------------------
Write-Host ""
Write-Host "[*] Detectando tu IP pública actual..."
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$MyIp = ''
foreach ($url in @('https://ifconfig.me/ip', 'https://api.ipify.org')) {
    try {
        $respuesta = (Invoke-RestMethod -Uri $url -TimeoutSec 5).ToString().Trim()
        if ($respuesta -match '^\d{1,3}(\.\d{1,3}){3}$') { $MyIp = $respuesta; break }
    } catch {}
}

if ($MyIp) {
    $AdminCidr = "$MyIp/32"
    Write-Host "[OK] IP detectada: $AdminCidr -> se autorizará en los Security Groups para SSH"
}
else {
    Write-Host "[!] No se pudo autodetectar tu IP. Se usará 0.0.0.0/0 (abierto a todo)."
    $AdminCidr = '0.0.0.0/0'
}

Push-Location $TerraformDir
try {
    # --------------------------------------------------------------------------
    # 3. Preparar terraform.tfvars si no existe
    # --------------------------------------------------------------------------
    if (-not (Test-Path 'terraform.tfvars') -and (Test-Path 'terraform.tfvars.example')) {
        Copy-Item 'terraform.tfvars.example' 'terraform.tfvars'
        Write-Host "[OK] Creado terraform.tfvars a partir de terraform.tfvars.example"
    }

    # --------------------------------------------------------------------------
    # 4. Destruir infraestructura anterior si existe
    # --------------------------------------------------------------------------
    Write-Host ""
    Write-Host "=========================================================="
    Write-Host "   COMPROBANDO INFRAESTRUCTURA ANTERIOR                   "
    Write-Host "=========================================================="

    Invoke-Terraform init -input=false

    # Comprobar si hay recursos en el state actual
    $hayRecursos = $false
    if (Test-Path 'terraform.tfstate') {
        $prev = $ErrorActionPreference
        $ErrorActionPreference = 'Continue'
        $estado = & terraform state list 2>$null
        $ErrorActionPreference = $prev
        if ($LASTEXITCODE -eq 0 -and $estado) { $hayRecursos = $true }
    }

    if ($hayRecursos) {
        Write-Host ""
        Write-Host "[!] Se ha detectado infraestructura existente de un despliegue anterior."
        Write-Host "[*] Destruyendo todos los recursos antes de recrear..."
        Write-Host ""
        & terraform destroy -auto-approve   # si falla, se continúa igual (como "|| true")
        Write-Host ""
        Write-Host "[OK] Infraestructura anterior destruida."
    }
    else {
        Write-Host "[OK] No hay infraestructura anterior. Se creará desde cero."
    }

    # Limpiar ficheros de state antiguos para evitar conflictos
    Remove-Item 'terraform.tfstate', 'terraform.tfstate.backup' -Force -ErrorAction SilentlyContinue

    # Re-inicializar tras la limpieza
    Invoke-Terraform init -input=false

    # --------------------------------------------------------------------------
    # 5. Terraform Apply
    # --------------------------------------------------------------------------
    Write-Host ""
    Write-Host "=========================================================="
    Write-Host "   CREANDO INFRAESTRUCTURA NUEVA                          "
    Write-Host "=========================================================="
    Write-Host ""
    Write-Host "[*] Creando la infraestructura (admin_cidr=$AdminCidr)..."
    Write-Host ""
    Invoke-Terraform apply "-var=admin_cidr=$AdminCidr" -auto-approve

    # --------------------------------------------------------------------------
    # 6. Configurar ~\.ssh\config con ProxyJump (sin duplicar entradas)
    # --------------------------------------------------------------------------
    Write-Host ""
    Write-Host "[*] Configurando acceso SSH con ProxyJump..."

    $WebIp     = (& terraform output -raw web_elastic_ip)
    $InternoIp = (& terraform output -raw interno_private_ip)

    # Mismos alias que INFRAESTRUCTURA/ssh/configure-ssh.sh
    $WebHost     = 'surant-web'
    $InternoHost = 'surant-interno'

    # En Windows, el equivalente a /dev/null es NUL
    $SshBlock = @(
        ''
        "Host $WebHost"
        "    HostName $WebIp"
        '    User ubuntu'
        '    IdentityFile ~/.ssh/labsuser.pem'
        '    IdentitiesOnly yes'
        '    ServerAliveInterval 30'
        '    ServerAliveCountMax 3'
        '    StrictHostKeyChecking no'
        '    UserKnownHostsFile NUL'
        ''
        "Host $InternoHost"
        "    HostName $InternoIp"
        '    User ubuntu'
        '    IdentityFile ~/.ssh/labsuser.pem'
        '    IdentitiesOnly yes'
        "    ProxyJump $WebHost"
        '    StrictHostKeyChecking no'
        '    UserKnownHostsFile NUL'
    )

    New-Item -ItemType Directory -Force -Path $SshDir | Out-Null

    # Eliminar entradas antiguas de surant-web / surant-interno
    # (y las de web-g6 / interno-g6 que creaban versiones anteriores de este script)
    $aliasViejos = @($WebHost, $InternoHost, 'web-g6', 'interno-g6')
    $conservar = New-Object System.Collections.Generic.List[string]
    if (Test-Path $SshConfigFile) {
        $saltar = $false
        foreach ($l in (Get-Content $SshConfigFile)) {
            if ($l -match '^\s*Host\s+(\S+)\s*$' -and $aliasViejos -contains $Matches[1]) { $saltar = $true; continue }
            if ($l -match '^\s*(Host|Match)\s') { $saltar = $false }
            if (-not $saltar) { $conservar.Add($l) }
        }
        # Quitar líneas vacías sobrantes al final
        while ($conservar.Count -gt 0 -and [string]::IsNullOrWhiteSpace($conservar[$conservar.Count - 1])) {
            $conservar.RemoveAt($conservar.Count - 1)
        }
    }

    $conservar.AddRange([string[]]$SshBlock)
    [System.IO.File]::WriteAllLines($SshConfigFile, $conservar, $Utf8SinBom)

    Write-Host "[OK] ~\.ssh\config actualizado:"
    Write-Host "    - $WebHost     -> $WebIp (acceso directo)"
    Write-Host "    - $InternoHost -> $InternoIp (salto automático por $WebHost / ProxyJump)"

    # --------------------------------------------------------------------------
    # 7. Resumen final
    # --------------------------------------------------------------------------
    $NatIp = (& terraform output -raw nat_public_ip)
    $VpcId = (& terraform output -raw vpc_id)

    Write-Host ""
    Write-Host "=========================================================="
    Write-Host "   ¡DESPLIEGUE COMPLETADO CON ÉXITO!                      "
    Write-Host "=========================================================="
    Write-Host ""
    Write-Host "   VPC:              $VpcId"
    Write-Host "   NAT-G6:           $NatIp (IP pública temporal)"
    Write-Host "   Servidor-Web_G6:  $WebIp (Elastic IP fija)"
    Write-Host "   Servidor-Interno: $InternoIp (IP privada fija)"
    Write-Host ""
    Write-Host "   Espera ~60 segundos a que NAT-G6 termine cloud-init."
    Write-Host ""
    Write-Host "   Conectarte:"
    Write-Host "     ssh $WebHost        -> Servidor Web (bastión)"
    Write-Host "     ssh $InternoHost    -> Servidor Interno (a través del bastión)"
    Write-Host ""
    Write-Host "   Destruir al terminar la clase:"
    Write-Host "     cd `"$TerraformDir`"; terraform destroy -auto-approve"
    Write-Host "=========================================================="
}
finally {
    Pop-Location
}
exit 0
