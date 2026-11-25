# 🎤 Guía de la exposición · Infraestructura y servicios

> **Duración:** 10 minutos · **Ponentes:** 4 · **Contenido:** toda la infraestructura en AWS y todos los servicios Docker

Esta guía reparte la exposición entre los cuatro, con lo que tiene que decir cada uno, qué enseñar en pantalla y cómo pasar el turno al siguiente. Al final hay respuestas preparadas para las preguntas más probables.

## Índice

1. [Reparto y tiempos](#reparto-y-tiempos)
2. [El hilo conductor](#el-hilo-conductor)
3. [Bloque 1 · Joel · Surant y arquitectura general](#bloque-1--joel--surant-y-arquitectura-general-000--200)
4. [Bloque 2 · Mauri · Red, NAT y Terraform](#bloque-2--mauri--red-nat-y-terraform-200--430)
5. [Bloque 3 · Carlos · Servidor web, acceso y WordPress](#bloque-3--carlos--servidor-web-acceso-y-wordpress-430--700)
6. [Bloque 4 · Daniel · Servidor interno, MariaDB, DNS y cierre](#bloque-4--daniel--servidor-interno-mariadb-dns-y-cierre-700--1000)
7. [Demo en directo (opcional)](#demo-en-directo-opcional)
8. [Preguntas probables](#preguntas-probables)
9. [Checklist antes de exponer](#checklist-antes-de-exponer)
10. [Errores que no hay que cometer](#errores-que-no-hay-que-cometer)

---

## Reparto y tiempos

| # | Ponente | Tiempo | Bloque | Documentación de apoyo |
|---|---|---|---|---|
| 1 | 🟪 **Joel** | 0:00 – 2:00 | Qué es Surant y la arquitectura DMZ completa | [README](README.md), [EMPRESA](EMPRESA/README.md) |
| 2 | 🟧 **Mauri** | 2:00 – 4:30 | VPC, subredes, rutas, instancia NAT y Terraform | [vpc](INFRAESTRUCTURA/vpc/README.md), [terraform](INFRAESTRUCTURA/terraform/README.md) |
| 3 | 🟦 **Carlos** | 4:30 – 7:00 | Servidor web, IP elástica, bastion/SSH, Docker y WordPress | [servidor-web](INFRAESTRUCTURA/ec2/servidor-web.md), [docker](SERVICIOS/docker/README.md), [wordpress](SERVICIOS/wordpress/README.md) |
| 4 | 🟩 **Daniel** | 7:00 – 10:00 | Servidor interno, seguridad, MariaDB, DNS, pruebas y cierre | [servidor-interno](INFRAESTRUCTURA/ec2/servidor-interno.md), [mariadb](SERVICIOS/mariadb/README.md), [dns](SERVICIOS/dns/README.md) |

Daniel tiene 30 segundos más porque cierra la exposición. Cada bloque incluye ~10 s de transición.

> **Regla de oro:** si alguien se pasa de tiempo, el siguiente **recorta sus "extras"**, nunca el cierre. Los apartados marcados con *(si da tiempo)* son los primeros en caer.

---

## El hilo conductor

Toda la exposición sigue **el camino de una petición**, de fuera hacia dentro:

```mermaid
flowchart LR
    U["👥 Cliente<br/>en Internet"] -->|"① Joel<br/>visión global"| IGW["IGW-G6"]
    IGW -->|"② Mauri<br/>red y rutas"| WEB["Servidor web<br/>WordPress"]
    WEB -->|"③ Carlos<br/>web y acceso"| INT["Servidor interno<br/>MariaDB + DNS"]
    INT -->|"④ Daniel<br/>datos y seguridad"| NAT["NAT-G6<br/>salida a Internet"]
```

Frase para tener en la cabeza todos: ***"Lo público, delante; lo importante, escondido."***

Diagrama que se proyecta en el bloque 1 y se vuelve a enseñar en el 4 para cerrar:

```mermaid
flowchart TB
    Internet((Internet))
    subgraph VPC["VPC_Grupo-6_SURANT · 10.6.0.0/16 · us-east-1"]
        IGW[IGW-G6]
        subgraph PUB["Subred-Publica-G6 · 10.6.1.0/24"]
            WEB["Servidor-Web_G6<br/>EIP · SG-Web-G6<br/>🐳 WordPress"]
            NAT["NAT-G6<br/>instancia t3.nano"]
        end
        subgraph PRIV["Subred-Privada-G6 · 10.6.2.0/24"]
            INT["Servidor-Interno_G6 · 10.6.2.10<br/>SG-Interno-G6<br/>🐳 MariaDB · 🐳 BIND9"]
        end
    end
    Internet <-->|"80 / 443 / 22"| IGW
    IGW <--> WEB
    WEB -->|"22 · 3306 · 53"| INT
    INT -->|"0.0.0.0/0"| NAT
    NAT --> IGW
```

---

## Bloque 1 · Joel · Surant y arquitectura general (0:00 – 2:00)

**Objetivo:** que en 2 minutos se entienda **qué es Surant** y **cómo es la arquitectura entera**, para que los demás solo tengan que entrar en detalle.

### Qué decir

1. **Presentación (20 s)**
   > "Somos el grupo 6 y nuestra empresa es **Surant**, una consultoría que prepara a las pymes valencianas para seguir trabajando después de un desastre natural, como la DANA de 2024. Nuestro lema: *si se inunda tu negocio, tus datos siguen a flote*."

2. **Qué necesitábamos montar (20 s)**
   > "Para la empresa necesitamos una web pública, el portal de clientes y la tienda, y por detrás una base de datos y un DNS interno. Todo lo hemos montado en **AWS**, en el Learner Lab."

3. **La arquitectura DMZ (60 s)** — con el diagrama general proyectado
   - Una **VPC propia**, `10.6.0.0/16`: el 6 es nuestro número de grupo.
   - Dos subredes:
     - **Pública** `10.6.1.0/24`: lo que tiene que verse desde Internet, es decir, el **servidor web** y la **NAT**.
     - **Privada** `10.6.2.0/24`: lo que hay que proteger, el **servidor interno** con la base de datos y el DNS. **No tiene IP pública.**
   - > "La idea es: lo público, delante; lo importante, escondido. Si atacan la web, la base de datos sigue sin ser accesible desde Internet."

4. **Qué hay en cada servidor (10 s)**

   | Servidor | Dónde | Servicios Docker |
   |---|---|---|
   | Servidor web | Subred pública | WordPress |
   | Servidor interno | Subred privada (`10.6.2.10`) | MariaDB y BIND9 |

### Pase de turno

> "Esto es el mapa. Ahora **Mauri** os explica cómo construimos la red por dentro y cómo conseguimos que una subred sea pública y la otra privada."

---

## Bloque 2 · Mauri · Red, NAT y Terraform (2:00 – 4:30)

**Objetivo:** explicar **qué hace que la red funcione** y que la podemos **recrear con un comando**.

### Qué decir

1. **VPC y subredes (20 s)**
   > "Creamos la VPC y las dos subredes a mano, con la opción *Solo la VPC*, para entender cada pieza. Recién creadas, las dos subredes son iguales: lo que hace pública a una y privada a la otra son **las tablas de rutas**."

2. **Tablas de rutas (40 s)** — enseñar [`04-rt-publica-rutas.png`](INFRAESTRUCTURA/vpc/img/04-rt-publica-rutas.png) y [`18-rt-privada.png`](INFRAESTRUCTURA/vpc/img/18-rt-privada.png)

   | Tabla | Ruta por defecto `0.0.0.0/0` | Resultado |
   |---|---|---|
   | `RT-Publica-G6` | → `IGW-G6` (Internet Gateway) | Entra y sale tráfico de Internet |
   | `RT-Privada-G6` | → `NAT-G6` | **Solo puede salir**; nadie de fuera puede iniciar una conexión |

3. **La instancia NAT (50 s)** — enseñar [`14-nat-masquerade.png`](INFRAESTRUCTURA/vpc/img/14-nat-masquerade.png)
   > "El servidor interno necesita Internet para actualizarse y descargar Docker, pero no queremos que tenga IP pública. Para eso está la NAT."

   En vez de un NAT Gateway usamos **una instancia EC2 `t3.nano`**, configurada a mano en tres pasos:
   1. Desactivar la **comprobación de origen/destino**, porque si no AWS descarta el tráfico que no va dirigido a ella.
   2. Activar `ip_forward`, para que haga de router.
   3. Una regla **iptables MASQUERADE**, guardada con `iptables-persistent` para que sobreviva a los reinicios del laboratorio.

   > "¿Por qué una instancia y no un NAT Gateway? **Por coste**: el NAT Gateway cobra por hora y por GB. A cambio, la instancia la mantenemos nosotros y, si se cae, el interno se queda sin Internet. En producción usaríamos el NAT Gateway."

4. **Terraform (40 s)** — enseñar la estructura de [`INFRAESTRUCTURA/terraform/`](INFRAESTRUCTURA/terraform/README.md)
   > "El Learner Lab se reinicia y a veces se borra. Por eso, después de hacerlo todo a mano, lo pasamos a **Terraform**: **30 recursos** con un solo comando."

   - Un archivo por parte: `vpc.tf`, `nat.tf`, `security_groups.tf`, `ec2.tf`.
   - La configuración de la NAT (ip_forward, MASQUERADE) se hace sola con `user_data` en el primer arranque.
   - `iniciar.ps1` / `iniciar.sh`: instalan Terraform, piden las credenciales del lab, detectan nuestra IP para el SSH y despliegan.

### Pase de turno

> "Ya tenemos la red. Ahora **Carlos** os cuenta el primer servidor, el que da la cara a Internet."

---

## Bloque 3 · Carlos · Servidor web, acceso y WordPress (4:30 – 7:00)

**Objetivo:** explicar el **servidor web**, **cómo entramos a los servidores** y cómo se despliega **WordPress con Docker**.

### Qué decir

1. **El servidor web (30 s)**
   - Ubuntu Server 24.04, `t3.micro`, 20 GiB, en la subred pública.
   - Grupo de seguridad `SG-Web-G6` — enseñar [`web-01-sg.png`](INFRAESTRUCTURA/ec2/img/web-01-sg.png):

     | Puerto | Origen |
     |---|---|
     | 80 / 443 | Todo Internet (es una web pública) |
     | 22 (SSH) | **Solo la IP del instituto** |

2. **IP elástica (20 s)**
   > "Le pusimos una **IP elástica** porque la IP pública normal cambia cada vez que se para el laboratorio, y **WordPress guarda su dirección** al instalarse: si cambia, la web deja de funcionar."

3. **Bastion y SSH (50 s)** — enseñar [`interno-06-ssh-proxyjump.png`](INFRAESTRUCTURA/ec2/img/interno-06-ssh-proxyjump.png)
   > "El servidor interno no tiene IP pública, así que no podemos conectarnos directamente. El servidor web hace de **bastion**: entramos a él y desde él saltamos al interno."

   ```
   Nuestro PC ──SSH──▶ Servidor web (IP elástica) ──SSH──▶ Servidor interno (10.6.2.10)
   ```

   - Con **`ProxyJump`** en `~/.ssh/config` basta con `ssh surant-interno`.
   - **La clave `.pem` nunca sale de nuestro PC**: si alguien entrara en el servidor web, no encontraría la clave del interno.
   - Los alias se crean solos con un script, igual en Windows y en Linux.

4. **Docker (30 s)**
   > "Todos los servicios van en **contenedores Docker**, y los desplegamos **desde nuestro PC con un solo script**, sin entrar a mano en los servidores."

   ```bash
   ./SERVICIOS/docker/deploy_servicios.sh
   ```

   Instala Docker desde el repositorio oficial en los dos servidores, copia los `docker-compose.yml` y levanta los contenedores: primero el interno (y espera a que MariaDB esté lista), luego el web.

5. **WordPress (20 s)**
   - Contenedor `wordpress-g6`, puerto 80.
   - Los **archivos** (temas, plugins, imágenes) en un volumen del servidor web; el **contenido** (páginas, usuarios) en MariaDB, en el servidor interno.
   - Se conecta a `10.6.2.10:3306` con un usuario propio, `wp_user`, no con `root`.

### Pase de turno

> "WordPress guarda todo en una base de datos que está escondida. **Daniel** os explica cómo la protegemos y qué más hay en ese servidor."

---

## Bloque 4 · Daniel · Servidor interno, MariaDB, DNS y cierre (7:00 – 10:00)

**Objetivo:** explicar el **servidor interno**, **demostrar** que la seguridad funciona y **cerrar** la exposición.

### Qué decir

1. **El servidor interno (20 s)**
   - Subred privada, **sin IP pública**, IP fija `10.6.2.10` (porque es el DNS y la base de datos: todos tienen que saber siempre dónde está).

2. **El grupo de seguridad: lo más importante (40 s)** — enseñar [`interno-01-sg.png`](INFRAESTRUCTURA/ec2/img/interno-01-sg.png)

   | Puerto | Servicio | Origen |
   |---|---|---|
   | 22 | SSH | `SG-Web-G6` |
   | 3306 | MariaDB | `SG-Web-G6` |
   | 53 TCP/UDP | DNS | `SG-Web-G6` |

   > "El origen **no es una IP, es el grupo de seguridad del servidor web**. Si el web cambia de IP, sigue funcionando; y **ninguna otra máquina**, ni siquiera de nuestra propia VPC, puede conectarse."

3. **Las pruebas (40 s)** — enseñar [`interno-10-nc-web.png`](INFRAESTRUCTURA/ec2/img/interno-10-nc-web.png), [`interno-11-nc-nat.png`](INFRAESTRUCTURA/ec2/img/interno-11-nc-nat.png) y [`interno-07-curl-nat.png`](INFRAESTRUCTURA/ec2/img/interno-07-curl-nat.png)

   | Prueba | Resultado | Qué demuestra |
   |---|---|---|
   | `nc -zv 10.6.2.10 22` desde el **web** | ✅ `succeeded` | El web puede entrar |
   | `nc -zv 10.6.2.10 22` desde la **NAT** | ❌ `timed out` | Nadie más puede, aunque esté en la VPC |
   | `curl ifconfig.me` desde el **interno** | IP de la **NAT** | Sale a Internet por la NAT sin tener IP pública |

4. **MariaDB (30 s)**
   - Contenedor `mariadb-g6` (MariaDB 11), base de datos `wordpress_surant` y usuario `wp_user` que solo tiene permisos sobre ella.
   - Datos en un **volumen Docker**: no se pierden al reiniciar o actualizar el contenedor.
   - **Healthcheck**: Docker comprueba cada 10 s que la base de datos responde, y el script de despliegue espera a que esté *healthy* antes de arrancar WordPress.

5. **DNS con BIND9 (30 s)**
   - Contenedor `dns-g6`, dominio interno **`surant.local`**, con zona directa y zona inversa.
   - `db.surant.local`, `ns.surant.local` → `10.6.2.10`; lo que no es nuestro se reenvía a `8.8.8.8` / `1.1.1.1`.
   - Solo responde a consultas de la VPC.
   - Problema que resolvimos: Ubuntu ya ocupa el puerto 53 con `systemd-resolved`; el script de despliegue lo libera automáticamente.

   ```bash
   dig @10.6.2.10 db.surant.local +short    # 10.6.2.10
   ```

6. **Cierre (20 s)** — volver a proyectar el diagrama general
   > "En resumen: una red con DMZ, la base de datos escondida y protegida por grupos de seguridad, tres servicios en Docker y todo reproducible con Terraform y scripts. En el **Sprint 3** añadiremos **HTTPS con un proxy inverso**. Muchas gracias, ¿alguna pregunta?"

---

## Demo en directo (opcional)

Solo si el laboratorio está encendido y comprobado (ver [checklist](#checklist-antes-de-exponer)). **Si algo falla, no se arregla en directo: se pasa a la captura** y se sigue.

| Momento | Quién | Comando | Resultado esperado | Captura de respaldo |
|---|---|---|---|---|
| Bloque 3 | Carlos | `ssh surant-interno hostname` | `servidor-interno-g6` | [interno-06](INFRAESTRUCTURA/ec2/img/interno-06-ssh-proxyjump.png) |
| Bloque 3 | Carlos | Abrir `http://<IP_ELASTICA>/` en el navegador | Web de WordPress | — |
| Bloque 4 | Daniel | `ssh surant-web 'nc -zv 10.6.2.10 3306'` | `succeeded` | [interno-10](INFRAESTRUCTURA/ec2/img/interno-10-nc-web.png) |
| Bloque 4 | Daniel | `ssh surant-web 'dig @10.6.2.10 db.surant.local +short'` | `10.6.2.10` | — |
| Bloque 4 | Daniel | `ssh surant-interno 'curl -s ifconfig.me'` | IP pública de la NAT | [interno-07](INFRAESTRUCTURA/ec2/img/interno-07-curl-nat.png) |

Tener los comandos **ya escritos** en un terminal (con el historial) para no teclear delante de todos.

---

## Preguntas probables

Responde quien llevó esa parte; si no sabe, la coge quien la tenga más fresca.

| Pregunta | Quién | Respuesta corta |
|---|---|---|
| ¿Por qué una instancia NAT y no un NAT Gateway? | Mauri | Por coste. A cambio, la mantenemos nosotros y es un único punto de fallo. En producción, NAT Gateway. |
| ¿Qué pasa si la NAT se apaga? | Mauri | La ruta privada queda en *Blackhole*: el interno pierde Internet, pero **sigue funcionando** para el web (la ruta local no depende de la NAT). |
| ¿Por qué no se usa la NAT como bastion? | Carlos | La NAT es para **salir**; el bastion para **entrar**. El enunciado pide que el interno solo acepte tráfico del servidor web. En un entorno real pondríamos un bastion dedicado. |
| ¿Por qué el origen del SG es un grupo y no una IP? | Daniel | Si la IP del web cambia, la regla sigue valiendo, y ninguna otra máquina de la VPC puede entrar (lo demostramos desde la NAT). |
| ¿Para qué la IP elástica? | Carlos | La IP pública cambia al parar el lab y WordPress guarda su URL en la base de datos. |
| ¿Dónde está la clave `.pem`? ¿La habéis copiado al servidor web? | Carlos | No. Con `ProxyJump` se queda en nuestro PC. |
| ¿Los datos se pierden si se reinicia el contenedor? | Daniel | No, están en volúmenes Docker. Sí se pierden si se destruye el servidor (por eso hay snapshots y `mariadb-dump`). |
| ¿Por qué `.local`? | Daniel | Es un dominio que nunca existirá en Internet, así que no choca con ningún dominio real. |
| ¿Por qué Docker y no instalarlo directamente? | Carlos | Cada servicio aislado, se despliega igual en cualquier servidor con un `docker compose up -d`, y se actualiza cambiando la imagen. |
| ¿Por qué Terraform si ya estaba hecho a mano? | Mauri | El Learner Lab se borra/reinicia. Con Terraform recreamos los 30 recursos en minutos y sin errores humanos. |
| ¿Hay HTTPS? | Daniel | Aún no: el 443 ya está abierto en el SG, y en el Sprint 3 ponemos un proxy inverso con certificado. |
| ¿Qué región usáis? | Joel | `us-east-1`, la del Learner Lab. |
| ¿Por qué el SSH solo desde el instituto? | Carlos | Es la puerta de administración. Limitarla a una IP evita ataques de fuerza bruta desde Internet. |

---

## Checklist antes de exponer

**El día anterior**
- [ ] Ensayo completo con cronómetro: tiene que salir en **9:30** como mucho.
- [ ] Cada uno tiene abiertas sus capturas en el orden en que las va a enseñar.
- [ ] Diagrama general preparado en grande (diapositiva o el README en GitHub).

**15 minutos antes**
- [ ] Arrancar el **Learner Lab** y esperar a que las tres instancias estén *running* (NAT, web, interno).
- [ ] `ssh surant-web hostname` y `ssh surant-interno hostname` funcionan.
- [ ] Si estamos fuera del instituto: la regla SSH de `SG-Web-G6` tiene nuestra IP actual.
- [ ] `ssh surant-interno 'sudo docker ps'` → `mariadb-g6 (healthy)` y `dns-g6` en marcha.
- [ ] La web abre en el navegador con la IP elástica.
- [ ] **No** ejecutar `iniciar.ps1` / `iniciar.sh` antes de exponer: destruyen y recrean toda la infraestructura (y se pierden los datos de WordPress).

---

## Errores que no hay que cometer

El [README principal](README.md) todavía tiene datos de la planificación inicial que **no coinciden** con lo que montamos. En la exposición hay que decir lo que hay de verdad:

| ❌ No decir | ✅ Lo correcto |
|---|---|
| "Usamos un NAT Gateway" | Usamos una **instancia NAT** (`t3.nano`) |
| "Entramos al interno con SSM Session Manager" | Entramos por **SSH a través del servidor web (bastion)** con `ProxyJump` |
| "Región `eu-south-2` (España)" | Región **`us-east-1`** (Learner Lab) |
| "El servidor web es la `10.6.1.10`" | Su IP privada la asigna AWS; lo fijo es su **IP elástica** |
| "Los nombres son `surant-vpc`, `surant-igw`..." | Los nombres reales son `VPC_Grupo-6_SURANT`, `IGW-G6`, `NAT-G6`, `SG-Web-G6`... |
| "La IP de la NAT es siempre la misma" | Cambia en cada arranque del lab (no tiene IP elástica, y no le hace falta) |

**Otros consejos**
- Hablar **al público**, no a la pantalla.
- No leer las tablas enteras: señalar **la fila importante**.
- Si una demo falla: *"Os lo enseño en la captura"* y seguir. **Nunca** depurar en directo.
- Cada uno termina con la frase de **pase de turno**: así no hay silencios.
