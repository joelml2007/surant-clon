# T4 · VPC, subredes, IGW, NAT y rutas

En esta parte creé la red del proyecto en AWS (Learner Lab, región `us-east-1`): una VPC propia con una subred pública y otra privada, un Internet Gateway, una instancia NAT para dar salida a la subred privada y las tablas de rutas.

## Índice

1. [Direccionamiento](#direccionamiento)
2. [Esquema de la red](#esquema-de-la-red)
3. [Recursos creados](#recursos-creados)
4. [Paso 1: Crear la VPC](#paso-1-crear-la-vpc)
5. [Paso 2: Crear las subredes](#paso-2-crear-las-subredes)
6. [Paso 3: Crear el Internet Gateway](#paso-3-crear-el-internet-gateway)
7. [Paso 4: Tabla de rutas pública](#paso-4-tabla-de-rutas-pública)
8. [Paso 5: IP pública automática en la subred pública](#paso-5-ip-pública-automática-en-la-subred-pública)
9. [Paso 6: Grupo de seguridad de la instancia NAT](#paso-6-grupo-de-seguridad-de-la-instancia-nat)
10. [Paso 7: Lanzar la instancia NAT](#paso-7-lanzar-la-instancia-nat)
11. [Paso 8: Desactivar la comprobación de origen/destino](#paso-8-desactivar-la-comprobación-de-origendestino)
12. [Paso 9: Configurar el NAT dentro de la instancia](#paso-9-configurar-el-nat-dentro-de-la-instancia)
13. [Paso 10: Tabla de rutas privada](#paso-10-tabla-de-rutas-privada)
14. [Paso 11: Instancia NAT o NAT Gateway](#paso-11-instancia-nat-o-nat-gateway)
15. [Comprobación](#comprobación)

---

## Direccionamiento

Nuestro grupo es el **6**, así que el esquema `10.X.0.0/16` queda así:

| Recurso | CIDR |
|---|---|
| VPC | `10.6.0.0/16` |
| Subred pública | `10.6.1.0/24` |
| Subred privada | `10.6.2.0/24` |

## Esquema de la red

```mermaid
flowchart TB
    Internet((Internet))
    subgraph VPC["VPC_Grupo-6_SURANT · 10.6.0.0/16"]
        IGW[IGW-G6]
        subgraph PUB["Subred-Publica-G6 · 10.6.1.0/24"]
            NAT["NAT-G6<br/>t3.nano"]
            WEB["Servidor web"]
        end
        subgraph PRIV["Subred-Privada-G6 · 10.6.2.0/24"]
            INT["Servidor interno<br/>10.6.2.10"]
        end
    end
    Internet <--> IGW
    IGW <--> PUB
    INT -- "0.0.0.0/0 → NAT" --> NAT
```

- **RT-Publica-G6** (subred pública): `10.6.0.0/16 → local` y `0.0.0.0/0 → IGW-G6`
- **RT-Privada-G6** (subred privada): `10.6.0.0/16 → local` y `0.0.0.0/0 → NAT-G6`

## Recursos creados

| Recurso | Nombre | ID |
|---|---|---|
| VPC | `VPC_Grupo-6_SURANT` | `vpc-076d3d843530abf7b` |
| Subred pública | `Subred-Publica-G6` | `subnet-0856b59f938124a9c` |
| Subred privada | `Subred-Privada-G6` | `subnet-01b30673eaabed1f0` |
| Internet Gateway | `IGW-G6` | `igw-0a6f4a6d9c37625f5` |
| Tabla de rutas pública | `RT-Publica-G6` | `rtb-0f5517ab530d17e89` |
| Tabla de rutas privada | `RT-Privada-G6` | `rtb-08ad18478d60cb3c1` |
| Tabla de rutas principal | — | `rtb-0640d72709b78a61f` |
| Grupo de seguridad NAT | `SG-NAT-G6` | `sg-053aa0eee4b10b085` |
| Instancia NAT | `NAT-G6` | `i-0ca852fb0a56d71f1` (IP privada `10.6.1.56`) |

---

## Paso 1: Crear la VPC

En **VPC → Sus VPC → Crear VPC** elegí "Solo la VPC" y la configuré así:

| Campo | Valor |
|---|---|
| Etiqueta de nombre | `VPC_Grupo-6_SURANT` |
| CIDR IPv4 | `10.6.0.0/16` |
| CIDR IPv6 | Sin bloque de CIDR IPv6 |
| Tenencia | Predeterminado |

Elegí "Solo la VPC" en vez de "VPC y más" para crear yo cada parte a mano y ver para qué sirve cada una.

![VPC creada](img/01-vpc-creada.png)

## Paso 2: Crear las subredes

En **Subredes → Crear subred** elegí mi VPC y creé las dos subredes en la zona `us-east-1a`:

| Nombre | CIDR |
|---|---|
| `Subred-Publica-G6` | `10.6.1.0/24` |
| `Subred-Privada-G6` | `10.6.2.0/24` |

Las subredes sin nombre que salen en la lista son las de la VPC por defecto de AWS (`172.31.x.x`), no las toqué.

![Subredes creadas](img/02-subredes.png)

En este momento las dos subredes son iguales. Lo que hace que una sea pública y la otra privada son las tablas de rutas de los siguientes pasos.

## Paso 3: Crear el Internet Gateway

En **Puertas de enlace de Internet → Crear** creé `IGW-G6` y luego, en **Acciones → Asociar a la VPC**, lo conecté a mi VPC. El estado pasa a **Attached**.

![Internet Gateway asociado a la VPC](img/03-igw-asociado.png)

El Internet Gateway es la puerta de entrada y salida entre la VPC e Internet.

## Paso 4: Tabla de rutas pública

Creé la tabla `RT-Publica-G6` en mi VPC y en **Rutas → Editar rutas** añadí la ruta `0.0.0.0/0` hacia el Internet Gateway:

| Destino | Destino (target) |
|---|---|
| `10.6.0.0/16` | local |
| `0.0.0.0/0` | `IGW-G6` |

![Rutas de la tabla pública](img/04-rt-publica-rutas.png)

Después, en **Asociaciones de subredes**, asocié la tabla a `Subred-Publica-G6`. La subred privada se queda de momento en la tabla principal, que solo tiene la ruta local.

![Asociación de la tabla pública con la subred pública](img/05-rt-publica-asociacion.png)

Lo que hace pública a una subred es esta ruta `0.0.0.0/0` hacia el Internet Gateway.

## Paso 5: IP pública automática en la subred pública

En la subred pública, **Acciones → Editar la configuración de la subred**, activé la asignación automática de la dirección IPv4 pública. Así las instancias que lance aquí tienen IP pública sin asignarla a mano.

![Asignación automática de IP pública activada](img/06-subred-publica-ip-auto.png)

## Paso 6: Grupo de seguridad de la instancia NAT

Creé el grupo de seguridad `SG-NAT-G6` para la instancia NAT. Solo deja entrar el tráfico de la subred privada, que es lo que tiene que reenviar, y el SSH desde mi IP para poder configurarla.

| Tipo | Origen | Para qué |
|---|---|---|
| Todo el tráfico | `10.6.2.0/24` | Recibir el tráfico de la subred privada para sacarlo a Internet |
| SSH (22) | `213.0.87.121/32` | Conectarme yo para configurarla |

La salida la dejé como viene (todo el tráfico a `0.0.0.0/0`), porque la NAT tiene que poder ir a cualquier sitio de Internet.

![Grupo de seguridad SG-NAT-G6](img/07-sg-nat.png)

## Paso 7: Lanzar la instancia NAT

En **EC2 → Lanzar instancia** creé la instancia NAT:

| Campo | Valor |
|---|---|
| Nombre | `NAT-G6` |
| AMI | Ubuntu Server 24.04 LTS |
| Tipo | `t3.nano` |
| Par de claves | `vockey` |
| Subred | `Subred-Publica-G6` |
| IP pública automática | Habilitar |
| Grupo de seguridad | `SG-NAT-G6` |

![Configuración de la instancia NAT](img/08-nat-configuracion.png)

![Instancia NAT lanzada](img/09-nat-lanzada.png)

Usé una instancia `t3.nano` en vez de un NAT Gateway porque es mucho más barata (ver [Paso 11](#paso-11-instancia-nat-o-nat-gateway)).

## Paso 8: Desactivar la comprobación de origen/destino

Seleccioné `NAT-G6` → **Acciones → Redes → Cambiar la comprobación de origen/destino** y marqué **Detener**.

Desactivé la comprobación de origen/destino porque, si no, AWS descarta el tráfico que no va dirigido a la propia instancia y no podría hacer de NAT.

![Comprobación de origen/destino detenida](img/10-nat-origen-destino.png)

## Paso 9: Configurar el NAT dentro de la instancia

### 9.1 Descargar la clave

En el Learner Lab, en **AWS Details**, descargué la clave con **Download PEM** (`labsuser.pem`).

![Descargar la clave PEM](img/11-descargar-pem.png)

### 9.2 Conectarme por SSH

Me conecté por SSH a la instancia NAT desde PowerShell, usando la clave `labsuser.pem` del Learner Lab. Antes tuve que quitar los permisos heredados de la clave, porque si no SSH no la acepta.

```powershell
icacls "$env:USERPROFILE\Downloads\labsuser.pem" /inheritance:r
icacls "$env:USERPROFILE\Downloads\labsuser.pem" /grant:r "$($env:USERNAME):(R)"
ssh -i "$env:USERPROFILE\Downloads\labsuser.pem" ubuntu@IP_PUBLICA_NAT
```

Con `ip -br addr` comprobé que la interfaz se llama `ens5` y tiene la IP `10.6.1.56`, de la subred pública.

![Conexión SSH a la instancia NAT](img/12-nat-ssh.png)

La IP pública de la NAT cambia cada vez que se arranca el laboratorio, porque no tiene IP elástica. No pasa nada, porque la ruta de la subred privada apunta a la instancia y no a su IP.

### 9.3 Activar el reenvío de paquetes

Activé el reenvío de paquetes para que la instancia pueda pasar tráfico de una red a otra, como un router. Lo guardé en `/etc/sysctl.d` para que no se pierda al reiniciar.

```bash
echo 'net.ipv4.ip_forward=1' | sudo tee /etc/sysctl.d/99-nat.conf
sudo sysctl -p /etc/sysctl.d/99-nat.conf
sysctl net.ipv4.ip_forward
```

![ip_forward activado](img/13-nat-ip-forward.png)

### 9.4 Regla MASQUERADE

Añadí una regla MASQUERADE con iptables. Así todo lo que sale de la VPC hacia Internet lleva la IP de la instancia NAT, y las respuestas vuelven a ella.

```bash
sudo iptables -t nat -A POSTROUTING -o ens5 -s 10.6.0.0/16 -j MASQUERADE
sudo iptables -t nat -L POSTROUTING -n -v
```

![Regla MASQUERADE](img/14-nat-masquerade.png)

### 9.5 Hacer la regla permanente

Instalé `iptables-persistent` para que la regla se cargue sola al arrancar. Esto es importante en el Learner Lab, porque las instancias se paran cada vez que termina la sesión.

```bash
sudo apt update && sudo apt install -y iptables-persistent
```

![Instalación de iptables-persistent](img/15-nat-instalar-persistent.png)

Durante la instalación pregunta si quiero guardar las reglas actuales. Respondí **Yes**:

![Guardar las reglas IPv4](img/16-nat-guardar-reglas.png)

Comprobé que la regla está guardada en `/etc/iptables/rules.v4`:

```bash
cat /etc/iptables/rules.v4
```

![Contenido de rules.v4](img/17-nat-rules-v4.png)

### 9.6 Nombre de la máquina

Para reconocer la NAT en la terminal le cambié el nombre a `nat-g6`:

```bash
sudo hostnamectl set-hostname nat-g6
echo "127.0.1.1 nat-g6" | sudo tee -a /etc/hosts
echo "preserve_hostname: true" | sudo tee /etc/cloud/cloud.cfg.d/99-hostname.cfg
```

## Paso 10: Tabla de rutas privada

Creé la tabla `RT-Privada-G6` en mi VPC, le añadí la ruta `0.0.0.0/0` hacia la instancia `NAT-G6` y la asocié a `Subred-Privada-G6`.

| Destino | Destino (target) |
|---|---|
| `10.6.0.0/16` | local |
| `0.0.0.0/0` | `NAT-G6` (aparece como su interfaz `eni-0370f826f1ad6cf77`) |

Creé una tabla de rutas para la subred privada con la ruta por defecto hacia la instancia NAT, no hacia el Internet Gateway. Así los servidores privados pueden salir a Internet, pero desde fuera nadie puede iniciar una conexión con ellos. No usé la tabla principal, para que se quede solo con la ruta local y cualquier subred nueva que no se asocie quede aislada.

![Tabla de rutas privada](img/18-rt-privada.png)

Si la instancia NAT está apagada, esta ruta aparece como *Blackhole* y la subred privada se queda sin Internet hasta que se vuelve a encender.

## Paso 11: Instancia NAT o NAT Gateway

En este proyecto usé una instancia EC2 como NAT en vez de un NAT Gateway, porque es mucho más barata. Estas son las diferencias principales:

| | Instancia NAT (EC2) | NAT Gateway |
|---|---|---|
| Quién la gestiona | Yo: sistema, actualizaciones, iptables | AWS |
| Coste | Muy bajo (`t3.nano`) | Más alto: por hora y por GB procesado |
| Disponibilidad | Si la instancia se cae, se corta la salida | Alta disponibilidad dentro de la zona |
| Rendimiento | Depende del tipo de instancia | Escala solo |
| Security Groups | Sí | No (solo NACL) |
| Configuración | Desactivar origen/destino, `ip_forward`, iptables | Ninguna |
| Otros usos | Puede hacer de bastion | Solo NAT |

Para un proyecto pequeño o de pruebas compensa la instancia NAT por el precio. En producción, el NAT Gateway es más fiable porque no depende de una sola máquina que tengas que mantener tú.

---

## Comprobación

Que la NAT funciona lo comprobé desde el servidor interno, que está en la subred privada y no tiene IP pública: `curl ifconfig.me` devuelve la IP pública de la NAT, y `apt update` y `ping 8.8.8.8` funcionan. Está documentado en [servidor-interno.md](../ec2/servidor-interno.md#paso-4-salida-a-internet-por-la-nat).
