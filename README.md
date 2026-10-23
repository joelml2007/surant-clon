<div align="center">

# 🌊 Surant

### *Si se inunda tu negocio, tus datos siguen a flote*

Consultoría informática de continuidad de negocio ante desastres naturales para pymes valencianas.

![Projecte Intermodular](https://img.shields.io/badge/Projecte%20Intermodular-2%C2%BA%20ASIR-0B2545?style=for-the-badge)
![CIPFP Mislata](https://img.shields.io/badge/CIPFP-Mislata-0FA3B1?style=for-the-badge)
![AWS](https://img.shields.io/badge/AWS-eu--south--2-FF9900?style=for-the-badge)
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
- [Tecnologías](#-tecnologías)
- [Estructura del repositorio](#-estructura-del-repositorio)
- [Hoja de ruta por sprints](#-hoja-de-ruta-por-sprints)
- [Equipo y responsabilidades](#-equipo-y-responsabilidades)
- [Cómo trabajamos](#-cómo-trabajamos)
- [Seguridad del repositorio](#-seguridad-del-repositorio)

---

## 🧭 Quiénes somos

**Surant** («flotando» en valenciano) es una consultoría informática que prepara a las pymes valencianas para seguir trabajando después de un desastre natural. Analizamos los riesgos de cada empresa, le hacemos un **plan de emergencia a medida** y lo dejamos funcionando con **escritorios virtuales**, **copias de seguridad fuera de la zona de riesgo** y un **router 4G/5G de emergencia**.

> **Nuestro propósito:** que ninguna pyme vuelva a cerrar por perder sus datos, como ocurrió tras la DANA de octubre de 2024.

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

Arquitectura DMZ en la región de España (`eu-south-2`): un servidor público que da la cara a internet y un servidor interno escondido en una subred privada.

```mermaid
flowchart LR
  U["👥 Clientes y equipo"] -->|"HTTPS 443"| IGW["Internet Gateway"]
  subgraph VPC["VPC 10.0.0.0/16 · eu-south-2 (España)"]
    subgraph PUB["Subred pública 10.0.1.0/24"]
      NAT["NAT Gateway"]
      WEB["Servidor web · EC2<br/>Ubuntu · Docker · WordPress"]
    end
    subgraph PRIV["Subred privada 10.0.2.0/24"]
      INT["Servidor interno · EC2<br/>MariaDB · DNS"]
    end
  end
  IGW --> WEB
  WEB -->|"MariaDB / DNS"| INT
  INT -->|"actualizaciones"| NAT
  NAT --> IGW
```

| Componente | Configuración | Para qué sirve |
|---|---|---|
| VPC | `10.0.0.0/16` | Nuestra red privada en la nube |
| Subred pública | `10.0.1.0/24`, ruta al Internet Gateway | Lo que se ve desde fuera |
| Subred privada | `10.0.2.0/24`, sin ruta directa a internet | Lo que no se ve nunca desde fuera |
| NAT Gateway | En la subred pública | Que el servidor interno pueda actualizarse |
| Servidor web (EC2) | Ubuntu Server + Docker + WordPress | Portal de clientes y tienda online |
| Servidor interno (EC2) | Ubuntu Server + Docker + MariaDB + DNS | Base de datos y DNS interno |

**Security Groups:** el servidor web acepta 80/443 desde cualquier sitio y 22 (SSH) solo desde la IP del instituto; el servidor interno solo acepta tráfico del Security Group del servidor web. Al servidor interno se entra con **SSM Session Manager**. Las copias se hacen con **imágenes AMI y snapshots EBS**.

📄 Documentación completa: [`docs/02-aws`](docs/02-aws)

---

## 🧰 Tecnologías

| Área | Tecnologías |
|---|---|
| Nube | AWS: VPC, EC2, NAT Gateway, Security Groups, SSM, AMI/EBS |
| Sistemas | Ubuntu Server, Docker, Docker Compose |
| Web | WordPress, NGINX (proxy inverso), certificados HTTPS |
| Datos y red | MariaDB, DNS interno |
| Escritorios virtuales | IsardVDI (KVM) |
| Trabajo en equipo | Git, GitHub (Issues, Projects, Pull Requests) |

---

## 📁 Estructura del repositorio

```
surant/
├── README.md                    ← estás aquí
├── CONTRIBUTING.md              ← cómo trabajamos con Git y GitHub
├── .github/
│   └── pull_request_template.md
├── docs/
│   ├── 01-idea-empresa/         ← Sprint 1: idea, modelo de negocio, ODS, DAFO
│   ├── 02-aws/                  ← Sprint 1: VPC, subredes, EC2, Security Groups, copias
│   ├── 03-servicios/            ← Sprint 2: Docker, WordPress, MariaDB, DNS
│   ├── 04-seguridad/            ← Sprint 3: NGINX, HTTPS, plan de sostenibilidad
│   ├── 05-ampliaciones/         ← Sprints 4 y 5: alta disponibilidad, copias, mejoras
│   └── presentaciones/          ← presentaciones de cada sprint
├── infra/
│   ├── web/                     ← docker-compose del servidor web
│   ├── interno/                 ← docker-compose de MariaDB y DNS
│   ├── nginx/                   ← configuración del proxy inverso
│   └── scripts/                 ← scripts de copias y utilidades
└── memoria/                     ← memoria final del proyecto
```

---

## 📅 Hoja de ruta por sprints

| Sprint | Contenido | Estado |
|---|---|---|
| **Sprint 1** · Diseño de la empresa | Idea de empresa, modelo de negocio, ODS · VPC con subred pública y privada en AWS | 🔄 En curso |
| **Sprint 2** · Infraestructura | Docker en los dos servidores · WordPress · MariaDB · DNS interno | ⏳ Pendiente |
| **Sprint 3** · Seguridad y alta disponibilidad | NGINX como proxy inverso · Certificados HTTPS · Plan de sostenibilidad | ⏳ Pendiente |
| **Sprints 4 y 5** · Innovación | Alta disponibilidad · Copias con AWS · Sincronización de servidores web · Monitorización | ⏳ Pendiente |
| **Memoria** | Memoria reflexiva del proyecto y de la Formación en Empresa | ⏳ Pendiente |

---

## 👥 Equipo y responsabilidades

| Integrante | GitHub | Rol | Se encarga de |
|---|---|---|---|
| [Nombre 1] | [@usuario] | Coordinación y negocio | Idea de empresa, modelo de negocio, ODS, presentaciones y memoria. Organiza el tablero y las reuniones |
| [Nombre 2] | [@usuario] | Infraestructura AWS | VPC, subredes, NAT, EC2, Security Groups, acceso SSM y copias AMI/EBS |
| [Nombre 3] | [@usuario] | Servicios web | Docker, WordPress (portal y tienda), NGINX y HTTPS |
| [Nombre 4] | [@usuario] | Datos y red interna | MariaDB, DNS interno, copias de la base de datos y alta disponibilidad |

**Todos:** documentamos nuestra parte en `docs/` y revisamos los pull requests de los compañeros antes de integrarlos.

### Cómo nos organizamos

- **Metodología SCRUM**, con los sprints que marca el calendario del proyecto.
- **Tablero en GitHub Projects** con cuatro columnas: *Por hacer · En curso · En revisión · Hecho*.
- **Cada tarea es un Issue**, asignado a una persona y a su sprint (milestone).
- **Reunión al empezar cada sprint** para repartir tareas, y otra antes de la presentación para revisar.

---

## 🔀 Cómo trabajamos

```
feature/*  ──(PR + Squash and merge)──▶  dev  ──(PR al final de cada sprint)──▶  main
```

- **`main`**: versión estable. Solo recibe lo que ya está terminado y revisado al cerrar cada sprint.
- **`dev`**: rama de integración, donde se juntan todas las partes.
- **`feature/...`**: una rama por funcionalidad. Sale de `dev`, vuelve a `dev` con un pull request y se integra **siempre con *Squash and merge***.

📖 Guía paso a paso, con todos los comandos: **[CONTRIBUTING.md](CONTRIBUTING.md)**

---

## 🔐 Seguridad del repositorio

> [!WARNING]
> **Nunca** se suben claves `.pem`, contraseñas, archivos `.env` ni credenciales de AWS. El `.gitignore` los bloquea, pero revisa siempre lo que añades antes de hacer commit. Si alguna vez se sube una clave por error, hay que **desactivarla en AWS inmediatamente**: borrarla del repositorio no basta.

---

<div align="center">

**Projecte Intermodular · 2º ASIR · CIPFP Mislata · Curso 2026/27**

</div>

