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

Arquitectura DMZ: un servidor público que da la cara a internet y un servidor interno escondido en una subred privada. Direccionamiento `10.X.0.0/16` con **X = 6** (nuestro número de grupo).

```mermaid
flowchart LR
  U["👥 Clientes y equipo"] -->|"HTTP 80 · HTTPS 443"| IGW["surant-igw<br/>Internet Gateway"]
  subgraph VPC["surant-vpc · 10.6.0.0/16"]
    subgraph PUB["Subred pública · 10.6.1.0/24"]
      WEB["surant-web<br/>10.6.1.10"]
      NAT["surant-nat<br/>NAT Gateway"]
    end
    subgraph PRIV["Subred privada · 10.6.2.0/24"]
      INT["surant-interno<br/>10.6.2.10"]
    end
  end
  IGW <--> WEB
  WEB --> INT
  INT -->|"actualizaciones"| NAT
  NAT --> IGW
```

| Red | Rango | Tabla de rutas | Ruta por defecto (`0.0.0.0/0`) |
|---|---|---|---|
| VPC | `10.6.0.0/16` | — | — |
| Subred pública | `10.6.1.0/24` | `surant-rt-publica` | → `surant-igw` (Internet Gateway) |
| Subred privada | `10.6.2.0/24` | `surant-rt-privada` | → `surant-nat` (NAT Gateway) |

Las dos tablas tienen además la ruta `10.6.0.0/16 → local`, para que las subredes se vean entre sí.

| Servidor | IP privada | IP pública | Para qué servirá |
|---|---|---|---|
| `surant-web` | `10.6.1.10` | Sí | La web de Surant: portal de clientes y tienda online |
| `surant-interno` | `10.6.2.10` | No | La base de datos y el DNS interno |

**Security Groups:** el servidor web acepta 80/443 desde cualquier sitio y 22 (SSH) solo desde la IP del instituto; el servidor interno solo acepta tráfico de dentro de la VPC. Al servidor interno se entra con **SSM Session Manager**. Las copias se hacen con **imágenes AMI y snapshots EBS**.

📄 Toda la configuración y los pasos: [`INFRAESTRUCTURA/README.md`](INFRAESTRUCTURA/README.md)

---

## 📁 Estructura del repositorio

```
surant/
├── EMPRESA/                  ← La idea de negocio: guion, lienzo y validación
├── INFRAESTRUCTURA/          ← Todo lo que creamos en AWS, en orden
│   ├── vpc/                  ←   VPC, subredes, Internet Gateway, NAT y rutas
│   ├── ec2/                  ←   Los dos servidores y sus Security Groups
│   └── copias-seguridad/     ←   AMI y snapshots
└── DOCUMENTACION/
    └── .../                 ← Documentación a futuro de lo que vayamos haciendo
```

---

## 📅 Hoja de ruta por sprints

| Sprint | Contenido | Estado |
|---|---|---|
| **Sprint 1** · Diseño de la empresa | Idea de empresa, modelo de negocio y validación · VPC con subred pública y privada · Servidores EC2 · Copias | 🔄 En curso |
| **Sprint 2** · Servicios | Los servicios dentro de los servidores (web, base de datos y DNS) | ⏳ Pendiente |
| **Sprint 3** · Seguridad | Proxy inverso, HTTPS y plan de sostenibilidad | ⏳ Pendiente |
| **Sprints 4 y 5** · Innovación | Alta disponibilidad, copias automáticas y monitorización | ⏳ Pendiente |
| **Memoria** | Memoria reflexiva del proyecto y de la Formación en Empresa | ⏳ Pendiente |

---

## 👥 Equipo

| Integrante | GitHub | En el Sprint 1 se encarga de |
|---|---|---|
| 🟪 Joel | [@joelml2007] | La idea de empresa y el Lienzo del Modelo de Negocio |
| 🟧 Mauri | [@mauriacc] | La red en AWS (VPC) y las copias. Su cuenta de AWS es la del grupo |
| 🟦 Carlos | [@xcvlad] | La validación de la idea y el servidor web |
| 🟩 Daniel | [@dpaselskyyiesmoli-hub] | El servidor interno y el cierre del sprint |

**Todos:** documentamos nuestra parte en el README de su carpeta y revisamos los pull requests de los compañeros.

- **Metodología SCRUM**, con los sprints del calendario del proyecto.
- **Tablero en GitHub Projects**: *Por hacer · En curso · En revisión · Hecho*.
- **Cada tarea (T1, T2...) es un Issue y una rama.**

---

## 📋 Tareas pendientes

Cada uno marca **su** casilla (`- [ ]` → `- [x]`) en el pull request de la tarea.

### 🟪 Joel
- [ ] **T1** · Idea de empresa → `docs/empresa-idea`
- [ ] **T2** · Lienzo del Modelo de Negocio → `docs/empresa-modelo-negocio` *(después de T1)*

### 🟧 Mauri
- [ ] **T4** · VPC, subredes, Internet Gateway, NAT y tablas de rutas → `feature/aws-vpc`
- [ ] **T7** · Copias de los dos servidores → `feature/aws-copias` *(después de T5 y T6)*

### 🟦 Carlos
- [ ] **T3** · Validación de la idea y DAFO → `docs/empresa-validacion` *(después de T2)*
- [ ] **T5** · Servidor web y su Security Group → `feature/aws-ec2-web` *(después de T4)*

### 🟩 Daniel
- [ ] **T6** · Servidor interno, su Security Group y acceso por SSM → `feature/aws-ec2-interno` *(después de T5)*
- [ ] **T8** · Cierre del Sprint 1 → `docs/sprint-1` *(lo último)*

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
> **Nunca** se suben claves `.pem`, contraseñas, archivos `.env` ni credenciales de AWS. El `.gitignore` los bloquea, pero revisa siempre lo que añades antes de hacer commit. Si alguna vez se sube una clave por error, hay que **desactivarla en AWS inmediatamente**: borrarla del repositorio no basta.

---

<div align="center">

**Projecte Intermodular · 2º ASIR · CIPFP Mislata · Curso 2026/27 · Grupo 6**

</div>