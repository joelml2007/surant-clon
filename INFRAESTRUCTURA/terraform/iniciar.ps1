# ==============================================================================
# iniciar.ps1 — Script principal para desplegar la infraestructura SURANT (Windows)
#
# Uso (desde la carpeta del proyecto):
#   powershell -ExecutionPolicy Bypass -File .\iniciar.ps1
#
# 1. Comprueba si el equipo ya está configurado (Terraform + clave SSH).
#    Si no lo está, ejecuta setup.ps1 automáticamente.
# 2. Ejecuta deploy.ps1 para pedir credenciales, crear la infraestructura
#    con Terraform y configurar el acceso SSH con ProxyJump.
# ==============================================================================

$ErrorActionPreference = 'Stop'

# Localizar las carpetas del proyecto
$ScriptDir    = $PSScriptRoot
$TerraformDir = $ScriptDir
$ScriptsDir   = Join-Path $ScriptDir 'scripts_powershell'
$SshKeyFile   = Join-Path $HOME '.ssh\labsuser.pem'

Write-Host "=========================================================="
Write-Host "        SURANT — Grupo 6 — AWS Learner Lab                "
Write-Host "=========================================================="

# ------------------------------------------------------------------------------
# 1. Comprobar si el equipo ya está configurado
# ------------------------------------------------------------------------------
$NecesitaSetup = $false

if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) {
    Write-Host "[!] Terraform no está instalado."
    $NecesitaSetup = $true
}

if (-not (Test-Path $SshKeyFile)) {
    Write-Host "[!] Clave SSH labsuser.pem no encontrada en ~\.ssh\"
    $NecesitaSetup = $true
}

if ($NecesitaSetup) {
    Write-Host ""
    Write-Host ">> Se necesita configurar el equipo. Ejecutando setup.ps1 ..."
    Write-Host ""
    & (Join-Path $ScriptsDir 'setup.ps1')
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    Write-Host ""
}

# Verificar que todo quedó bien tras el setup
if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) {
    Write-Host "[-] Error: Terraform sigue sin estar instalado tras ejecutar setup.ps1."
    Write-Host "    Cierra esta ventana de PowerShell, abre una nueva y vuelve a probar."
    exit 1
}

if (-not (Test-Path $SshKeyFile)) {
    Write-Host "[-] Error: labsuser.pem sigue sin estar en ~\.ssh\"
    Write-Host "    Descárgalo de AWS Academy (AWS Details -> Download PEM) y guárdalo en $SshKeyFile"
    exit 1
}

Write-Host "[OK] Equipo configurado correctamente."

# ------------------------------------------------------------------------------
# 2. Ejecutar el despliegue de Terraform
# ------------------------------------------------------------------------------
& (Join-Path $ScriptsDir 'deploy.ps1') -TerraformDir $TerraformDir
exit $LASTEXITCODE
