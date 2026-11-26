# 🎤 Guía de la exposición · Infraestructura y servicios

> **Duración:** 10 minutos · **Ponentes:** 4 · **Contenido:** toda la infraestructura en AWS y todos los servicios Docker

Esta guía reparte la exposición entre los cuatro: qué tiene que decir cada uno, qué enseñar en pantalla y cómo pasar el turno al siguiente. Al final hay respuestas preparadas para las preguntas más probables.

## Índice

1. [Reparto y tiempos](#reparto-y-tiempos)
2. [El hilo conductor](#el-hilo-conductor)
3. [Bloque 1 · Mauri · VPC y servidores EC2](#bloque-1--mauri--vpc-y-servidores-ec2-000--330)
4. [Bloque 2 · Joel · Acceso SSH y Terraform](#bloque-2--joel--acceso-ssh-y-terraform-330--530)
5. [Bloque 3 · Daniel · Docker y despliegue automatizado](#bloque-3--daniel--docker-y-despliegue-automatizado-530--730)
6. [Bloque 4 · Carlos · WordPress, MariaDB, DNS y cierre](#bloque-4--carlos--wordpress-mariadb-dns-y-cierre-730--1000)
7. [Demo en directo (opcional)](#demo-en-directo-opcional)
8. [Preguntas probables](#preguntas-probables)
9. [Checklist antes de exponer](#checklist-antes-de-exponer)
10. [Errores que no hay que cometer](#errores-que-no-hay-que-cometer)

---

## Reparto y tiempos

| # | Ponente | Tiempo | Bloque | Documentación de apoyo |
|---|---|---|---|---|
| 1 | 🟧 **Mauri** | 0:00 – 3:30 | VPC, subredes, rutas, instancia NAT, los dos servidores EC2, grupos de seguridad e IP elástica | [vpc](../INFRAESTRUCTURA/vpc/README.md), [ec2](../INFRAESTRUCTURA/ec2/README.md) |
| 2 | 🟪 **Joel** | 3:30 – 5:30 | Acceso SSH por bastion (`ProxyJump`) y la infraestructura como código con Terraform | [ssh](../INFRAESTRUCTURA/ssh/README.md), [terraform](../INFRAESTRUCTURA/terraform/README.md) |
| 3 | 🟩 **Daniel** | 5:30 – 7:30 | Docker Engine, Docker Compose, scripts de despliegue, volúmenes y problemas resueltos | [docker](../SERVICIOS/docker/README.md), [servicios](../SERVICIOS/README.md) |
| 4 | 🟦 **Carlos** | 7:30 – 10:00 | WordPress, MariaDB y DNS (BIND9), prueba de extremo a extremo y cierre | [wordpress](../SERVICIOS/wordpress/README.md), [mariadb](../SERVICIOS/mariadb/README.md), [dns](../SERVICIOS/dns/README.md) |

Mauri tiene más tiempo porque abre la exposición y lleva dos partes (red y servidores). Carlos tiene 30 segundos más porque cierra. Cada bloque incluye ~10 s de transición.

> **Regla de oro:** si alguien se pasa de tiempo, el siguiente **recorta sus "extras"**, nunca el cierre. Los apartados marcados con *(si da tiempo)* son los primeros en caer.

---

## El hilo conductor

La exposición va **de abajo arriba**, como lo construimos: primero la red, luego los servidores, después cómo entramos y lo automatizamos, la plataforma Docker y, por último, los servicios que corren encima.

```mermaid
flowchart LR
    A["① Mauri<br/>Red (VPC + NAT)<br/>y servidores EC2"] --> B["② Joel<br/>Acceso SSH<br/>y Terraform"]
    B --> C["③ Daniel<br/>Docker y<br/>despliegue"]
    C --> D["④ Carlos<br/>WordPress · MariaDB<br/>· DNS · cierre"]
```

Frase para tener en la cabeza todos: ***"Lo público, delante; lo importante, escondido."***

Diagrama que **Mauri** proyecta al empezar y **Carlos** vuelve a enseñar para cerrar:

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

## Bloque 1 · Mauri · VPC y servidores EC2 (0:00 – 3:30)

**Objetivo:** explicar **cómo está construida la red** y **qué servidores hay y cómo están protegidos**. Es la base de todo lo demás.

### Qué decir

1. **Apertura (15 s)** — con el diagrama general proyectado
   > "Somos el grupo 6, Surant. Os vamos a enseñar toda la infraestructura que hemos montado en **AWS** y los servicios que corren encima. Yo empiezo por la red y los servidores."

2. **VPC y subredes (30 s)**
   - Una **VPC propia** en `us-east-1`, `10.6.0.0/16`: el 6 es nuestro número de grupo.
   - Creada a mano, con la opción *Solo la VPC*, para entender cada pieza.
   - Dos subredes:
     - **Pública** `10.6.1.0/24`: lo que tiene que verse desde Internet, el **servidor web** y la **NAT**.
     - **Privada** `10.6.2.0/24`: lo que hay que proteger, el **servidor interno**. **Sin IP pública.**

   > "Recién creadas, las dos subredes son iguales: lo que hace pública a una y privada a la otra son **las tablas de rutas**."

3. **Tablas de rutas (30 s)** — enseñar [`04-rt-publica-rutas.png`](../INFRAESTRUCTURA/vpc/img/04-rt-publica-rutas.png) y [`18-rt-privada.png`](../INFRAESTRUCTURA/vpc/img/18-rt-privada.png)

   | Tabla | Ruta por defecto `0.0.0.0/0` | Resultado |
   |---|---|---|
   | `RT-Publica-G6` | → `IGW-G6` (Internet Gateway) | Entra y sale tráfico de Internet |
   | `RT-Privada-G6` | → `NAT-G6` | **Solo puede salir**; nadie de fuera puede iniciar una conexión |

   Las dos tienen además `10.6.0.0/16 → local`, para que las subredes se vean entre sí.

4. **La instancia NAT (40 s)** — enseñar [`14-nat-masquerade.png`](../INFRAESTRUCTURA/vpc/img/14-nat-masquerade.png)
   > "El servidor interno necesita Internet para actualizarse y descargar Docker, pero no queremos que tenga IP pública. Para eso está la NAT."

   En vez de un NAT Gateway usamos **una instancia EC2 `t3.nano`**, configurada en tres pasos:
   1. Desactivar la **comprobación de origen/destino**: si no, AWS descarta el tráfico que no va dirigido a ella.
   2. Activar `ip_forward`, para que haga de router.
   3. Una regla **iptables MASQUERADE**, guardada con `iptables-persistent` para que sobreviva a los reinicios del laboratorio.

   > "¿Por qué una instancia? **Por coste**: el NAT Gateway cobra por hora y por GB. A cambio, la mantenemos nosotros y es un único punto de fallo. En producción usaríamos el NAT Gateway."

5. **Los dos servidores (30 s)**

   | | Servidor web | Servidor interno |
   |---|---|---|
   | Nombre | `Servidor-Web_G6` | `Servidor-Interno_G6` |
   | Sistema y tipo | Ubuntu 24.04 · `t3.micro` · 20 GiB | Ubuntu 24.04 · `t3.micro` · 20 GiB |
   | Subred | Pública | Privada |
   | IP | **IP elástica** (`EIP-Web-G6`) | `10.6.2.10` **fija**, sin IP pública |
   | Función | WordPress y **bastion** SSH | MariaDB y DNS |

   - **IP elástica** en el web: la IP pública normal cambia cada vez que se para el laboratorio, y **WordPress guarda su URL** al instalarse.
   - **IP fija** en el interno: es el DNS y la base de datos, todos tienen que saber siempre dónde está.

6. **Grupos de seguridad: lo más importante (35 s)** — enseñar [`web-01-sg.png`](../INFRAESTRUCTURA/ec2/img/web-01-sg.png) y [`interno-01-sg.png`](../INFRAESTRUCTURA/ec2/img/interno-01-sg.png)

   | Grupo | Puerto | Origen |
   |---|---|---|
   | `SG-Web-G6` | 80 / 443 | Todo Internet (es una web pública) |
   | `SG-Web-G6` | 22 (SSH) | **Solo la IP del instituto** |
   | `SG-Interno-G6` | 22 · 3306 · 53 TCP/UDP | **`SG-Web-G6`** |

   > "El origen del interno **no es una IP, es el grupo de seguridad del servidor web**. Si el web cambia de IP, sigue funcionando; y **ninguna otra máquina**, ni siquiera de nuestra propia VPC, puede conectarse."

7. **Las pruebas (30 s)** — enseñar [`interno-10-nc-web.png`](../INFRAESTRUCTURA/ec2/img/interno-10-nc-web.png), [`interno-11-nc-nat.png`](../INFRAESTRUCTURA/ec2/img/interno-11-nc-nat.png) y [`interno-07-curl-nat.png`](../INFRAESTRUCTURA/ec2/img/interno-07-curl-nat.png)

   | Prueba | Resultado | Qué demuestra |
   |---|---|---|
   | `nc -zv 10.6.2.10 22` desde el **web** | ✅ `succeeded` | El web puede entrar |
   | `nc -zv 10.6.2.10 22` desde la **NAT** | ❌ `timed out` | Nadie más puede, aunque esté en la VPC |
   | `curl ifconfig.me` desde el **interno** | IP de la **NAT** | Sale a Internet por la NAT sin tener IP pública |

### Pase de turno

> "Ya tenemos la red y los servidores. Pero si el interno no tiene IP pública, ¿cómo entramos? Y si el laboratorio se borra, ¿lo repetimos todo a mano? Os lo cuenta **Joel**."

---

## Bloque 2 · Joel · Acceso SSH y Terraform (3:30 – 5:30)

**Objetivo:** explicar **cómo administramos los servidores** sin exponer el interno y cómo **recreamos toda la infraestructura con un comando**.

### Qué decir

1. **El bastion (40 s)** — enseñar [`interno-06-ssh-proxyjump.png`](../INFRAESTRUCTURA/ec2/img/interno-06-ssh-proxyjump.png)
   > "El servidor interno no tiene IP pública, así que no podemos conectarnos directamente. El servidor web hace de **bastion**: entramos a él y desde él saltamos al interno."

   ```
   Nuestro PC ──SSH──▶ Servidor web (IP elástica) ──SSH──▶ Servidor interno (10.6.2.10)
   ```

   - Con **`ProxyJump`** en `~/.ssh/config` basta con `ssh surant-interno`: el salto es transparente.
   - **La clave `.pem` nunca sale de nuestro PC**: si alguien entrara en el servidor web, no encontraría la clave del interno.

2. **Alias automáticos (20 s)** — enseñar [`interno-04-ssh-config.png`](../INFRAESTRUCTURA/ec2/img/interno-04-ssh-config.png)
   - [`configure-ssh.sh`](../INFRAESTRUCTURA/ssh/configure-ssh.sh) crea los alias `surant-web` y `surant-interno` a partir de la clave y las dos IP (tiene `--dry-run` para ver qué va a escribir).
   - En Windows lo hace `iniciar.ps1`. El acceso **no depende de Terraform**: funciona igual con la infraestructura hecha a mano.

3. **Por qué Terraform (15 s)**
   > "El Learner Lab se reinicia y a veces se borra. Después de hacerlo todo a mano para entenderlo, lo pasamos a **Terraform**: **30 recursos** con un solo comando."

4. **Cómo está organizado (30 s)** — enseñar la carpeta [`INFRAESTRUCTURA/terraform/`](../INFRAESTRUCTURA/terraform/README.md)

   | Archivo | Qué crea |
   |---|---|
   | `vpc.tf` | VPC, subredes, IGW, tablas de rutas |
   | `nat.tf` | Instancia NAT, con `ip_forward` y MASQUERADE por `user_data` en el primer arranque |
   | `security_groups.tf` | Los tres grupos y sus 12 reglas |
   | `ec2.tf` | Servidor web, servidor interno e IP elástica |
   | `variables.tf` / `outputs.tf` | Parámetros (IP del SSH, tipos de instancia...) y datos de salida (IP elástica, IP del interno) |

5. **Los scripts `iniciar` (15 s)**
   - `iniciar.ps1` (Windows) e `iniciar.sh` (Linux): instalan Terraform si falta, piden las credenciales del lab, **detectan nuestra IP pública** para la regla SSH y despliegan.

6. **Secretos fuera de Git (*si da tiempo*, 10 s)**
   - `*.tfvars`, `*.tfstate`, `.pem` y `.env` están en el `.gitignore`. En el repositorio solo va `terraform.tfvars.example`.

### Pase de turno

> "Ya tenemos los servidores y podemos entrar en ellos. Ahora hay que meterles servicios, y para eso usamos Docker. Os lo explica **Daniel**."

---

## Bloque 3 · Daniel · Docker y despliegue automatizado (5:30 – 7:30)

**Objetivo:** explicar **por qué Docker**, **cómo desplegamos todos los servicios desde nuestro PC con un solo script** y qué problemas resolvimos.

### Qué decir

1. **Por qué Docker (20 s)**
   > "Todos los servicios van en **contenedores**: cada uno aislado, con su versión, y se despliega igual en cualquier servidor con un `docker compose up -d`. Si hay que actualizar, se cambia la imagen."

   | Servidor | Contenedores |
   |---|---|
   | Servidor web | `wordpress-g6` (puerto 80) |
   | Servidor interno | `mariadb-g6` (3306) y `dns-g6` (53 TCP/UDP) |

2. **Un solo comando (30 s)** — enseñar [`cap2.png`](../SERVICIOS/docker/img/cap2.png)
   > "No entramos a mano en ningún servidor: lo desplegamos todo **desde nuestro PC, por SSH**, usando los alias que acaba de enseñar Joel."

   ```bash
   ./SERVICIOS/docker/deploy_servicios.sh
   ```

   | Script | Qué hace |
   |---|---|
   | `deploy_servicios.sh` | Comprueba el SSH a los dos servidores y, si falla alguno, **se para antes de tocar nada** |
   | `instalar-docker.sh` | Instala Docker Engine y Compose en los dos |
   | `desplegar-interno.sh` | Copia MariaDB y DNS y levanta los contenedores |
   | `desplegar-web.sh` | Copia WordPress y levanta el contenedor |

3. **La instalación (20 s)**
   - Desde el **repositorio oficial de Docker**, no el paquete `docker.io` de Ubuntu: versiones más recientes y el plugin `docker compose` v2.
   - **Se puede ejecutar varias veces**: si Docker ya está, no reinstala nada.
   - `systemctl enable docker` y `restart: unless-stopped` en todos los contenedores: **arrancan solos** cuando se enciende el laboratorio.

4. **El orden importa (20 s)**
   > "Primero el **interno** y luego el **web**. El script espera hasta 150 segundos a que el *healthcheck* de MariaDB diga que está lista; si no, WordPress arrancaría sin base de datos."

5. **Los datos no viven en el contenedor (15 s)**
   - Volúmenes Docker `mariadb_data` y `wordpress_data`: se pueden borrar y recrear los contenedores sin perder nada.
   - La configuración real va en un `.env` en cada servidor, que **no se sube a Git** y el script **no sobrescribe** si ya existe.

6. **El problema del puerto 53 (20 s)** — enseñar [`cap7.png`](../SERVICIOS/docker/img/cap7.png)
   > "Ubuntu trae `systemd-resolved` escuchando en el puerto 53, así que BIND9 no podía arrancar. El script lo detecta, desactiva ese listener y deja el servidor resolviendo nombres igual."

7. **Comprobación (15 s)** — enseñar [`cap5.png`](../SERVICIOS/docker/img/cap5.png) y [`cap6.png`](../SERVICIOS/docker/img/cap6.png)

   ```bash
   ssh surant-interno 'sudo docker ps'   # mariadb-g6 (healthy) y dns-g6
   ssh surant-web     'sudo docker ps'   # wordpress-g6
   ```

### Pase de turno

> "Los tres contenedores están en marcha. **Carlos** os enseña qué hace cada servicio y cómo trabajan juntos."

---

## Bloque 4 · Carlos · WordPress, MariaDB, DNS y cierre (7:30 – 10:00)

**Objetivo:** explicar **los tres servicios**, **demostrar** que funcionan juntos y **cerrar** la exposición.

### Qué decir

1. **WordPress (35 s)**
   - Contenedor `wordpress-g6` en el servidor web, puerto 80: la web de Surant, el portal de clientes y la tienda.
   - Los **archivos** (temas, plugins, imágenes) en el volumen del servidor web; el **contenido** (páginas, usuarios, pedidos) en MariaDB, en el servidor interno.
   - Se conecta a `10.6.2.10:3306` con su propio usuario, `wp_user`, **no con `root`**.

2. **MariaDB (40 s)**
   - Contenedor `mariadb-g6` (MariaDB 11) en el servidor interno, base de datos `wordpress_surant`.
   - `wp_user` solo tiene permisos sobre esa base de datos.
   - **Tres capas de protección**: subred privada sin IP pública, `SG-Interno-G6` que solo deja entrar al web, y un usuario con permisos mínimos.
   - **Healthcheck**: Docker comprueba cada 10 s que responde.
   - **Copias**: volcado lógico con `mariadb-dump`, además de las snapshots EBS del servidor.

3. **DNS con BIND9 (40 s)**
   - Contenedor `dns-g6`, dominio interno **`surant.local`**, con zona directa y zona inversa (`2.6.10.in-addr.arpa`).
   - `db.surant.local` y `ns.surant.local` → `10.6.2.10`; lo que no es nuestro se reenvía a `8.8.8.8` / `1.1.1.1`.
   - Solo responde a la VPC, y en la práctica solo al web por el grupo de seguridad.

   ```bash
   dig @10.6.2.10 db.surant.local +short    # 10.6.2.10
   ```

4. **Todo junto (25 s)**
   > "Cuando alguien entra en la web: la petición llega por el IGW al servidor web, WordPress consulta la base de datos en el interno por el 3306, y el interno, si necesita actualizarse, sale por la NAT. **Desde Internet, al interno no se llega nunca.**"

5. **Cierre (20 s)** — volver a proyectar el diagrama general
   > "En resumen: una red con DMZ, la base de datos escondida y protegida por grupos de seguridad, tres servicios en Docker y todo reproducible con Terraform y scripts. En el **Sprint 3** añadiremos **HTTPS con un proxy inverso**. Muchas gracias, ¿alguna pregunta?"

---

## Demo en directo (opcional)

Solo si el laboratorio está encendido y comprobado (ver [checklist](#checklist-antes-de-exponer)). **Si algo falla, no se arregla en directo: se pasa a la captura** y se sigue.

| Momento | Quién | Comando | Resultado esperado | Captura de respaldo |
|---|---|---|---|---|
| Bloque 1 | Mauri | `ssh surant-web 'nc -zv 10.6.2.10 22'` | `succeeded` | [interno-10](../INFRAESTRUCTURA/ec2/img/interno-10-nc-web.png) |
| Bloque 1 | Mauri | `ssh surant-interno 'curl -s ifconfig.me'` | IP pública de la NAT | [interno-07](../INFRAESTRUCTURA/ec2/img/interno-07-curl-nat.png) |
| Bloque 2 | Joel | `ssh surant-interno hostname` | `servidor-interno-g6` | [interno-06](../INFRAESTRUCTURA/ec2/img/interno-06-ssh-proxyjump.png) |
| Bloque 3 | Daniel | `ssh surant-interno 'sudo docker ps'` | `mariadb-g6 (healthy)` y `dns-g6` | [cap5](../SERVICIOS/docker/img/cap5.png) |
| Bloque 4 | Carlos | Abrir `http://<IP_ELASTICA>/` en el navegador | Web de WordPress | — |
| Bloque 4 | Carlos | `ssh surant-web 'dig @10.6.2.10 db.surant.local +short'` | `10.6.2.10` | — |

Tener los comandos **ya escritos** en un terminal (con el historial) para no teclear delante de todos.

---

## Preguntas probables

Responde quien llevó esa parte; si no sabe, la coge quien la tenga más fresca.

| Pregunta | Quién | Respuesta corta |
|---|---|---|
| ¿Por qué una instancia NAT y no un NAT Gateway? | Mauri | Por coste. A cambio, la mantenemos nosotros y es un único punto de fallo. En producción, NAT Gateway. |
| ¿Qué pasa si la NAT se apaga? | Mauri | La ruta privada queda en *Blackhole*: el interno pierde Internet, pero **sigue funcionando** para el web (la ruta local no depende de la NAT). |
| ¿Por qué el origen del SG es un grupo y no una IP? | Mauri | Si la IP del web cambia, la regla sigue valiendo, y ninguna otra máquina de la VPC puede entrar (lo demostramos desde la NAT). |
| ¿Para qué la IP elástica? | Mauri | La IP pública cambia al parar el lab y WordPress guarda su URL en la base de datos. |
| ¿Por qué el SSH solo desde el instituto? | Mauri | Es la puerta de administración. Limitarla a una IP evita ataques de fuerza bruta desde Internet. |
| ¿Qué región usáis? | Mauri | `us-east-1`, la del Learner Lab. |
| ¿Por qué no se usa la NAT como bastion? | Joel | La NAT es para **salir**; el bastion para **entrar**. El enunciado pide que el interno solo acepte tráfico del servidor web. En un entorno real pondríamos un bastion dedicado. |
| ¿Dónde está la clave `.pem`? ¿La habéis copiado al servidor web? | Joel | No. Con `ProxyJump` se queda en nuestro PC. |
| ¿Por qué Terraform si ya estaba hecho a mano? | Joel | El Learner Lab se borra/reinicia. Con Terraform recreamos los 30 recursos en minutos y sin errores humanos. |
| ¿Dónde guardáis las credenciales de AWS y el estado de Terraform? | Joel | En nuestro PC. `*.tfvars` y `*.tfstate` están en el `.gitignore`; en Git solo va el `.example`. |
| ¿Por qué Docker y no instalarlo directamente? | Daniel | Cada servicio aislado, se despliega igual en cualquier servidor con un `docker compose up -d`, y se actualiza cambiando la imagen. |
| ¿Por qué el repositorio oficial de Docker y no `apt install docker.io`? | Daniel | Versiones más recientes y el plugin `docker compose` v2. |
| ¿Qué pasa si ejecuto el script de despliegue dos veces? | Daniel | Nada malo: si Docker ya está no lo reinstala, el `.env` no se sobrescribe y `compose up -d` solo recrea lo que ha cambiado. |
| ¿Los datos se pierden si se reinicia el contenedor? | Daniel | No, están en volúmenes Docker. Sí se pierden si se destruye el servidor (por eso hay que hacer el `mariadb-dump` antes). |
| ¿Qué pasa al reiniciar el laboratorio? | Daniel | Docker está activado con `systemctl enable` y los contenedores tienen `restart: unless-stopped`: arrancan solos. |
| ¿Las contraseñas están en el repositorio? | Carlos | Solo las de ejemplo (`.env.example` y valores por defecto del compose), válidas para el laboratorio. Las reales van en el `.env` del servidor, que no se sube. |
| ¿Por qué WordPress no usa `root`? | Carlos | Mínimo privilegio: `wp_user` solo puede tocar `wordpress_surant`. Si comprometen WordPress, no tienen toda la base de datos. |
| ¿Por qué `.local`? | Carlos | Es un dominio que nunca existirá en Internet, así que no choca con ningún dominio real. |
| ¿Hay HTTPS? | Carlos | Aún no: el 443 ya está abierto en el SG, y en el Sprint 3 ponemos un proxy inverso con certificado. |

---

## Checklist antes de exponer

**El día anterior**
- [ ] Ensayo completo con cronómetro: tiene que salir en **9:30** como mucho.
- [ ] Cada uno tiene abiertas sus capturas en el orden en que las va a enseñar.
- [ ] Diagrama general preparado en grande (diapositiva o el README en GitHub) para Mauri y Carlos.

**15 minutos antes**
- [ ] Arrancar el **Learner Lab** y esperar a que las tres instancias estén *running* (NAT, web, interno).
- [ ] `ssh surant-web hostname` y `ssh surant-interno hostname` funcionan.
- [ ] Si estamos fuera del instituto: la regla SSH de `SG-Web-G6` tiene nuestra IP actual.
- [ ] `ssh surant-interno 'sudo docker ps'` → `mariadb-g6 (healthy)` y `dns-g6` en marcha.
- [ ] `ssh surant-web 'sudo docker ps'` → `wordpress-g6` en marcha.
- [ ] La web abre en el navegador con la IP elástica.
- [ ] **No** ejecutar `iniciar.ps1` / `iniciar.sh` antes de exponer: destruyen y recrean toda la infraestructura (y se pierden los datos de WordPress).

---

## Errores que no hay que cometer

En la planificación inicial había datos que **no coinciden** con lo que montamos. En la exposición hay que decir lo que hay de verdad:

| ❌ No decir | ✅ Lo correcto |
|---|---|
| "Usamos un NAT Gateway" | Usamos una **instancia NAT** (`t3.nano`) |
| "Entramos al interno con SSM Session Manager" | Entramos por **SSH a través del servidor web (bastion)** con `ProxyJump` |
| "Región `eu-south-2` (España)" | Región **`us-east-1`** (Learner Lab) |
| "El servidor web es la `10.6.1.10`" | Su IP privada la asigna AWS; lo fijo es su **IP elástica** |
| "Los nombres son `surant-vpc`, `surant-igw`..." | Los nombres reales son `VPC_Grupo-6_SURANT`, `IGW-G6`, `NAT-G6`, `SG-Web-G6`... (`surant-web` y `surant-interno` son solo los **alias SSH**) |
| "La IP de la NAT es siempre la misma" | Cambia en cada arranque del lab (no tiene IP elástica, y no le hace falta) |
| "Docker lo instalamos con `apt install docker.io`" | Desde el **repositorio oficial** de Docker, con un script |

**Otros consejos**
- Hablar **al público**, no a la pantalla.
- No leer las tablas enteras: señalar **la fila importante**.
- Si una demo falla: *"Os lo enseño en la captura"* y seguir. **Nunca** depurar en directo.
- Cada uno termina con la frase de **pase de turno**: así no hay silencios.
