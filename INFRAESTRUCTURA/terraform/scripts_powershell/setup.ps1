# ==============================================================================
# setup.ps1 — Preparación inicial del equipo Windows (solo 1 vez por máquina)
#
# Instala Terraform (con winget), comprueba el cliente SSH de Windows,
# configura la clave SSH del Learner Lab y crea las carpetas ~\.aws y ~\.ssh.
# ==============================================================================

$ErrorActionPreference = 'Stop'

$SshDir     = Join-Path $HOME '.ssh'
$AwsDir     = Join-Path $HOME '.aws'
$SshKeyFile = Join-Path $SshDir 'labsuser.pem'

# Recarga el PATH de la sesión (winget lo modifica, pero la ventana actual no se entera)
function Update-SessionPath {
    $machine = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $user    = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = "$machine;$user"
}

# Equivalente a "chmod 400": quita la herencia y deja solo lectura para tu usuario.
# Si no se hace, ssh de Windows rechaza la clave ("UNPROTECTED PRIVATE KEY FILE").
function Set-PermisosClave([string]$Ruta) {
    icacls $Ruta /inheritance:r /grant:r "${env:USERNAME}:(R)" | Out-Null
}

Write-Host "=========================================================="
Write-Host "   CONFIGURACIÓN INICIAL DEL EQUIPO (Windows)             "
Write-Host "=========================================================="
Write-Host ""

# ------------------------------------------------------------------------------
# 1. Instalar Terraform si no está instalado
# ------------------------------------------------------------------------------
if (Get-Command terraform -ErrorAction SilentlyContinue) {
    $ver = (& terraform version | Select-Object -First 1)
    Write-Host "[OK] Terraform ya está instalado: $ver"
}
else {
    Write-Host "[*] Instalando Terraform con winget..."

    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host "[-] Error: winget no está disponible."
        Write-Host "    Instala 'Instalador de aplicación' (App Installer) desde Microsoft Store"
        Write-Host "    o descarga Terraform a mano desde https://developer.hashicorp.com/terraform/install"
        exit 1
    }

    & winget install --id Hashicorp.Terraform -e --accept-source-agreements --accept-package-agreements
    Update-SessionPath

    # Si sigue sin verse, buscar el ejecutable en la carpeta de paquetes de winget
    if (-not (Get-Command terraform -ErrorAction SilentlyContinue)) {
        $exe = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Microsoft\WinGet\Packages') `
                 -Recurse -Filter 'terraform.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($exe) { $env:Path += ";$($exe.DirectoryName)" }
    }

    if (Get-Command terraform -ErrorAction SilentlyContinue) {
        $ver = (& terraform version | Select-Object -First 1)
        Write-Host "[OK] Terraform instalado correctamente: $ver"
    }
    else {
        Write-Host "[-] Error: No se pudo instalar Terraform."
        exit 1
    }
}

# ------------------------------------------------------------------------------
# 2. Comprobar el cliente SSH de Windows (OpenSSH)
# ------------------------------------------------------------------------------
if (Get-Command ssh -ErrorAction SilentlyContinue) {
    Write-Host "[OK] Cliente SSH de Windows disponible."
}
else {
    Write-Host "[!] No se encontró el cliente SSH."
    Write-Host "    Actívalo en: Configuración -> Sistema -> Características opcionales"
    Write-Host "    -> Agregar una característica -> 'Cliente OpenSSH'."
}

# ------------------------------------------------------------------------------
# 3. Crear directorios necesarios
# ------------------------------------------------------------------------------
New-Item -ItemType Directory -Force -Path $SshDir | Out-Null
New-Item -ItemType Directory -Force -Path $AwsDir | Out-Null
Write-Host "[OK] Directorios ~\.ssh y ~\.aws listos."

# ------------------------------------------------------------------------------
# 4. Buscar y colocar la clave SSH labsuser.pem
# ------------------------------------------------------------------------------
if (Test-Path $SshKeyFile) {
    Set-PermisosClave $SshKeyFile
    Write-Host "[OK] Clave SSH encontrada en $SshKeyFile (permisos de solo lectura aplicados)."
}
else {
    # Carpetas donde suele acabar la descarga (incluye Escritorio de OneDrive)
    $carpetas = @()
    try { $carpetas += (New-Object -ComObject Shell.Application).NameSpace('shell:Downloads').Self.Path } catch {}
    $carpetas += (Join-Path $HOME 'Downloads')
    $carpetas += (Join-Path $HOME 'Descargas')
    $carpetas += [Environment]::GetFolderPath('Desktop')
    $carpetas += (Join-Path $HOME 'Desktop')
    $carpetas += (Join-Path $HOME 'Escritorio')
    $carpetas += $HOME

    $encontrada = $null
    foreach ($dir in ($carpetas | Where-Object { $_ } | Select-Object -Unique)) {
        $candidata = Join-Path $dir 'labsuser.pem'
        if (Test-Path $candidata) {
            Copy-Item $candidata $SshKeyFile -Force
            Set-PermisosClave $SshKeyFile
            $encontrada = $candidata
            Write-Host "[OK] Clave encontrada en $encontrada -> copiada a $SshKeyFile"
            break
        }
    }

    if (-not $encontrada) {
        Write-Host ""
        Write-Host "[!] ATENCIÓN: No se encontró labsuser.pem en tu equipo."
        Write-Host ""
        Write-Host "    1. Abre AWS Academy -> Learner Lab -> AWS Details"
        Write-Host "    2. Haz clic en 'Download PEM' (NO el PPK) para descargar labsuser.pem"
        Write-Host "    3. Déjalo en tu carpeta Descargas y vuelve a ejecutar iniciar.ps1"
        Write-Host "       (el script lo moverá solo a $SshKeyFile)"
        Write-Host ""
        exit 1
    }
}

Write-Host ""
Write-Host "[OK] Configuración inicial completada."
exit 0
