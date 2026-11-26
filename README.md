<div align="center">

# 🌊 Surant

### *Si se inunda tu negocio, tus datos siguen a flote*

Consultoría informática de continuidad de negocio ante desastres naturales para pymes valencianas.

![Projecte Intermodular](https://img.shields.io/badge/Projecte%20Intermodular-2%C2%BA%20ASIR-0B2545?style=for-the-badge)
![CIPFP Mislata](https://img.shields.io/badge/CIPFP-Mislata-0FA3B1?style=for-the-badge)
![AWS](https://img.shields.io/badge/AWS-us--east--1-FF9900?style=for-the-badge)
![Terraform](https://img.shields.io/badge/Terraform-7B42BC?style=for-the-badge&logo=terraform&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-2496ED?style=for-the-badge&logo=docker&logoColor=white)
![WordPress](https://img.shields.io/badge/WordPress-21759B?style=for-the-badge&logo=wordpress&logoColor=white)
![MariaDB](https://img.shields.io/badge/MariaDB-003545?style=for-the-badge&logo=mariadb&logoColor=white)
![Ubuntu](https://img.shields.io/badge/Ubuntu-E95420?style=for-the-badge&logo=ubuntu&logoColor=white)

</div>

---

## 📌 Índice

- [Quiénes somos](#-quiénes-somos)
- [El problema](#-el-problema)
- [Nuestra solución](#-nuestra-solución)
- [Modelo de negocio](#-modelo-de-negocio)
- [Sostenibilidad y ODS](#-sostenibilidad-y-ods)
- [Arquitectura en AWS](#-arquitectura-en-aws)
- [Servicios Docker](#-servicios-docker)
- [Puesta en marcha](#-puesta-en-marcha)
- [Tecnologías](#-tecnologías)
- [Estructura del repositorio](#-estructura-del-repositorio)
- [Hoja de ruta por sprints](#-hoja-de-ruta-por-sprints)
- [Equipo](#-equipo)
- [Exposición](#-exposición)
- [Cómo trabajamos](#-cómo-trabajamos)
- [Seguridad del repositorio](#-seguridad-del-repositorio)

---

## 🧭 Quiénes somos

**Surant** es una consultoría informática que prepara a las pymes valencianas para seguir trabajando después de un desastre natural. Analizamos los riesgos de cada empresa, le hacemos un **plan de emergencia a medida** y lo dejamos funcionando con **escritorios virtuales**, **copias de seguridad fuera de la zona de riesgo** y un **router 4G/5G de emergencia**.

> **Nuestro propósito:** que ninguna pyme vuelva a cerrar por perder sus datos, como ocurrió tras la DANA de octubre de 2024.

📄 La idea completa, el lienzo y la validación: [`EMPRESA/README.md`](EMPRESA/README.md)

---

## 🚨 El problema

Las pymes no están preparadas para un desastre: no tienen plan de emergencia, sus datos están dentro del propio local y no tienen informático en plantilla.

| Dato | Fuente |
|---|---|
| **48.722 empresas** y **264.833 empleos** en los 68 municipios más afectados por la DANA | Cámara de Comercio de Valencia (2024) |
| **4.500 comercios dañados**, 1.800 de forma grave | Cámara de Comercio de Valencia (2024) |
| Solo el **21,2 %** de las microempresas permite teletrabajar | INE, encuesta TIC (1.er trimestre de 2025) |
| **97.348 ciberincidentes** gestionados en 2024; 31.540 afectaron a empresas | INCIBE, balance 2024 |
| El cambio climático hizo las lluvias de la DANA un **20 % más intensas** | Universidad de Valladolid y AEMET |

---

## 💡 Nuestra solución

**El núcleo: la consultoría**

- 🔎 **Diagnóstico gratuito** del riesgo del local con los mapas oficiales de zonas inundables (SNCZI y PATRICOVA).
- 📋 **Plan de Emergencia y Continuidad** a medida: volver a operar en **24-48 horas**.
- ⏱️ **Simulacro anual** para probar y actualizar el plan.

**El complemento: la tecnología que hace que el plan funcione**

- 🖥️ **Escritorios virtuales** con IsardVDI (software libre): el puesto de trabajo, fuera de la oficina.
- 💾 **Copias de seguridad 3-2-1**, con una réplica cifrada fuera de la zona de riesgo.
- 📡 **Kit de emergencia**: router 4G/5G y PC antiguos reutilizados como clientes ligeros.

---

## 💶 Modelo de negocio

| Servicio | Precio orientativo | Tipo de ingreso |
|---|---|---|
| Diagnóstico de riesgos | Gratis | Captación |
| Plan de Emergencia y Continuidad | 450-900 € | Pago único |
| Plan Continuidad (copias, simulacro y soporte) | 49 €/mes por empresa | Recurrente |
| Escritorios virtuales | 25 · 35 · 59 €/usuario/mes | Recurrente |

> *La consultoría abre la puerta; los escritorios virtuales sostienen el negocio.*

---

## 🌱 Sostenibilidad y ODS

| ODS | Meta | Cómo contribuimos |
|---|---|---|
| **13 · Acción por el clima** | 13.1 | Las pymes se preparan ante desastres climáticos con un plan y simulacros |
| **11 · Ciudades y comunidades sostenibles** | 11.5 | Menos pérdidas económicas: la empresa vuelve a facturar en 24-48 h |
| **12 · Producción y consumo responsables** | 12.5 | Reutilizamos PC antiguos como clientes ligeros (economía circular) |

---

## 🌐 Arquitectura en AWS

Arquitectura DMZ en la región **`us-east-1`** (AWS Academy Learner Lab): un servidor público que da la cara a Internet y un servidor interno escondido en una subred privada. Direccionamiento `10.X.0.0/16` con **X = 6** (nuestro número de grupo).

> *Lo público, delante; lo importante, escondido.*

```mermaid
flowchart TB
  U["👥 Clientes y equipo"]
  PC["💻 Administración<br/>(IP del instituto)"]
  subgraph VPC["VPC_Grupo-6_SURANT · 10.6.0.0/16"]
    IGW["IGW-G6<br/>Internet Gateway"]
    subgraph PUB["Subred-Publica-G6 · 10.6.1.0/24"]
      WEB["Servidor-Web_G6<br/>IP elástica · SG-Web-G6<br/>🐳 WordPress · bastion SSH"]
      NAT["NAT-G6<br/>instancia t3.nano"]
    end
    subgraph PRIV["Subred-Privada-G6 · 10.6.2.0/24"]
      INT["Servidor-Interno_G6<br/>10.6.2.10 · sin IP pública<br/>SG-Interno-G6<br/>🐳 MariaDB · 🐳 BIND9"]
    end
  end
  U -->|"HTTP 80 · HTTPS 443"| IGW
  PC -->|"SSH 22"| IGW
  IGW <--> WEB
  WEB -->|"SSH 22 · MariaDB 3306 · DNS 53"| INT
  INT -->|"actualizaciones y Docker"| NAT
  NAT --> IGW
```

### Red

| Red | Rango | Tabla de rutas | Ruta por defecto (`0.0.0.0/0`) |
|---|---|---|---|
| `VPC_Grupo-6_SURANT` | `10.6.0.0/16` | — | — |
| `Subred-Publica-G6` | `10.6.1.0/24` | `RT-Publica-G6` | → `IGW-G6` (Internet Gateway) |
| `Subred-Privada-G6` | `10.6.2.0/24` | `RT-Privada-G6` | → `NAT-G6` (instancia NAT) |

Las dos tablas tienen además la ruta `10.6.0.0/16 → local`, para que las subredes se vean entre sí.

La salida a Internet de la subred privada se hace con una **instancia NAT** (`t3.nano`, con la comprobación de origen/destino desactivada, `ip_forward` y una regla `iptables MASQUERADE`) en lugar de un NAT Gateway, por coste. En producción usaríamos el NAT Gateway.

### Servidores

| Servidor | Subred | IP privada | IP pública | Función |
|---|---|---|---|---|
| `Servidor-Web_G6` | Pública | Asignada por AWS | **IP elástica** (`EIP-Web-G6`) | WordPress (web, portal de clientes y tienda) y **bastion** SSH |
| `Servidor-Interno_G6` | Privada | `10.6.2.10` (fija) | Ninguna | MariaDB y DNS interno (BIND9) |
| `NAT-G6` | Pública | Asignada por AWS | Pública, cambia en cada arranque | Salida a Internet de la subred privada |

Los dos servidores son Ubuntu Server 24.04 LTS, `t3.micro`, con 20 GiB gp3. El web lleva IP elástica porque WordPress guarda su URL y la IP pública normal cambia cada vez que se para el laboratorio.

### Grupos de seguridad

| Grupo | Puerto | Origen |
|---|---|---|
| `SG-Web-G6` | 80, 443 | `0.0.0.0/0` (web pública) |
| `SG-Web-G6` | 22 | Solo la IP del instituto |
| `SG-Interno-G6` | 22, 3306, 53 TCP/UDP | **`SG-Web-G6`** (el grupo, no una IP) |
| `SG-NAT-G6` | Todo el tráfico | `10.6.2.0/24` (subred privada) |
| `SG-NAT-G6` | 22 | Solo la IP del instituto |

El servidor interno solo acepta conexiones del servidor web: ninguna otra máquina, ni siquiera de la propia VPC, puede llegar a él.

### Acceso

Al servidor interno se entra por **SSH a través del servidor web (bastion)** con `ProxyJump`. La clave `.pem` nunca sale de nuestro equipo. Los alias `surant-web` y `surant-interno` se crean con [`configure-ssh.sh`](INFRAESTRUCTURA/ssh/README.md).

### Infraestructura como código

Todo lo anterior se montó primero a mano en la consola y después se pasó a **Terraform**: **30 recursos** que se recrean con un solo comando cada vez que se reinicia o se borra el Learner Lab.

📄 Toda la configuración y los pasos: [VPC](INFRAESTRUCTURA/vpc/README.md) · [EC2](INFRAESTRUCTURA/ec2/README.md) · [SSH](INFRAESTRUCTURA/ssh/README.md) · [Terraform](INFRAESTRUCTURA/terraform/README.md)

---

## 🐳 Servicios Docker

Todos los servicios corren en contenedores Docker y se despliegan **desde nuestro PC, por SSH, con un solo script**.

| Contenedor | Imagen | Servidor | Puerto | Para qué |
|---|---|---|---|---|
| `wordpress-g6` | `wordpress:latest` | Servidor web | 80 | Web de Surant |
| `mariadb-g6` | `mariadb:11` | Servidor interno | 3306 | Base de datos `wordpress_surant`, con el usuario `wp_user` (no `root`) |
| `dns-g6` | `ubuntu/bind9` | Servidor interno | 53 TCP/UDP | DNS interno `surant.local` (zona directa e inversa) |

- Docker se instala desde el **repositorio oficial**, con el plugin `docker compose` v2.
- Los datos se guardan en **volúmenes Docker** (`mariadb_data`, `wordpress_data`): sobreviven aunque se recree el contenedor.
- Todos tienen `restart: unless-stopped`: arrancan solos al encender el laboratorio.
- Las contraseñas reales van en un `.env` en cada servidor, que **no se sube** al repositorio.

📄 Detalle de cada servicio: [Docker](SERVICIOS/docker/README.md) · [WordPress](SERVICIOS/wordpress/README.md) · [MariaDB](SERVICIOS/mariadb/README.md) · [DNS](SERVICIOS/dns/README.md)

---

## 🚀 Puesta en marcha

```bash
# 1. Crear la infraestructura: VPC, NAT, servidores, grupos de seguridad e IP elástica
cd INFRAESTRUCTURA/terraform
./iniciar.sh                      # en Windows: .\iniciar.ps1
cd ../..

# 2. Crear los alias SSH surant-web y surant-interno (en Windows ya lo hace iniciar.ps1)
./INFRAESTRUCTURA/ssh/configure-ssh.sh

# 3. Instalar Docker y desplegar los servicios en los dos servidores
./SERVICIOS/docker/deploy_servicios.sh
```

> [!CAUTION]
> Los scripts `iniciar` **destruyen y recrean** toda la infraestructura, y con ella se pierden los datos de MariaDB y WordPress. Haz antes un volcado de la base de datos (ver [MariaDB · Copias de seguridad](SERVICIOS/mariadb/README.md#copias-de-seguridad)).

---

## 🧰 Tecnologías

| Ámbito | Tecnología |
|---|---|
| Nube | AWS (VPC, EC2, Elastic IP, grupos de seguridad) · AWS Academy Learner Lab |
| Infraestructura como código | Terraform |
| Sistema operativo | Ubuntu Server 24.04 LTS |
| Contenedores | Docker Engine y Docker Compose v2 |
| Servicios | WordPress · MariaDB 11 · BIND9 |
| Automatización | Bash y PowerShell |
| Gestión del proyecto | GitHub Projects · SCRUM |

---

## 📁 Estructura del repositorio

```
2627-Grup6-SURANT/
├── EMPRESA/                  ← La idea de negocio: guion, lienzo y validación
├── INFRAESTRUCTURA/          ← Todo lo que creamos en AWS
│   ├── vpc/                  ←   VPC, subredes, Internet Gateway, instancia NAT y rutas
│   ├── ec2/                  ←   Servidor web, servidor interno y grupos de seguridad
│   ├── ssh/                  ←   Alias SSH y acceso por bastion (ProxyJump)
│   └── terraform/            ←   Toda la infraestructura como código y scripts iniciar
├── SERVICIOS/                ← Servicios Docker del Sprint 2
│   ├── docker/               ←   Instalación de Docker y despliegue automatizado
│   ├── mariadb/              ←   Base de datos
│   ├── dns/                  ←   BIND9
│   └── wordpress/            ←   Aplicación web
└── DOCUMENTACION/
    ├── sprint-1.md
    ├── sprint-2.md
    └── GUIA-EXPOSICION.md    ← Reparto y guion de la exposición
```

---

## 📅 Hoja de ruta por sprints

| Sprint | Contenido | Estado |
|---|---|---|
| **Sprint 1** · Diseño de la empresa | Idea de empresa, modelo de negocio y validación · VPC con subred pública y privada · Instancia NAT · Servidores EC2 · Terraform | ✅ Hecho |
| **Sprint 2** · Servicios | Docker en los dos servidores · WordPress · MariaDB · DNS (BIND9) · Despliegue automatizado | 🔄 En cierre |
| **Sprint 3** · Seguridad | Proxy inverso, HTTPS y plan de sostenibilidad | ⏳ Pendiente |
| **Sprints 4 y 5** · Innovación | Alta disponibilidad, copias automáticas y monitorización | ⏳ Pendiente |
| **Memoria** | Memoria reflexiva del proyecto y de la Formación en Empresa | ⏳ Pendiente |

---

## 👥 Equipo

| Integrante | GitHub | En el Sprint 1 se encarga de | En la exposición presenta |
|---|---|---|---|
| 🟧 Mauri | [@mauriacc](https://github.com/mauriacc) | La red en AWS (VPC) y las copias. Su cuenta de AWS es la del grupo | VPC y servidores EC2 |
| 🟪 Joel | [@joelml2007](https://github.com/joelml2007) | La idea de empresa y el Lienzo del Modelo de Negocio | Acceso SSH y Terraform |
| 🟩 Daniel | [@dpaselskyyiesmoli-hub](https://github.com/dpaselskyyiesmoli-hub) | El servidor interno y el cierre del sprint | Docker y despliegue automatizado |
| 🟦 Carlos | [@xcvlad](https://github.com/xcvlad) | La validación de la idea y el servidor web | WordPress, MariaDB, DNS y cierre |

**Todos:** documentamos nuestra parte en el README de su carpeta y revisamos los pull requests de los compañeros.

- **Metodología SCRUM**, con los sprints del calendario del proyecto.
- **Tablero en GitHub Projects**: *Por hacer · En curso · En revisión · Hecho*.
- **Cada tarea (T1, T2...) es un Issue y una rama.**

---

## 🎤 Exposición

La exposición (10 minutos, 4 ponentes) cubre toda la infraestructura y todos los servicios, de abajo arriba: **red → servidores → acceso y Terraform → Docker → servicios**. El guion, los tiempos, las demos y las preguntas probables están en [`DOCUMENTACION/GUIA-EXPOSICION.md`](DOCUMENTACION/GUIA-EXPOSICION.md).

---

## 🔀 Cómo trabajamos

```
feature/* · docs/*  ──(PR + Squash and merge)──▶  dev  ──(PR al final de cada sprint)──▶  main
```

- **`main`**: versión estable. Solo recibe lo que ya está terminado al cerrar cada sprint.
- **`dev`**: rama de integración, donde se juntan todas las partes.
- **`feature/...` y `docs/...`**: una rama por tarea. Sale de `dev`, vuelve a `dev` con un pull request y se integra **siempre con *Squash and merge***.

---

## 🔐 Seguridad del repositorio

> [!WARNING]
> **Nunca** se suben claves `.pem`, contraseñas, archivos `.env`, `*.tfvars`, `*.tfstate` ni credenciales de AWS. El `.gitignore` los bloquea, pero revisa siempre lo que añades antes de hacer commit. Si alguna vez se sube una clave por error, hay que **desactivarla en AWS inmediatamente**: borrarla del repositorio no basta.

---

<div align="center">

**Projecte Intermodular · 2º ASIR · CIPFP Mislata · Curso 2026/27 · Grupo 6**

</div>
