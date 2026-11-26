# T9 · Docker Engine y despliegue automatizado

En esta carpeta están los scripts que **instalan Docker** en los dos servidores EC2 y **despliegan los servicios** del Sprint 2 (MariaDB, BIND9 y WordPress) de forma remota, por SSH, desde nuestro PC. No hace falta entrar a mano en ningún servidor.

Los scripts no dependen de Terraform: solo necesitan que los alias SSH funcionen.

## Índice

1. [Qué se despliega y dónde](#qué-se-despliega-y-dónde)
2. [Requisitos previos](#requisitos-previos)
3. [Scripts](#scripts)
4. [Uso](#uso)
5. [Qué hace cada script](#qué-hace-cada-script)
6. [Estructura en los servidores](#estructura-en-los-servidores)
7. [Comprobaciones](#comprobaciones)
8. [Comandos útiles](#comandos-útiles)
9. [Problemas conocidos](#problemas-conocidos)

---

## Qué se despliega y dónde

```mermaid
flowchart LR
    PC["💻 Nuestro PC<br/>deploy_servicios.sh"]
    subgraph WEB["surant-web · subred pública"]
        WP["🐳 wordpress-g6<br/>:80"]
    end
    subgraph INT["surant-interno · 10.6.2.10"]
        DB["🐳 mariadb-g6<br/>:3306"]
        DNS["🐳 dns-g6<br/>:53 TCP/UDP"]
    end
    PC -- "SSH + scp" --> WEB
    PC -- "SSH + scp<br/>(ProxyJump por surant-web)" --> INT
    WP -- "3306" --> DB
```

| Servidor | Alias SSH | Contenedores | Carpeta del repo |
|---|---|---|---|
| Servidor interno (`10.6.2.10`) | `surant-interno` | `mariadb-g6`, `dns-g6` | [`../mariadb/`](../mariadb/README.md), [`../dns/`](../dns/README.md) |
| Servidor web | `surant-web` | `wordpress-g6` | [`../wordpress/`](../wordpress/README.md) |

---

## Requisitos previos

1. **Infraestructura creada**: VPC, NAT y los dos servidores (a mano o con [Terraform](../../INFRAESTRUCTURA/terraform/README.md)).
2. **La NAT funcionando**: el servidor interno descarga Docker y las imágenes a través de ella. Tras un `terraform apply` hay que esperar ~60 s.
3. **Alias SSH `surant-web` y `surant-interno`** en `~/.ssh/config`. Los crean:
   - En Linux/WSL: [`INFRAESTRUCTURA/ssh/configure-ssh.sh`](../../INFRAESTRUCTURA/ssh/README.md).
   - En Windows: `iniciar.ps1` de Terraform, que ya escribe los mismos alias.
4. **Bash** para ejecutar los scripts (Linux, WSL o Git Bash).

Comprobación rápida:

```bash
ssh surant-web hostname        
ssh surant-interno hostname    
```
![Comprobacion Alias SSH](img/cap1.png)

---

## Scripts

| Script | Se ejecuta en | Qué hace |
|---|---|---|
| [`deploy_servicios.sh`](deploy_servicios.sh) | Nuestro PC | Wrapper: comprueba el SSH y lanza los otros tres en orden |
| [`instalar-docker.sh`](instalar-docker.sh) | Nuestro PC → servidores | Instala Docker Engine y Docker Compose en los hosts indicados |
| [`desplegar-interno.sh`](desplegar-interno.sh) | Nuestro PC → interno | Copia MariaDB y DNS, libera el puerto 53 y levanta los contenedores |
| [`desplegar-web.sh`](desplegar-web.sh) | Nuestro PC → web | Copia WordPress y levanta el contenedor |

---

## Uso

### Todo de una vez (recomendado)

Desde la raíz del repositorio:

```bash
./SERVICIOS/docker/deploy_servicios.sh
```

Con alias distintos de los de por defecto:

```bash
./SERVICIOS/docker/deploy_servicios.sh \
  --internal-host surant-interno \
  --web-host surant-web
```
![Comprobacion despliegue servicios](img/cap2.png)

También se pueden definir con variables de entorno: `SURANT_INTERNAL_HOST` y `SURANT_WEB_HOST`.

El script deploy_servicios ya despliega el resto de scripts.
El orden importa: primero el **interno**, para que MariaDB ya esté lista cuando arranque WordPress.

---

## Qué hace cada script

### `deploy_servicios.sh`

1. Lee los alias de los argumentos o de las variables de entorno (por defecto `surant-interno` y `surant-web`).
2. Hace `ssh -o BatchMode=yes <host> true` contra los dos servidores. Si alguno falla (clave, IP, SG...), el script se para **antes** de tocar nada.
3. Ejecuta `instalar-docker.sh`, `desplegar-interno.sh` y `desplegar-web.sh`.

### `instalar-docker.sh`

Para cada host que recibe (por defecto los dos):

- Si Docker **ya está instalado**, solo se asegura de que `ubuntu` esté en el grupo `docker` y sale. Se puede ejecutar varias veces sin problema.
- Si no, sigue el método oficial de Docker para Ubuntu:
  1. Instala `ca-certificates` y `curl`.
  2. Descarga la clave GPG de Docker a `/etc/apt/keyrings/docker.asc`.
  3. Añade el repositorio `download.docker.com` para la versión de Ubuntu del servidor (`noble`).
  4. Instala `docker-ce`, `docker-ce-cli`, `containerd.io`, `docker-buildx-plugin` y `docker-compose-plugin`.
  5. Añade `ubuntu` al grupo `docker` y activa el servicio con `systemctl enable --now docker`, para que arranque solo al reiniciar el laboratorio.

Se usa el repositorio oficial de Docker y no el paquete `docker.io` de Ubuntu porque trae versiones más recientes y el plugin `docker compose` (v2).

### `desplegar-interno.sh`

1. Crea `~/servicios/mariadb` y `~/servicios/dns/zonas` en el servidor interno.
2. Copia con `scp` el `docker-compose.yml` y el `.env.example` de MariaDB, y el `docker-compose.yml`, `named.conf.local`, `named.conf.options` y las zonas del DNS.
3. Si no existe `~/servicios/mariadb/.env`, lo crea a partir de `.env.example`. Si ya existe, **no lo sobrescribe**.
4. **Libera el puerto 53**: Ubuntu trae `systemd-resolved`, que escucha en `127.0.0.53:53` y no deja arrancar BIND9. Si el puerto está ocupado, desactiva el *stub listener* (`DNSStubListener=no` en `/etc/systemd/resolved.conf.d/bind9.conf`), enlaza `/etc/resolv.conf` a `/run/systemd/resolve/resolv.conf` para que el servidor siga resolviendo nombres y reinicia el servicio.
5. Levanta MariaDB y BIND9 con `sudo docker compose up -d`.
6. Espera hasta **150 segundos** (30 intentos cada 5 s) a que el healthcheck de MariaDB dé OK. Si no responde, termina con error.

### `desplegar-web.sh`

1. Crea `~/servicios/wordpress` en el servidor web.
2. Copia el `docker-compose.yml` y el `.env.example`.
3. Crea `.env` a partir del `.env.example` si no existe.
4. Levanta WordPress y muestra `docker compose ps`.

---

## Estructura en los servidores

```
# Servidor interno
/home/ubuntu/servicios/
├── mariadb/
│   ├── docker-compose.yml
│   ├── .env.example
│   └── .env                  ← se crea en el primer despliegue
└── dns/
    ├── docker-compose.yml
    ├── named.conf.local
    ├── named.conf.options
    └── zonas/
        ├── db.surant.local
        └── db.2.6.10

# Servidor web
/home/ubuntu/servicios/
└── wordpress/
    ├── docker-compose.yml
    ├── .env.example
    └── .env
```

Los datos no están en estas carpetas, sino en **volúmenes de Docker** (`mariadb_data` y `wordpress_data`), que se conservan aunque se borre o se recree el contenedor.

---

## Comprobaciones

```bash
# Docker instalado y activo en los dos servidores
ssh surant-web     'docker --version && docker compose version && systemctl is-active docker'
ssh surant-interno 'docker --version && docker compose version && systemctl is-active docker'

# Contenedores en marcha
ssh surant-interno 'sudo docker ps'    
ssh surant-web     'sudo docker ps'    

# Puerto 53 ocupado por BIND9 y no por systemd-resolved
ssh surant-interno 'sudo ss -tulpn | grep ":53 "'
```
![Docker activo en surant-interno](img/cap3.png)
![Docker activo en surant-web](img/cap4.png)

![Contenedor en marcha surant-interno](img/cap5.png)
![Contenedor en marcha surant-web](img/cap6.png)

![Comprobacion puerto 53 ocupado](img/cap7.png)

Las pruebas de cada servicio están en su README: [MariaDB](../mariadb/README.md#comprobaciones), [DNS](../dns/README.md#comprobaciones) y [WordPress](../wordpress/README.md#comprobaciones).

---

## Comandos útiles

Dentro de la carpeta del servicio en el servidor (`cd ~/servicios/<servicio>`):

| Comando | Para qué |
|---|---|
| `sudo docker compose ps` | Estado de los contenedores |
| `sudo docker compose logs -f` | Ver los logs en directo |
| `sudo docker compose restart` | Reiniciar el servicio (por ejemplo, tras cambiar una zona DNS) |
| `sudo docker compose down` | Parar y borrar el contenedor (los volúmenes se mantienen) |
| `sudo docker compose down -v` | Parar y **borrar también los datos** |
| `sudo docker compose pull && sudo docker compose up -d` | Actualizar la imagen |

Todos los contenedores tienen `restart: unless-stopped`, así que vuelven a arrancar solos cuando se enciende el laboratorio.

---

## Problemas conocidos

- **`Permission denied` al usar `docker` sin `sudo`**: el grupo `docker` se aplica en la siguiente sesión SSH. Basta con salir y volver a entrar (los scripts usan `sudo`, así que no les afecta).
- **El interno no descarga nada**: la NAT está apagada o aún no ha terminado cloud-init. La ruta privada aparece como *Blackhole* en la consola.
- **`ssh: Could not resolve hostname surant-web`**: faltan los alias en `~/.ssh/config`. Ver [requisitos](#requisitos-previos).
- **Redespliegue con Terraform**: los scripts de Terraform destruyen los servidores, así que después hay que volver a ejecutar `deploy_servicios.sh` y **se pierden los datos** de MariaDB y WordPress.
