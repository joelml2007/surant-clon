# T5 y T6 · Servidores EC2

En esta carpeta está documentado cómo creamos los **dos servidores EC2** del proyecto dentro de la VPC del grupo (`VPC_Grupo-6_SURANT`, `10.6.0.0/16`), sus **grupos de seguridad** y la forma de **acceder** a ellos.

Sigue una arquitectura **DMZ**: un servidor web en la subred pública, que da la cara a Internet, y un servidor interno escondido en la subred privada, al que solo se llega a través del servidor web.

| Documento | Tarea | Contenido |
|---|---|---|
| [servidor-web.md](servidor-web.md) | T5 | Servidor web / bastion, `SG-Web-G6`, IP elástica y comprobaciones |
| [servidor-interno.md](servidor-interno.md) | T6 | Servidor interno, `SG-Interno-G6`, acceso por bastion, salida por la NAT y pruebas del grupo de seguridad |

> La red (VPC, subredes, Internet Gateway, instancia NAT y tablas de rutas) se explica en [`../vpc/README.md`](../vpc/README.md). Aquí se da por hecha.

> **Nota:** este documento recoge el montaje manual original. El despliegue actual con [Terraform](../terraform/README.md) permite SSH desde cualquier IPv4 (`0.0.0.0/0`) al servidor web y a NAT; el servidor interno sigue accesible solo a través del servidor web.

## Índice

