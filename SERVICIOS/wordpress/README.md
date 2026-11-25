# T12 · WordPress

Web pública de Surant (portal de clientes y tienda online). Corre en un contenedor Docker en el **servidor web**, en la subred pública, y guarda sus datos en MariaDB, en el **servidor interno** (`10.6.2.10`).

## Índice

1. [Resumen](#resumen)
2. [Archivos](#archivos)
3. [Configuración](#configuración)
4. [Despliegue](#despliegue)
5. [Instalación desde el navegador](#instalación-desde-el-navegador)
6. [Comprobaciones](#comprobaciones)
7. [Problemas frecuentes](#problemas-frecuentes)
8. [Pendiente para el Sprint 3](#pendiente-para-el-sprint-3)

---

## Resumen

| Dato | Valor |
|---|---|
| Servidor | `Servidor-Web_G6` (subred pública, IP elástica) |
| Imagen | `wordpress:latest` (Apache + PHP) |
| Contenedor | `wordpress-g6` |
| Puerto | `80/tcp` |
| Base de datos | `wordpress_surant` en `10.6.2.10:3306` |
| Usuario de BD | `wp_user` |
| Archivos de WordPress | Volumen Docker `wordpress_data` → `/var/www/html` |
| Reinicio | `unless-stopped` |
| Acceso | `http://<IP_ELASTICA_DEL_SERVIDOR_WEB>/` |

```mermaid
flowchart LR
    U["👥 Navegador"] -- "HTTP 80<br/>SG-Web-G6" --> WEB["Servidor web<br/>IP elástica"]
    subgraph WEBSRV["Servidor web"]
        WP["wordpress-g6<br/>Apache + PHP"]
        V[("wordpress_data<br/>temas, plugins, subidas")]
    end
    WEB --> WP
    WP --- V
    WP -- "TCP 3306<br/>SG-Interno-G6" --> DB["mariadb-g6<br/>10.6.2.10"]
```

WordPress está separado en dos máquinas: los **archivos** (código, temas, plugins e imágenes subidas) en el servidor web y el **contenido** (entradas, páginas, usuarios, ajustes) en MariaDB, en la subred privada. Si alguien comprometiera el servidor web, la base de datos sigue sin ser accesible desde Internet.

---

## Archivos

| Archivo | Para qué |
|---|---|
| [`docker-compose.yml`](docker-compose.yml) | Define el contenedor, el puerto, el volumen y la conexión a la BD |
| [`.env.example`](.env.example) | Plantilla de los datos de conexión. Se copia a `.env` en el servidor |
| `.env` | Datos reales. Solo existe en el servidor y **no se sube a Git** |

---

## Configuración

### `docker-compose.yml`

- **`image: wordpress:latest`**: imagen oficial con Apache y PHP ya configurados.
- **`ports: "80:80"`**: publica la web en el puerto 80 del servidor, que `SG-Web-G6` tiene abierto a todo Internet.
- **Variables `WORDPRESS_DB_*`**: la imagen las usa para generar `wp-config.php` automáticamente. Si no hay `.env`, el compose tiene valores por defecto que apuntan a `10.6.2.10:3306`.
- **Volumen `wordpress_data`**: guarda `/var/www/html` para no perder temas, plugins e imágenes al recrear el contenedor.

### `.env`

| Variable | Valor en el ejemplo | Debe coincidir con (MariaDB) |
|---|---|---|
| `WORDPRESS_DB_HOST` | `10.6.2.10:3306` | IP fija del servidor interno |
| `WORDPRESS_DB_NAME` | `wordpress_surant` | `MARIADB_DATABASE` |
| `WORDPRESS_DB_USER` | `wp_user` | `MARIADB_USER` |
| `WORDPRESS_DB_PASSWORD` | *(ver `.env.example`)* | `MARIADB_PASSWORD` |

Se usa la IP `10.6.2.10` y no `db.surant.local` porque los servidores todavía no usan nuestro DNS por defecto (ver [DNS · Pendiente](../dns/README.md#pendiente)). Como la IP del interno es fija, funciona igual.

> [!WARNING]
> La contraseña de `.env.example` y la del `docker-compose.yml` son de ejemplo y están en el repositorio. Hay que cambiarla en los `.env` de **los dos** servidores (WordPress y MariaDB) a la vez.

---

## Despliegue

**Antes** tiene que estar funcionando MariaDB en el servidor interno. El orden lo respeta [`../docker/deploy_servicios.sh`](../docker/README.md#uso), que despliega primero el interno y espera al healthcheck de MariaDB.

Automático, solo WordPress:

```bash
./SERVICIOS/docker/desplegar-web.sh surant-web
```

A mano, en el servidor web:

```bash
cd ~/servicios/wordpress
cp .env.example .env
sudo docker compose up -d
sudo docker compose ps
```

---

## Instalación desde el navegador

La primera vez, al abrir `http://<IP_ELASTICA_DEL_SERVIDOR_WEB>/` aparece el asistente de WordPress:

1. Elegir el idioma (Español).
2. Rellenar el título del sitio (`Surant`), el usuario administrador, su contraseña y el correo.
3. **Instalar WordPress** y entrar en `/wp-admin`.

No pide los datos de la base de datos porque ya los tiene por las variables de entorno.

En este paso WordPress guarda la **URL del sitio** (`siteurl` y `home`) en la base de datos con la IP elástica. Por eso el servidor web tiene IP elástica: si la IP cambiara, la web redirigiría a una dirección que ya no existe.

---

## Comprobaciones

### 1. El contenedor está en marcha

```bash
ssh surant-web
sudo docker ps --filter name=wordpress-g6      # Up ... 0.0.0.0:80->80/tcp
```

### 2. Llega a la base de datos

```bash
nc -zv 10.6.2.10 3306                          # succeeded
sudo docker compose -f ~/servicios/wordpress/docker-compose.yml logs | grep -i error
```

Si la conexión a MariaDB falla, en el navegador sale *"Error establishing a database connection"*.

### 3. La web responde

Desde el propio servidor:

```bash
curl -I http://localhost      # HTTP/1.1 302 Found → /wp-admin/install.php (antes de instalar)
                              # HTTP/1.1 200 OK (después de instalar)
```

Desde nuestro PC, abriendo `http://<IP_ELASTICA_DEL_SERVIDOR_WEB>/` en el navegador.

### 4. Las tablas se han creado en MariaDB

Después de la instalación:

```bash
ssh surant-interno
sudo docker exec -it mariadb-g6 mariadb -u wp_user -p wordpress_surant -e "SHOW TABLES;"
```

Deben aparecer las tablas `wp_posts`, `wp_users`, `wp_options`, etc.

---

## Problemas frecuentes

| Síntoma | Causa | Solución |
|---|---|---|
| *Error establishing a database connection* | MariaDB parada, contraseña distinta en los dos `.env` o SG sin el 3306 | Comprobar `mariadb-g6` (healthy), igualar credenciales y `nc -zv 10.6.2.10 3306` |
| La web redirige a otra IP | Cambió la IP elástica (por ejemplo, tras redesplegar con Terraform) | Cambiar `siteurl` y `home` en `wp_options`, o reinstalar |
| La web no carga desde fuera | El contenedor no está en marcha o falta la regla 80 en `SG-Web-G6` | `sudo docker ps` y revisar el grupo de seguridad |
| `https://` no funciona | Solo está publicado el puerto 80 | Se añade en el Sprint 3 |

Para cambiar la URL tras un cambio de IP:

```bash
ssh surant-interno
sudo docker exec -it mariadb-g6 mariadb -u wp_user -p wordpress_surant -e \
  "UPDATE wp_options SET option_value='http://<NUEVA_IP>' WHERE option_name IN ('siteurl','home');"
```

---

## Pendiente para el Sprint 3

- **HTTPS**: el puerto 443 ya está abierto en `SG-Web-G6`, pero el contenedor solo publica el 80. Se pondrá un proxy inverso con certificado delante de WordPress.
- Usar el nombre `db.surant.local` en vez de la IP cuando los servidores resuelvan con nuestro DNS.
