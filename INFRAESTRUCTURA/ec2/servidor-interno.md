# T6 · Servidor interno

Servidor Ubuntu en la subred privada, sin IP pública. Es el que tendrá el DNS y MariaDB. Solo acepta conexiones del servidor web y sale a Internet a través de la instancia NAT.

## Índice

1. [Resumen](#resumen)
2. [Paso 1: Grupo de seguridad](#paso-1-grupo-de-seguridad)
3. [Paso 2: Lanzar la instancia](#paso-2-lanzar-la-instancia)
4. [Paso 3: Acceso por el bastion](#paso-3-acceso-por-el-bastion)
5. [Paso 4: Salida a Internet por la NAT](#paso-4-salida-a-internet-por-la-nat)
6. [Paso 5: Comprobar el grupo de seguridad](#paso-5-comprobar-el-grupo-de-seguridad)
7. [Paso 6: Nombre de la máquina](#paso-6-nombre-de-la-máquina)

---

## Resumen

| Dato | Valor |
|---|---|
| AMI | Ubuntu Server 24.04 LTS |
| Disco | 20 GiB |
| Subred | `Subred-Privada-G6` (`10.6.2.0/24`) |
| IP privada | `10.6.2.10` (fija) |
| IP pública | Ninguna |
| Grupo de seguridad | `SG-Interno-G6` (`sg-0dbba7857a8cf4711`) |
| Acceso | Por SSH a través del servidor web (bastion) |
| Salida a Internet | A través de `NAT-G6` |

---

## Paso 1: Grupo de seguridad

Creé el grupo de seguridad `SG-Interno-G6` en la VPC del proyecto. El servidor interno solo acepta conexiones que vengan del grupo de seguridad del servidor web. No usé una IP como origen, sino el propio grupo de seguridad, así que si el servidor web cambia de IP privada la regla sigue funcionando. Además, solo abrí los puertos que hacen falta: SSH, MariaDB y DNS.

| Tipo | Puerto | Origen | Descripción |
|---|---|---|---|
| SSH | 22 | `SG-Web-G6` | SSH desde el bastion |
| MYSQL/Aurora | 3306 | `SG-Web-G6` | MariaDB |
| DNS (UDP) | 53 | `SG-Web-G6` | DNS |
| DNS (TCP) | 53 | `SG-Web-G6` | DNS |

![Grupo de seguridad SG-Interno-G6](img/interno-01-sg.png)

En todas las reglas el origen es `sg-035fdec4709a1ec3f`, que es el grupo de seguridad `SG-Web-G6` del servidor web.

## Paso 2: Lanzar la instancia

Lancé el servidor interno en la subred privada y sin IP pública, así que desde Internet no se puede llegar a él. Le fijé la IP privada `10.6.2.10` (en **Configuración de red avanzada → IP principal**) porque va a ser el servidor DNS y los demás tienen que saber siempre dónde está. Tiene 20 GiB de almacenamiento.

![Configuración de red del servidor interno](img/interno-02-red.png)

## Paso 3: Acceso por el bastion

Como el servidor interno no tiene IP pública, no me puedo conectar a él directamente desde mi PC. Para entrar uso el servidor web como **bastion**: primero me conecto al servidor web y, desde él, salto al interno.

```
Mi PC ──SSH──> Servidor web (107.21.220.201) ──SSH──> Servidor interno (10.6.2.10)
```

### 3.1 Forma manual (ProxyCommand)

Es el comando que nos dio el profesor. Lo lanzo desde la carpeta donde tengo la clave:

```powershell
cd $env:USERPROFILE\Downloads
ssh -i labsuser.pem -o ProxyCommand="ssh -i labsuser.pem -W %h:%p ubuntu@107.21.220.201" ubuntu@10.6.2.10
```

Primero se abre una conexión al servidor web con su IP elástica y, a través de ella, se reenvía la conexión a la IP privada del servidor interno (`%h:%p` es el host y el puerto de destino). La clave `labsuser.pem` se queda en mi ordenador.

![Acceso con ProxyCommand](img/interno-03-proxycommand.png)

### 3.2 Forma mejorada (archivo config de SSH con ProxyJump)

Para no tener que escribir el comando entero cada vez, en el archivo de configuración de SSH de mi PC definí dos hosts: `web-g6`, con la IP elástica del servidor web, e `interno-g6`, con la IP privada `10.6.2.10` y la opción `ProxyJump web-g6`.

Creé el archivo desde PowerShell (antes con `New-Item`, para que el Bloc de notas no lo guarde como `config.txt`):

```powershell
mkdir "$env:USERPROFILE\.ssh" -Force
if (!(Test-Path "$env:USERPROFILE\.ssh\config")) { New-Item "$env:USERPROFILE\.ssh\config" -ItemType File }
notepad "$env:USERPROFILE\.ssh\config"
```

Contenido del archivo:

```
Host web-g6
    HostName 107.21.220.201
    User ubuntu
    IdentityFile C:/Users/mmaur/Downloads/labsuser.pem

Host interno-g6
    HostName 10.6.2.10
    User ubuntu
    IdentityFile C:/Users/mmaur/Downloads/labsuser.pem
    ProxyJump web-g6
```

![Archivo config de SSH](img/interno-04-ssh-config.png)

Comprobé que el archivo se llama `config` a secas:

![Archivo config en la carpeta .ssh](img/interno-05-ssh-config-ls.png)

Así, con el comando `ssh interno-g6` la conexión pasa por el servidor web y llega al interno. La clave `labsuser.pem` se queda en mi ordenador y no la copio a ningún servidor, porque si alguien entrara en el servidor web podría usarla.

![Conexión al servidor interno con ssh interno-g6](img/interno-06-ssh-proxyjump.png)

### Por qué el bastion es el servidor web y no la NAT

La NAT sirve para que el servidor interno **salga** a Internet; el bastion sirve para que yo **entre** al servidor interno. Usé el servidor web como bastion porque el enunciado pide que el servidor interno solo acepte tráfico de su grupo de seguridad. En un entorno real sería más seguro usar un bastion dedicado (o la propia instancia NAT), para no depender de un servidor que está expuesto a Internet.

## Paso 4: Salida a Internet por la NAT

Desde el servidor interno, `curl ifconfig.me` devuelve la IP pública de la instancia NAT y no la del servidor web. Eso demuestra que el tráfico sale a Internet a través de la NAT, aunque el servidor no tenga IP pública. También pude actualizar el sistema sin problemas.

```bash
curl ifconfig.me
```

![curl ifconfig.me devuelve la IP de la NAT](img/interno-07-curl-nat.png)

La IP que sale es la que tenía la NAT en ese momento. Cambia cada vez que se arranca el laboratorio, por eso no coincide con la de otras capturas.

```bash
sudo apt update && sudo apt upgrade -y
```

![apt update desde el servidor interno](img/interno-08-apt.png)

```bash
ping 8.8.8.8
```

![ping a Internet desde el servidor interno](img/interno-09-ping.png)

## Paso 5: Comprobar el grupo de seguridad

Comprobé el grupo de seguridad del servidor interno con `nc` contra el puerto 22.

Desde el servidor web la conexión funciona:

```bash
nc -zv 10.6.2.10 22
```

![nc desde el servidor web: succeeded](img/interno-10-nc-web.png)

Desde la instancia NAT, que también está en la VPC pero no tiene el grupo `SG-Web-G6`, no conecta:

```bash
nc -zv -w 5 10.6.2.10 22
```

![nc desde la NAT: timed out](img/interno-11-nc-nat.png)

Así queda demostrado que el servidor interno solo acepta tráfico del servidor web.

## Paso 6: Nombre de la máquina

Igual que en el servidor web, le cambié el nombre a `servidor-interno-g6`:

```bash
sudo hostnamectl set-hostname servidor-interno-g6
echo "127.0.1.1 servidor-interno-g6" | sudo tee -a /etc/hosts
echo "preserve_hostname: true" | sudo tee /etc/cloud/cloud.cfg.d/99-hostname.cfg
```