1. [Esquema](#esquema)
2. [Los dos servidores](#los-dos-servidores)
3. [Grupos de seguridad](#grupos-de-seguridad)
4. [Acceso por SSH](#acceso-por-ssh)
5. [Qué se ha comprobado](#qué-se-ha-comprobado)
6. [Configuración común](#configuración-común)
7. [Decisiones tomadas](#decisiones-tomadas)
8. [Automatización con Terraform](#automatización-con-terraform)
9. [Uso en el Sprint 2](#uso-en-el-sprint-2)
10. [A tener en cuenta en el Learner Lab](#a-tener-en-cuenta-en-el-learner-lab)

---

## Esquema

```mermaid
flowchart LR
    PC["💻 Nuestro PC<br/>(IP del instituto)"]
    Users["👥 Visitantes web"]
    Internet((Internet))
    subgraph VPC["VPC_Grupo-6_SURANT · 10.6.0.0/16"]
        IGW[IGW-G6]
        subgraph PUB["Subred-Publica-G6 · 10.6.1.0/24"]
            WEB["Servidor-Web_G6<br/>10.6.1.246<br/>EIP 107.21.220.201<br/>SG-Web-G6"]
            NAT["NAT-G6<br/>t3.nano"]
        end
        subgraph PRIV["Subred-Privada-G6 · 10.6.2.0/24"]
            INT["Servidor-Interno_G6<br/>10.6.2.10<br/>sin IP pública<br/>SG-Interno-G6"]
        end
    end
    Users -- "HTTP 80 / HTTPS 443" --> IGW
    PC -- "SSH 22" --> IGW
    Internet <--> IGW
    IGW <--> WEB
    WEB -- "SSH 22 · MariaDB 3306 · DNS 53" --> INT
    INT -- "salida a Internet<br/>(apt, Docker...)" --> NAT
    NAT --> IGW
```

- **Entrada desde Internet:** solo al servidor web (web pública y SSH desde la IP del instituto).
- **Entrada al servidor interno:** solo desde el servidor web.
- **Salida a Internet del servidor interno:** a través de la instancia `NAT-G6`, nunca directamente.

---

## Los dos servidores

| | Servidor web | Servidor interno |
|---|---|---|
| Nombre en AWS | `Servidor-Web_G6` | `Servidor-Interno_G6` |
| Hostname | `servidor-web-g6` | `servidor-interno-g6` |
| AMI | Ubuntu Server 24.04 LTS | Ubuntu Server 24.04 LTS |
| Tipo | `t3.micro` | `t3.micro` |
| Disco | 20 GiB gp3 | 20 GiB gp3 |
| Subred | `Subred-Publica-G6` (`10.6.1.0/24`) | `Subred-Privada-G6` (`10.6.2.0/24`) |
| IP privada | `10.6.1.246` | `10.6.2.10` (fija) |
| IP pública | IP elástica `107.21.220.201` (`EIP-Web-G6`) | Ninguna |
| Grupo de seguridad | `SG-Web-G6` (`sg-035fdec4709a1ec3f`) | `SG-Interno-G6` (`sg-0dbba7857a8cf4711`) |
| Par de claves | `vockey` (`labsuser.pem`) | `vockey` (`labsuser.pem`) |
| Función | WordPress (Docker) y **bastion** SSH | MariaDB y DNS interno (BIND9) |

**Servidor web.** Está en la subred pública con una **IP elástica**, para que su dirección no cambie cada vez que se para el laboratorio (WordPress guarda su URL y, si la IP cambia, la web deja de funcionar bien). Además de alojar la web, hace de **bastion**: es la única puerta para entrar por SSH al servidor interno.

**Servidor interno.** Está en la subred privada y **sin IP pública**, así que desde Internet no se puede llegar a él. Le fijamos la IP `10.6.2.10` porque va a ser el servidor DNS y la base de datos, y los demás tienen que saber siempre dónde está.

---

## Grupos de seguridad

### `SG-Web-G6` (servidor web)

| Tipo | Puerto | Origen | Motivo |
|---|---|---|---|
| HTTP | 80 | `0.0.0.0/0` | Web pública |
| HTTPS | 443 | `0.0.0.0/0` | Web pública segura |
| SSH | 22 | `213.0.87.121/32` | Administración solo desde el instituto |

Salida: todo el tráfico permitido.

AWS avisa de las reglas abiertas a `0.0.0.0/0`, pero en el 80 y el 443 es lo correcto porque la web tiene que ser accesible desde cualquier sitio. Lo delicado, el SSH, está limitado a la IP del instituto (desde otra red hay que cambiar temporalmente la regla a la IP propia, o la conexión da *timeout*).

### `SG-Interno-G6` (servidor interno)

| Tipo | Puerto | Origen | Motivo |
|---|---|---|---|
| SSH | 22 | `SG-Web-G6` | Entrar desde el bastion |
| MYSQL/Aurora | 3306 | `SG-Web-G6` | WordPress se conecta a MariaDB |
| DNS (UDP) | 53 | `SG-Web-G6` | Consultas DNS |
| DNS (TCP) | 53 | `SG-Web-G6` | Consultas DNS (transferencias y respuestas grandes) |

Salida: todo el tráfico permitido (sale por la NAT).

El origen de todas las reglas no es una IP sino **el propio grupo de seguridad del servidor web**. Así, si el servidor web cambia de IP privada, las reglas siguen funcionando, y ninguna otra máquina de la VPC (por ejemplo la NAT) puede conectarse. Solo están abiertos los puertos que hacen falta.

---

## Acceso por SSH

```
Mi PC ──SSH──> Servidor web (107.21.220.201) ──SSH──> Servidor interno (10.6.2.10)
```

**Servidor web**, directo con la IP elástica:

```powershell
ssh -i "$env:USERPROFILE\Downloads\labsuser.pem" ubuntu@107.21.220.201
```

**Servidor interno**, saltando por el servidor web. Hay dos formas, documentadas en [servidor-interno.md](servidor-interno.md#paso-3-acceso-por-el-bastion):

1. **ProxyCommand** (el comando que nos dio el profesor):

   ```powershell
   ssh -i labsuser.pem -o ProxyCommand="ssh -i labsuser.pem -W %h:%p ubuntu@107.21.220.201" ubuntu@10.6.2.10
   ```

2. **ProxyJump en `~/.ssh/config`**, para entrar solo con `ssh interno-g6`:

   ```
   Host web-g6
       HostName 107.21.220.201
       User ubuntu
       IdentityFile <RUTA_A>/labsuser.pem

   Host interno-g6
       HostName 10.6.2.10
       User ubuntu
       IdentityFile <RUTA_A>/labsuser.pem
       ProxyJump web-g6
   ```

En los dos casos la clave `labsuser.pem` **se queda en nuestro PC** y nunca se copia al servidor web: si alguien entrara en él, podría usarla para llegar al interno.

> Para no escribir el archivo a mano, la carpeta [`../ssh/`](../ssh/README.md) tiene un script (`configure-ssh.sh`) que genera los alias `surant-web` y `surant-interno` en `~/.ssh/config`.

---

## Qué se ha comprobado

| Comprobación | Dónde | Resultado esperado | Captura |
|---|---|---|---|
| `hostname -I` | Servidor web | `10.6.1.246` (subred pública) | [web-07-ssh.png](img/web-07-ssh.png) |
| `curl ifconfig.me` | Servidor web | `107.21.220.201` (su IP elástica) | [web-07-ssh.png](img/web-07-ssh.png) |
| `sudo apt update && sudo apt upgrade -y` | Servidor web | Se actualiza sin errores | [web-08-apt.png](img/web-08-apt.png) |
| `ssh interno-g6` | Nuestro PC | Entra al interno pasando por el web | [interno-06-ssh-proxyjump.png](img/interno-06-ssh-proxyjump.png) |
| `curl ifconfig.me` | Servidor interno | La IP pública de **la NAT**, no la del web | [interno-07-curl-nat.png](img/interno-07-curl-nat.png) |
| `sudo apt update && sudo apt upgrade -y` | Servidor interno | Se actualiza a través de la NAT | [interno-08-apt.png](img/interno-08-apt.png) |
| `ping 8.8.8.8` | Servidor interno | Responde | [interno-09-ping.png](img/interno-09-ping.png) |
| `nc -zv 10.6.2.10 22` | Servidor web | `succeeded` | [interno-10-nc-web.png](img/interno-10-nc-web.png) |
| `nc -zv -w 5 10.6.2.10 22` | Instancia NAT | `timed out` | [interno-11-nc-nat.png](img/interno-11-nc-nat.png) |

Las dos últimas pruebas demuestran que el grupo de seguridad funciona: la NAT está en la misma VPC, pero como no tiene `SG-Web-G6`, el servidor interno la rechaza.

La IP de la NAT que aparece en las capturas cambia en cada arranque del laboratorio, por eso no coincide entre capturas.

---

## Configuración común

En los dos servidores (y en la NAT) cambiamos el hostname para saber en qué máquina estamos sin mirar la IP, y configuramos cloud-init para que AWS no lo sobrescriba al reiniciar:

```bash
sudo hostnamectl set-hostname servidor-web-g6        # o servidor-interno-g6
echo "127.0.1.1 servidor-web-g6" | sudo tee -a /etc/hosts
echo "preserve_hostname: true" | sudo tee /etc/cloud/cloud.cfg.d/99-hostname.cfg
```

---

## Decisiones tomadas

- **IP elástica solo en el servidor web.** Es el único que necesita una dirección pública fija. La NAT no la necesita porque la ruta de la subred privada apunta a la instancia, no a su IP.
- **IP fija en el servidor interno (`10.6.2.10`).** Al ser el DNS y la base de datos, el resto de servicios lo buscan siempre en la misma dirección.
- **Grupo de seguridad como origen en vez de IPs.** Más robusto ante cambios de IP y más restrictivo: solo entra lo que tenga `SG-Web-G6`.
- **El bastion es el servidor web y no la NAT.** La NAT sirve para que el interno **salga** a Internet; el bastion sirve para que nosotros **entremos**. El enunciado pide que el interno solo acepte tráfico del servidor web, así que el bastion tiene que ser él. En un entorno real sería más seguro un bastion dedicado, para no depender de una máquina expuesta a Internet.
- **La clave nunca sale de nuestro PC.** Con `ProxyCommand`/`ProxyJump` no hace falta copiar `labsuser.pem` a ningún servidor.
- **20 GiB de disco** en ambos, porque van a ejecutar contenedores Docker.

---

## Automatización con Terraform

Todo lo anterior se hizo primero **a mano desde la consola de AWS**, para entender cada paso. Después lo pasamos a código en [`../terraform/`](../terraform/) para poder recrear la infraestructura entera si se borra el laboratorio:

| Archivo | Qué define |
|---|---|
| [`ec2.tf`](../terraform/ec2.tf) | Los dos servidores (AMI Ubuntu 24.04 más reciente de Canonical), la IP elástica y el hostname vía `user_data` |
| [`security_groups.tf`](../terraform/security_groups.tf) | `SG-NAT-G6`, `SG-Web-G6` y `SG-Interno-G6` con las mismas reglas que arriba |
| [`variables.tf`](../terraform/variables.tf) | CIDRs, IP fija del interno, IP de administración, tipo de instancia, clave `vockey`... |
| [`outputs.tf`](../terraform/outputs.tf) | IP elástica del web, IP privada del interno e IPs de la NAT |

```bash
cd INFRAESTRUCTURA/terraform
terraform output -raw web_elastic_ip
terraform output -raw interno_private_ip
```

> Si se recrea con Terraform, la IP elástica y las IPs privadas del servidor web y de la NAT serán distintas a las de esta documentación. La del interno sigue siendo `10.6.2.10`.

---

## Uso en el Sprint 2

Sobre estos dos servidores se despliegan los servicios Docker del Sprint 2 (ver [`../../SERVICIOS/`](../../SERVICIOS/README.md)):

| Servidor | Servicios | Puertos que usa del SG |
|---|---|---|
| Servidor web | WordPress | 80 / 443 desde Internet |
| Servidor interno | MariaDB y BIND9 (zona `surant.local`) | 3306 y 53 desde el servidor web |

---

## A tener en cuenta en el Learner Lab

- La **IP pública de la NAT cambia** en cada arranque del laboratorio. No afecta al funcionamiento, solo a lo que devuelve `curl ifconfig.me` desde el interno.
- Si la **NAT está apagada**, la ruta de la subred privada aparece como *Blackhole* y el servidor interno se queda sin Internet.
- La **IP elástica se cobra aunque la instancia esté parada**. Al terminar el proyecto hay que liberarla.
- Si el SSH al servidor web da *timeout* desde fuera del instituto, hay que añadir temporalmente la IP propia a la regla 22 de `SG-Web-G6`.
- **Nunca** se suben `labsuser.pem` ni otras claves al repositorio.

---

Detalle paso a paso: [servidor web](servidor-web.md) · [servidor interno](servidor-interno.md)
