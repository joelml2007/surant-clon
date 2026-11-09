# T5 · Servidor web

Servidor Ubuntu en la subred pública. Es el que tendrá Docker con WordPress y, además, hace de **bastion** para entrar al servidor interno.

## Índice

1. [Resumen](#resumen)
2. [Paso 1: Grupo de seguridad](#paso-1-grupo-de-seguridad)
3. [Paso 2: Lanzar la instancia](#paso-2-lanzar-la-instancia)
4. [Paso 3: IP elástica](#paso-3-ip-elástica)
5. [Paso 4: Conectarme y comprobar](#paso-4-conectarme-y-comprobar)
6. [Paso 5: Nombre de la máquina](#paso-5-nombre-de-la-máquina)

---

## Resumen

| Dato | Valor |
|---|---|
| Nombre | `Servidor-Web_G6` |
| ID | `i-01429f92fd5da68e9` |
| AMI | Ubuntu Server 24.04 LTS |
| Tipo | `t3.micro` |
| Disco | 20 GiB gp3 |
| Subred | `Subred-Publica-G6` (`10.6.1.0/24`) |
| IP privada | `10.6.1.246` |
| IP elástica | `107.21.220.201` |
| Grupo de seguridad | `SG-Web-G6` (`sg-035fdec4709a1ec3f`) |

---

## Paso 1: Grupo de seguridad

Creé el grupo de seguridad `SG-Web-G6` en la VPC del proyecto. Los puertos 80 y 443 están abiertos a todo el mundo, porque es una web pública. El SSH solo se permite desde la IP del instituto, para que nadie más pueda intentar entrar.

| Tipo | Puerto | Origen | Descripción |
|---|---|---|---|
| HTTP | 80 | `0.0.0.0/0` | Web |
| HTTPS | 443 | `0.0.0.0/0` | Web segura |
| SSH | 22 | `213.0.87.121/32` | SSH desde el instituto |

La salida la dejé con todo el tráfico permitido.

![Grupo de seguridad SG-Web-G6](img/web-01-sg.png)

AWS avisa de que hay reglas de entrada abiertas a `0.0.0.0/0`. En este caso es lo correcto, porque el servidor web tiene que ser accesible desde cualquier sitio por HTTP y HTTPS. El SSH, que es lo delicado, lo dejé limitado a la IP del instituto.

Cuando trabajé desde otra red tuve que cambiar temporalmente la regla SSH a mi IP, porque si no la conexión daba *timeout*.

## Paso 2: Lanzar la instancia

Lancé el servidor web con Ubuntu Server 24.04 en la subred pública, con IP pública y el grupo de seguridad `SG-Web-G6`. Le puse 20 GB de disco porque va a tener Docker con WordPress. También le asigné el perfil de IAM `LabInstanceProfile`.

Configuración de red antes de lanzarla:

![Configuración de red del servidor web](img/web-02-red.png)

Una vez lanzada, la instancia está en la VPC del proyecto y en la subred pública, con la IP privada `10.6.1.246`:

![Servidor web lanzado](img/web-03-instancia.png)

## Paso 3: IP elástica

Le asigné una IP elástica al servidor web para que su IP pública no cambie cuando se para el laboratorio. Es importante porque WordPress guarda su dirección y, si cambia, la web deja de funcionar bien.

Primero la reservé en **EC2 → Direcciones IP elásticas → Asignar**, con la etiqueta `Name = EIP-Web-G6`:

![Asignar la IP elástica](img/web-04-eip-asignar.png)

Después la asocié a la instancia del servidor web con **Acciones → Asociar la dirección IP elástica**:

![Instancia elegida](img/web-05-eip-instancia.png)

![IP elástica asociada](img/web-06-eip-asociar.png)

La IP elástica se cobra también cuando la instancia está parada, así que al terminar el proyecto hay que liberarla.

## Paso 4: Conectarme y comprobar

Me conecté por SSH con la IP elástica y comprobé que el servidor tiene una IP privada de la subred pública (`10.6.1.x`) y que sale a Internet con su IP elástica. Después actualicé el sistema.

```powershell
ssh -i "$env:USERPROFILE\Downloads\labsuser.pem" ubuntu@107.21.220.201
```
```bash
hostname -I          # 10.6.1.246
curl ifconfig.me     # 107.21.220.201
sudo apt update && sudo apt upgrade -y
```

![Conexión SSH y comprobaciones](img/web-07-ssh.png)

![Actualización del sistema](img/web-08-apt.png)

## Paso 5: Nombre de la máquina

Le cambié el nombre a `servidor-web-g6` para saber en qué máquina estoy sin tener que mirar la IP. También añadí el nombre a `/etc/hosts` y configuré cloud-init para que AWS no lo cambie al reiniciar.

```bash
sudo hostnamectl set-hostname servidor-web-g6
echo "127.0.1.1 servidor-web-g6" | sudo tee -a /etc/hosts
echo "preserve_hostname: true" | sudo tee /etc/cloud/cloud.cfg.d/99-hostname.cfg
```

---

Siguiente: [servidor interno](servidor-interno.md), al que se entra usando este servidor como bastion.
