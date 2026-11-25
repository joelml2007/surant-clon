# T10 · MariaDB

Base de datos del proyecto. Corre en un contenedor Docker en el **servidor interno** (`10.6.2.10`), en la subred privada, y la usa WordPress desde el servidor web.

## Índice

1. [Resumen](#resumen)
2. [Archivos](#archivos)
3. [Configuración](#configuración)
4. [Despliegue](#despliegue)
5. [Comprobaciones](#comprobaciones)
6. [Seguridad](#seguridad)
7. [Copias de seguridad](#copias-de-seguridad)
8. [Comandos útiles](#comandos-útiles)

---

## Resumen

| Dato | Valor |
|---|---|
| Servidor | `Servidor-Interno_G6` (`10.6.2.10`, sin IP pública) |
| Imagen | `mariadb:11` |
| Contenedor | `mariadb-g6` |
| Puerto | `3306/tcp` (publicado en el host) |
| Base de datos | `wordpress_surant` |
| Usuario de la aplicación | `wp_user` |
| Datos | Volumen Docker `mariadb_data` → `/var/lib/mysql` |
| Reinicio | `unless-stopped` |
| Healthcheck | `healthcheck.sh --connect --innodb_initialized` cada 10 s |
| Quién puede conectarse | Solo el servidor web (lo filtra `SG-Interno-G6`) |

```mermaid
flowchart LR
    WP["wordpress-g6<br/>servidor web"] -- "TCP 3306<br/>SG-Interno-G6 permite<br/>origen SG-Web-G6" --> H["10.6.2.10:3306"]
    H --> DB["mariadb-g6<br/>wordpress_surant"]
    DB --- V[("volumen<br/>mariadb_data")]
```

---

## Archivos

| Archivo | Para qué |
|---|---|
| [`docker-compose.yml`](docker-compose.yml) | Define el contenedor, el puerto, el volumen y el healthcheck |
| [`.env.example`](.env.example) | Plantilla de las credenciales. Se copia a `.env` en el servidor |
| `.env` | Credenciales reales. Solo existe en el servidor y **no se sube a Git** (lo bloquea el `.gitignore`) |

---

## Configuración

### `docker-compose.yml`

- **`image: mariadb:11`**: rama 11 de MariaDB, que es la versión estable actual.
- **`ports: "3306:3306"`**: MariaDB escucha en todas las interfaces del servidor interno. Aunque esté publicado en `0.0.0.0`, desde fuera de la VPC no se puede llegar porque el servidor no tiene IP pública, y dentro de la VPC solo deja pasar `SG-Interno-G6` desde `SG-Web-G6`.
- **Variables de entorno**: en el **primer arranque**, la imagen oficial crea la base de datos `MARIADB_DATABASE` y el usuario `MARIADB_USER` con todos los permisos sobre ella, y pone la contraseña de `root`. Si no hay `.env`, el compose tiene valores por defecto.
- **Volumen `mariadb_data`**: guarda `/var/lib/mysql` fuera del contenedor, para que los datos no se pierdan al recrearlo o actualizar la imagen.
- **Healthcheck**: comprueba que se puede conectar y que InnoDB está inicializado. `docker ps` muestra el contenedor como `healthy`, y el script de despliegue espera a ese estado antes de continuar.

### `.env`

| Variable | Valor en el ejemplo | Uso |
|---|---|---|
| `MARIADB_ROOT_PASSWORD` | *(ver `.env.example`)* | Contraseña de `root` |
| `MARIADB_DATABASE` | `wordpress_surant` | Base de datos que se crea |
| `MARIADB_USER` | `wp_user` | Usuario de WordPress |
| `MARIADB_PASSWORD` | *(ver `.env.example`)* | Contraseña de `wp_user` |

> [!IMPORTANT]
> `MARIADB_DATABASE`, `MARIADB_USER` y `MARIADB_PASSWORD` tienen que coincidir con `WORDPRESS_DB_NAME`, `WORDPRESS_DB_USER` y `WORDPRESS_DB_PASSWORD` del [`.env` de WordPress](../wordpress/README.md#configuración). Si no, WordPress muestra *"Error establishing a database connection"*.

> [!NOTE]
> Las variables solo se aplican la **primera vez**, cuando el volumen está vacío. Si se cambia una contraseña en `.env` después, no tiene efecto: hay que cambiarla con SQL (`ALTER USER`) o borrar el volumen (`docker compose down -v`, que borra los datos).

---

## Despliegue

Se despliega automáticamente con [`../docker/desplegar-interno.sh`](../docker/README.md#desplegar-internosh), que copia los archivos a `~/servicios/mariadb`, crea el `.env` y espera al healthcheck.

A mano, en el servidor interno:

```bash
cd ~/servicios/mariadb
cp .env.example .env        # y cambiar las contraseñas
sudo docker compose up -d
sudo docker compose ps
```

---

## Comprobaciones

### 1. El contenedor está sano

```bash
ssh surant-interno
sudo docker ps --filter name=mariadb-g6     # STATUS: Up ... (healthy)
sudo docker exec mariadb-g6 healthcheck.sh --connect --innodb_initialized && echo OK
```

### 2. La base de datos y el usuario existen

```bash
sudo docker exec -it mariadb-g6 mariadb -u root -p \
  -e "SHOW DATABASES; SELECT User, Host FROM mysql.user;"
```

Debe aparecer `wordpress_surant` y el usuario `wp_user` con host `%` (puede conectarse desde cualquier IP; quien realmente limita es el grupo de seguridad).

### 3. Escucha en el 3306

```bash
sudo ss -tlnp | grep 3306
```

### 4. El servidor web llega a MariaDB

```bash
ssh surant-web
nc -zv 10.6.2.10 3306      # Connection to 10.6.2.10 3306 port [tcp/mysql] succeeded!
```

### 5. Nadie más llega

Desde la instancia NAT, que está en la VPC pero no tiene `SG-Web-G6`, la conexión debe dar *timeout*:

```bash
nc -zv -w 5 10.6.2.10 3306    # timed out
```

Es la misma prueba que se hizo con el puerto 22 en [servidor-interno.md](../../INFRAESTRUCTURA/ec2/servidor-interno.md#paso-5-comprobar-el-grupo-de-seguridad).

---

## Seguridad

- El servidor interno **no tiene IP pública** y está en la subred privada: desde Internet no se puede llegar al 3306.
- `SG-Interno-G6` solo acepta el 3306 con origen `SG-Web-G6`.
- Las credenciales reales van en `.env`, que no se sube al repositorio.
- WordPress usa `wp_user`, que solo tiene permisos sobre `wordpress_surant`, y no `root`.

> [!WARNING]
> `.env.example` y los valores por defecto del `docker-compose.yml` contienen contraseñas de ejemplo que están en el repositorio. Sirven para el laboratorio, pero **hay que cambiarlas en el `.env` del servidor** antes de usarlo para algo real.

---

## Copias de seguridad

Los datos están en el volumen `mariadb_data`, dentro del disco EBS del servidor interno, así que las **AMI y snapshots EBS** del servidor también los incluyen. Además, se puede sacar un volcado lógico:

```bash
# Copia
sudo docker exec mariadb-g6 sh -c 'mariadb-dump -u root -p"$MARIADB_ROOT_PASSWORD" --databases wordpress_surant' > backup_$(date +%F).sql

# Restauración
sudo docker exec -i mariadb-g6 sh -c 'mariadb -u root -p"$MARIADB_ROOT_PASSWORD"' < backup_AAAA-MM-DD.sql
```

> Si se redespliega con los scripts de Terraform, el servidor se destruye y el volumen con él. Hay que hacer el volcado **antes**.

---

## Comandos útiles

```bash
cd ~/servicios/mariadb
sudo docker compose logs -f                   # logs
sudo docker compose restart                   # reiniciar
sudo docker exec -it mariadb-g6 mariadb -u root -p   # consola SQL
sudo docker volume inspect mariadb_mariadb_data      # dónde están los datos en el host
```
