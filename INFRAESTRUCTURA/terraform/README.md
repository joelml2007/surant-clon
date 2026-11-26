# Terraform: crear la infraestructura en AWS

## ¿Qué es Terraform?

Terraform es una herramienta que crea y administra recursos de AWS a partir de archivos de configuración. En vez de crear cada red, regla de seguridad e instancia manualmente en la consola, se describe lo que se quiere y Terraform lo prepara.

En este proyecto, Terraform crea la red del grupo y tres instancias EC2:

- **NAT-G6:** permite que el servidor interno salga a Internet.
- **Servidor-Web_G6:** servidor público y bastion para acceder por SSH al servidor interno.
- **Servidor-Interno_G6:** servidor privado para los servicios internos.

Terraform prepara la infraestructura y la red. La instalación de Docker, WordPress, MariaDB y DNS se realiza aparte; no se instala automáticamente al crear las instancias.

## Cómo funciona, en pocas palabras

Terraform compara la configuración de los archivos `.tf` con el estado que guarda en `terraform.tfstate`. Así sabe qué recursos existen y cuáles debe crear, cambiar o eliminar.

| Comando | Qué hace |
|---|---|
| `terraform init` | Prepara la carpeta y descarga el complemento para comunicarse con AWS. No crea servidores. |
| `terraform plan` | Enseña una vista previa de los cambios. No modifica AWS. |
| `terraform apply` | Aplica los cambios y crea o modifica los recursos en AWS. |
| `terraform output` | Muestra datos útiles del despliegue, como direcciones IP. |
| `terraform destroy` | Elimina los recursos administrados por Terraform. |

`terraform.tfstate` es el inventario que Terraform usa para recordar qué creó. No lo borres ni lo subas a Git.

## Desplegar el proyecto

### Antes de empezar

1. Inicia el **AWS Academy Learner Lab**.
2. Ten a mano las credenciales temporales de AWS, disponibles en **AWS Details → AWS CLI → Show**.
3. No compartas ni incluyas esas credenciales en capturas.

### Linux o WSL

Desde una terminal, en la raíz del repositorio:

```bash
cd INFRAESTRUCTURA/terraform
./iniciar.sh
```

### Windows

Desde PowerShell:

```powershell
cd INFRAESTRUCTURA\terraform
powershell -ExecutionPolicy Bypass -File .\iniciar.ps1
```

El asistente comprueba si Terraform está instalado, solicita las credenciales temporales del laboratorio y despliega la infraestructura. En Linux, configura el acceso SSH después con el asistente de [`../ssh/README.md`](../ssh/README.md). En Windows, el script también actualiza `~/.ssh/config`.

> **Importante:** al volver a ejecutar `iniciar.sh` o `iniciar.ps1`, el script destruye primero los recursos anteriores que encuentra en el estado local y luego los crea otra vez. Se pierden los datos guardados en las instancias y puede cambiar la IP pública. No vuelvas a ejecutarlo solo porque hayas cerrado y vuelto a iniciar el Learner Lab si los recursos siguen existiendo.

### Capturas del despliegue

Guarda las capturas en `INFRAESTRUCTURA/terraform/img/` usando estos nombres. No incluyas credenciales, claves privadas ni tokens:

![Inicio del asistente de despliegue en la terminal](./img/01-inicio-despliegue.png)

Guárdala como `01-inicio-despliegue.png`.

![Vista previa de Terraform con terraform plan](./img/02-plan-terraform.png)

Guárdala como `02-plan-terraform.png`. La vista previa se obtiene ejecutando `terraform plan`; el asistente automático no muestra este paso.

![Instancias creadas en la consola EC2](./img/04-instancias-ec2.png)

Guárdala como `04-instancias-ec2.png`.

## Acceso SSH

El puerto **22 (SSH)** de los grupos de seguridad del servidor web y de NAT permite conexiones desde cualquier dirección IPv4 (`0.0.0.0/0`). Esto permite iniciar la conexión desde distintas redes, no solo desde la del instituto.

**Aviso de seguridad:** al estar abierto a todo Internet, cualquiera puede intentar conectarse a esos servidores. Utiliza únicamente la clave privada del laboratorio y no la compartas. El servidor interno no tiene IP pública y solo acepta SSH desde el grupo de seguridad del servidor web; accede a él mediante `ProxyJump`.

El rango se configura en `admin_cidr` en `terraform.tfvars`; su valor inicial es `0.0.0.0/0`. Las reglas se definen en [`security_groups.tf`](security_groups.tf).

## Qué archivos debes conocer

No hace falta editar todos los archivos para desplegar:

| Archivo | Para qué sirve |
|---|---|
| `iniciar.sh` / `iniciar.ps1` | Inician el asistente para desplegar en Linux/WSL o Windows. |
| `scripts_despliegue/` y `scripts_powershell/` | Preparan las credenciales y ejecutan Terraform. |
| `vpc.tf` | Define la VPC, las subredes y las rutas de red. |
| `security_groups.tf` | Define qué conexiones se permiten o bloquean. |
| `ec2.tf` y `nat.tf` | Definen las tres instancias. |
| `variables.tf` | Contiene los ajustes generales, como región y tipo de instancia. |
| `outputs.tf` | Define los datos que Terraform muestra al terminar, como las IP. |
| `terraform.tfvars.example` | Plantilla de ajustes; el asistente la copia si aún no existe `terraform.tfvars`. |
| `terraform.tfstate` | Inventario local de los recursos creados; no se comparte ni se borra manualmente. |

En `terraform.tfvars`, `admin_cidr` determina desde qué direcciones IPv4 se acepta SSH. No cambies su valor inicial si quieres poder conectarte desde cualquier red.

Los archivos con credenciales, `terraform.tfvars` y `terraform.tfstate` son locales y no deben subirse a Git.

## Si quieres revisar los cambios antes de aplicarlos

Después de iniciar el laboratorio y configurar las credenciales, puedes ejecutar estos comandos desde `INFRAESTRUCTURA/terraform`:

```bash
terraform init
terraform plan
```

Si la vista previa es correcta, `terraform apply` aplica los cambios y pide confirmación. El asistente `iniciar.sh` / `iniciar.ps1` automatiza este proceso y usa `-auto-approve`, por eso no pide confirmación antes de crear los recursos.

Si la infraestructura ya existe, se creó con esta misma carpeta y conserva su `terraform.tfstate`, puedes usar `terraform plan` y `terraform apply` para aplicar un cambio —por ejemplo, actualizar una regla de seguridad— sin destruir todas las instancias. No ejecutes `iniciar.sh` / `iniciar.ps1` para ese caso: esos asistentes destruyen y vuelven a crear los recursos. Si no encuentras el estado, no ejecutes `apply` a ciegas: Terraform podría no reconocer los recursos que ya existen.

Para borrar la infraestructura intencionadamente:

```bash
terraform destroy
```

Lee la vista previa y confirma solo si realmente quieres eliminar todos los recursos del proyecto.
