# Infraestructura como código · Terraform

Toda la infraestructura que montamos a mano en el Sprint 1 ([VPC](../vpc/README.md) y [servidores EC2](../ec2/README.md)) está también escrita en **Terraform**. Así podemos recrearla entera con un solo comando cada vez que se borra o se reinicia el AWS Academy Learner Lab, en vez de repetir decenas de pasos en la consola.

Además, hay unos scripts (`iniciar.sh` / `iniciar.ps1`) que lo dejan todo automatizado: instalan Terraform si falta, piden las credenciales del laboratorio, detectan nuestra IP y despliegan.

## Índice

1. [Qué crea](#qué-crea)
2. [Estructura de la carpeta](#estructura-de-la-carpeta)
3. [Archivos `.tf` uno a uno](#archivos-tf-uno-a-uno)
4. [Variables](#variables)
5. [Outputs](#outputs)
6. [Despliegue automático con los scripts](#despliegue-automático-con-los-scripts)
7. [Despliegue manual](#despliegue-manual)
8. [Diferencias con lo creado a mano](#diferencias-con-lo-creado-a-mano)
9. [Adaptaciones al Learner Lab](#adaptaciones-al-learner-lab)
10. [Seguridad y qué no se sube a Git](#seguridad-y-qué-no-se-sube-a-git)
11. [Avisos importantes](#avisos-importantes)

---

## Qué crea

Un `terraform apply` crea **30 recursos** en `us-east-1` (zona `us-east-1a`):

```mermaid
flowchart TB
    Internet((Internet))
    subgraph VPC["VPC_Grupo-6_SURANT · 10.6.0.0/16"]
        IGW[IGW-G6]
        subgraph PUB["Subred-Publica-G6 · 10.6.1.0/24 · RT-Publica-G6"]
            NAT["NAT-G6<br/>SG-NAT-G6<br/>source_dest_check = false"]
            WEB["Servidor-Web_G6<br/>SG-Web-G6<br/>EIP-Web-G6"]
        end
        subgraph PRIV["Subred-Privada-G6 · 10.6.2.0/24 · RT-Privada-G6"]
            INT["Servidor-Interno_G6<br/>10.6.2.10<br/>SG-Interno-G6"]
        end
    end
    Internet <--> IGW
    IGW <-- "0.0.0.0/0" --> PUB
    WEB -- "22 · 3306 · 53" --> INT
    INT -- "0.0.0.0/0 → ENI de NAT-G6" --> NAT
```

| Tipo de recurso | Cantidad | Nombres |
|---|---|---|
| `aws_vpc` | 1 | `VPC_Grupo-6_SURANT` |
| `aws_subnet` | 2 | `Subred-Publica-G6`, `Subred-Privada-G6` |
| `aws_internet_gateway` | 1 | `IGW-G6` |
| `aws_route_table` | 2 | `RT-Publica-G6`, `RT-Privada-G6` |
| `aws_route` | 2 | `0.0.0.0/0 → IGW` y `0.0.0.0/0 → NAT` |
| `aws_route_table_association` | 2 | Cada tabla con su subred |
| `aws_security_group` | 3 | `SG-NAT-G6`, `SG-Web-G6`, `SG-Interno-G6` |
| `aws_vpc_security_group_ingress_rule` | 9 | Reglas de entrada (2 NAT, 3 web, 4 interno) |
| `aws_vpc_security_group_egress_rule` | 3 | Salida total en los tres grupos |
| `aws_instance` | 3 | `NAT-G6`, `Servidor-Web_G6`, `Servidor-Interno_G6` |
| `aws_eip` | 1 | `EIP-Web-G6` |
| `aws_eip_association` | 1 | EIP → servidor web |

Además consulta un *data source* (`aws_ami.ubuntu_2404`) para buscar la AMI más reciente de Ubuntu 24.04.

Todos los recursos llevan automáticamente las etiquetas `Project = SURANT`, `Group = Grupo-6` y `ManagedBy = Terraform` (con `default_tags` del provider), así se distinguen en la consola de los que se crearon a mano.

---

## Estructura de la carpeta

```
terraform/
├── versions.tf               ← Versión de Terraform, provider AWS y etiquetas comunes
├── variables.tf              ← Todas las variables con sus valores por defecto
├── terraform.tfvars.example  ← Plantilla de valores (se copia a terraform.tfvars)
├── vpc.tf                    ← VPC, subredes, IGW, tablas de rutas y asociaciones
├── nat.tf                    ← Instancia NAT con su configuración en user_data
├── security_groups.tf        ← Los tres grupos de seguridad y sus reglas
├── ec2.tf                    ← AMI, servidor web, IP elástica y servidor interno
├── outputs.tf                ← IPs e ID de la VPC que se muestran al terminar
├── iniciar.sh                ← Punto de entrada en Linux / WSL
├── iniciar.ps1               ← Punto de entrada en Windows
├── scripts_despliegue/       ← Scripts bash
│   ├── setup.sh              ←   Instala Terraform (una vez por equipo)
│   └── deploy.sh             ←   Credenciales + destroy + apply (cada sesión)
└── scripts_powershell/       ← Scripts PowerShell
    ├── setup.ps1             ←   Instala Terraform, prepara la clave (una vez)
    └── deploy.ps1            ←   Credenciales + destroy + apply + ~/.ssh/config
```

Los archivos generados por Terraform (`.terraform/`, `.terraform.lock.hcl`, `terraform.tfstate`, `terraform.tfvars`) existen en local pero **no se suben a Git** (ver [Seguridad](#seguridad-y-qué-no-se-sube-a-git)).

---

## Archivos `.tf` uno a uno

### `versions.tf`

- Exige **Terraform ≥ 1.6.0** y el provider **`hashicorp/aws` ~> 5.0** (en local se ha instalado la versión 5.100.0).
- Configura el provider en la región `var.aws_region` y añade las etiquetas comunes (`default_tags`).
- Las credenciales **no** están en el código: el provider las lee de `~/.aws/credentials`, que rellenan los scripts de despliegue.

### `vpc.tf`

- **VPC** `10.6.0.0/16` con `enable_dns_support` y `enable_dns_hostnames` activados.
- **Subred pública** `10.6.1.0/24` con `map_public_ip_on_launch = true` (IP pública automática, igual que el [Paso 5 de la VPC](../vpc/README.md#paso-5-ip-pública-automática-en-la-subred-pública)).
- **Subred privada** `10.6.2.0/24` sin IP pública.
- **Internet Gateway** `IGW-G6`.
- **RT-Publica-G6** con `0.0.0.0/0 → IGW-G6`, asociada a la subred pública.
- **RT-Privada-G6** con `0.0.0.0/0 → interfaz de red principal de NAT-G6` (`aws_instance.nat.primary_network_interface_id`), asociada a la subred privada.

La ruta local `10.6.0.0/16 → local` la crea AWS sola en las dos tablas. La tabla principal de la VPC no se toca, así que una subred nueva sin asociar se queda aislada.

### `nat.tf`

Instancia `NAT-G6` en la subred pública, con IP pública, `SG-NAT-G6`, disco de 8 GiB y **`source_dest_check = false`** (la comprobación de origen/destino desactivada, necesaria para reenviar tráfico).

Todo lo que en la VPC hicimos a mano por SSH ([Paso 9](../vpc/README.md#paso-9-configurar-el-nat-dentro-de-la-instancia)) lo hace aquí un script de `user_data` en el primer arranque:

1. Pone el hostname `nat-g6` y lo protege de cloud-init.
2. Activa `net.ipv4.ip_forward=1` de forma persistente en `/etc/sysctl.d/99-nat.conf`.
3. **Detecta la interfaz de salida** (`ens5` en t3, `eth0` en t2) y añade la regla `MASQUERADE` para la subred privada, sin duplicarla si ya existe (`iptables -C ... || iptables -A ...`).
4. Instala `iptables-persistent` en modo no interactivo y guarda las reglas con `netfilter-persistent save`.

> Al terminar el `apply`, hay que esperar **~60 segundos** a que cloud-init acabe este script antes de que el servidor interno tenga Internet.

### `security_groups.tf`

Los tres grupos con las mismas reglas que se documentan en [ec2/README.md](../ec2/README.md#grupos-de-seguridad) y [vpc/README.md](../vpc/README.md#paso-6-grupo-de-seguridad-de-la-instancia-nat):

| Grupo | Entrada | Salida |
|---|---|---|
| `SG-NAT-G6` | Todo desde `10.6.2.0/24` · SSH 22 desde `admin_cidr` | Todo |
| `SG-Web-G6` | 80 y 443 desde `0.0.0.0/0` · SSH 22 desde `admin_cidr` | Todo |
| `SG-Interno-G6` | 22, 3306, 53/UDP y 53/TCP **desde `SG-Web-G6`** | Todo |

Cada regla es un recurso independiente (`aws_vpc_security_group_ingress_rule` / `egress_rule`), que es la forma recomendada en el provider AWS 5.x: se pueden añadir o quitar reglas sueltas sin recrear el grupo. En `SG-Interno-G6` se usa `referenced_security_group_id`, es decir, el origen es el grupo del servidor web y no una IP.

### `ec2.tf`

- **Data source `aws_ami.ubuntu_2404`:** busca la AMI más reciente de Canonical (owner `099720109477`) que cumpla `ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*`, HVM y x86_64. Así nunca hay que copiar un ID de AMI a mano (cambia por región y con cada actualización). La última que encontró fue la del 20/11/2026.
- **`Servidor-Web_G6`:** subred pública, `SG-Web-G6`, IP pública, perfil IAM `LabInstanceProfile`, disco gp3 de 20 GiB. Su `user_data` le pone el hostname `servidor-web-g6`.
- **`EIP-Web-G6` + asociación:** IP elástica para el servidor web. Lleva `depends_on` al Internet Gateway, porque AWS no deja asignar una EIP en una VPC sin IGW.
- **`Servidor-Interno_G6`:** subred privada, IP privada fija `10.6.2.10` (`private_ip`), **sin IP pública**, `SG-Interno-G6`, disco gp3 de 20 GiB, hostname `servidor-interno-g6`.

Las tres instancias usan la clave `vockey` del Learner Lab, así que se entra con el mismo `labsuser.pem`.

---

## Variables

Definidas en [`variables.tf`](variables.tf). Los valores se pueden cambiar en `terraform.tfvars` (copia de [`terraform.tfvars.example`](terraform.tfvars.example)) o con `-var` en la línea de comandos.

| Variable | Por defecto | Para qué |
|---|---|---|
| `aws_region` | `us-east-1` | Región del Learner Lab |
| `availability_zone` | `us-east-1a` | Zona de las dos subredes |
| `vpc_cidr` | `10.6.0.0/16` | VPC (grupo 6 → `10.6.x.x`) |
| `public_subnet_cidr` | `10.6.1.0/24` | Subred pública |
| `private_subnet_cidr` | `10.6.2.0/24` | Subred privada (también se usa en la regla MASQUERADE y en `SG-NAT-G6`) |
| `interno_private_ip` | `10.6.2.10` | IP fija del servidor interno |
| `admin_cidr` | `213.0.87.121/32` | IP autorizada para SSH (la del instituto). Tiene una `validation` que comprueba que sea un CIDR válido |
| `key_name` | `vockey` | Par de claves que ya existe en el Learner Lab |
| `iam_instance_profile` | `LabInstanceProfile` | Perfil IAM que ya existe en el Learner Lab |
| `instance_type` | `t3.micro` | Tipo de las **tres** instancias |
| `encrypt_ebs_volumes` | `false` | Cifrado de discos. En `false` porque la política del Learner Lab puede bloquear KMS |

---

## Outputs

Definidos en [`outputs.tf`](outputs.tf). Se muestran al terminar el `apply` y se pueden consultar después:

| Output | Qué es |
|---|---|
| `vpc_id` | ID de la VPC |
| `nat_public_ip` | IP pública de `NAT-G6` (**cambia** en cada arranque del laboratorio) |
| `nat_private_ip` | IP privada de `NAT-G6` |
| `web_elastic_ip` | IP elástica del servidor web (la que se usa para SSH y la web) |
| `web_private_ip` | IP privada del servidor web |
| `interno_private_ip` | IP privada del servidor interno (`10.6.2.10`) |

```bash
terraform output                       # todos
terraform output -raw web_elastic_ip   # uno solo, sin comillas (útil en scripts)
```

La carpeta [`../ssh/`](../ssh/README.md) usa estos outputs para configurar el acceso SSH.

---

## Despliegue automático con los scripts

Hay dos versiones equivalentes, una para Linux/WSL y otra para Windows. Las dos siguen el mismo flujo:

```mermaid
flowchart TD
    A["iniciar.sh / iniciar.ps1"] --> B{"¿Terraform instalado?<br/>(Windows: ¿y labsuser.pem en ~/.ssh?)"}
    B -- No --> C["setup.sh / setup.ps1<br/>(una vez por equipo)"]
    B -- Sí --> D
    C --> D["deploy.sh / deploy.ps1<br/>(cada sesión de laboratorio)"]
    D --> E["1. Pegar credenciales [default]<br/>→ ~/.aws/credentials"]
    E --> F["2. Detectar IP pública<br/>→ admin_cidr = IP/32"]
    F --> G["3. Crear terraform.tfvars<br/>desde el .example si no existe"]
    G --> H["4. terraform init<br/>+ destroy de lo anterior si hay state"]
    H --> I["5. terraform apply -auto-approve"]
    I --> J["6. Resumen con las IPs<br/>(Windows: además escribe ~/.ssh/config)"]
```

### Linux / WSL

```bash
cd INFRAESTRUCTURA/terraform
./iniciar.sh
```

- `setup.sh` instala Terraform desde el repositorio oficial de HashiCorp con `apt` (Ubuntu/Debian/WSL) y crea `~/.aws`.
- `deploy.sh` no toca la configuración SSH; al final indica el comando de [`../ssh/configure-ssh.sh`](../ssh/README.md) con las IPs ya puestas.

### Windows

```powershell
cd INFRAESTRUCTURA\terraform
powershell -ExecutionPolicy Bypass -File .\iniciar.ps1
```

- `setup.ps1` instala Terraform con `winget` (y recarga el `PATH` de la sesión), comprueba que existe el cliente OpenSSH, busca `labsuser.pem` en Descargas/Escritorio, lo copia a `~\.ssh\labsuser.pem` y le quita los permisos heredados (si no, SSH rechaza la clave).
- `deploy.ps1` guarda las credenciales en **UTF-8 sin BOM** (con BOM, Terraform no reconoce el perfil `[default]`) y, tras el `apply`, **reescribe** en `~\.ssh\config` las entradas `surant-web` y `surant-interno` (con `ProxyJump`), sin duplicarlas. Son los mismos alias que crea [`../ssh/configure-ssh.sh`](../ssh/README.md), así que en Windows y en Linux se entra igual: `ssh surant-web` o `ssh surant-interno`. Si encuentra entradas `web-g6` / `interno-g6` de versiones anteriores del script, las borra.

### Las credenciales del Learner Lab

En AWS Academy: **AWS Details → AWS CLI → Show**, copiar el bloque entero (`[default]`, `aws_access_key_id`, `aws_secret_access_key`, `aws_session_token`), pegarlo en la terminal y pulsar **Enter dos veces**. Estas credenciales caducan cada pocas horas, por eso se piden en cada ejecución.

---

## Despliegue manual

Si no se quieren usar los scripts:

```bash
cd INFRAESTRUCTURA/terraform
cp terraform.tfvars.example terraform.tfvars   # y ajustar admin_cidr si hace falta
terraform init
terraform plan                                  # debería mostrar "30 to add"
terraform apply
terraform output
```

Para borrarlo todo al terminar:

```bash
terraform destroy
```

---

## Diferencias con lo creado a mano

Terraform reproduce la misma arquitectura, pero hay algunos detalles que cambian:

| Aspecto | A mano (Sprint 1) | Terraform |
|---|---|---|
| Tipo de la NAT | `t3.nano` | `t3.micro` (las tres instancias usan `instance_type`) |
| Disco de la NAT | El de la AMI | 8 GiB gp3 |
| Origen de la regla MASQUERADE | `10.6.0.0/16` | `10.6.2.0/24` (solo la subred privada) |
| Interfaz en la regla MASQUERADE | `ens5` escrito a mano | Detectada automáticamente |
| Configuración de la NAT | SSH + comandos | `user_data` en el primer arranque |
| Hostnames | `hostnamectl` a mano | `user_data` |
| IP privada del servidor web | `10.6.1.246` (asignada por AWS) | La que asigne AWS en cada despliegue (no es fija) |
| IP elástica | `107.21.220.201` | Una nueva en cada despliegue |
| IDs de recursos (VPC, SG, instancias...) | Los de [vpc/README.md](../vpc/README.md#recursos-creados) | Nuevos en cada despliegue |
| `admin_cidr` | IP del instituto | La IP pública detectada al ejecutar el script |
| Etiquetas | Solo `Name` | `Name` + `Project`, `Group`, `ManagedBy` |

Lo único que se mantiene fijo entre despliegues son los **nombres**, los **rangos de red** y la IP del servidor interno, **`10.6.2.10`**.

---

## Adaptaciones al Learner Lab

El código está pensado para las limitaciones de AWS Academy:

- **No crea IAM ni pares de claves**: usa `vockey` y `LabInstanceProfile`, que ya existen (el Learner Lab no deja crear roles).
- **Cifrado EBS desactivado por defecto** (`encrypt_ebs_volumes = false`) para evitar errores de permisos con KMS. En una cuenta AWS normal se puede poner a `true`.
- **Instancia NAT en vez de NAT Gateway**, por coste (ver la [comparativa](../vpc/README.md#paso-11-instancia-nat-o-nat-gateway)).
- **Tipo de instancia en una sola variable**: si un laboratorio solo permite `t2.micro`, se cambia en un sitio (el script de la NAT ya contempla `eth0`).
- **Credenciales temporales**: los scripts las piden cada vez y borran las variables de entorno `AWS_*` para que no se usen unas antiguas.
- **IP de administración dinámica**: como trabajamos desde casa y desde el instituto, el script detecta la IP actual en vez de usar siempre la del instituto.

---

## Seguridad y qué no se sube a Git

El [`.gitignore`](../../.gitignore) excluye:

| Archivo | Por qué |
|---|---|
| `terraform.tfstate`, `*.tfstate.*` | Contiene IDs, IPs y datos de toda la infraestructura |
| `terraform.tfvars` | Valores locales de cada uno (por ejemplo su IP); se sube solo el `.example` |
| `.terraform/` | Binario del provider (descargado por `terraform init`) |
| `.terraform.lock.hcl` | Se regenera con `terraform init` |
| `*.pem`, `*.key` | Claves privadas |

Las credenciales AWS nunca están en esta carpeta: van en `~/.aws/credentials` de cada equipo.

---

## Avisos importantes

> [!WARNING]
> **`deploy.sh` y `deploy.ps1` destruyen la infraestructura anterior antes de crear la nueva.** Si hay un `terraform.tfstate` con recursos, hacen `terraform destroy -auto-approve` y borran el state. Todo lo que hubiera dentro de los servidores (Docker, la base de datos de MariaDB, WordPress, zonas DNS...) **se pierde**, y la IP elástica cambia. Si solo se ha parado el laboratorio y los servidores siguen existiendo, **no hay que volver a ejecutar el script**: basta con arrancar el lab y esperar a que se enciendan las instancias.

- Si el script **no puede detectar la IP pública**, usa `admin_cidr = 0.0.0.0/0`, es decir, deja el SSH abierto a todo Internet. Conviene revisarlo y cerrarlo después.
- La configuración SSH que escribe `deploy.ps1` lleva `StrictHostKeyChecking no` y `UserKnownHostsFile NUL`, para no tener que aceptar la huella en cada redespliegue (las instancias son nuevas cada vez). Es cómodo en el laboratorio, pero no se debería hacer en producción.
- La IP elástica **se cobra aunque las instancias estén paradas**: al acabar el proyecto hay que hacer `terraform destroy`.
