# Acceso a los servidores mediante SSH

Esta guía explica cómo conectarse desde el equipo local a los servidores del proyecto. El servidor web tiene acceso público y actúa como bastion para llegar al servidor interno, que solo tiene una dirección IP privada.

```text
Equipo local ── SSH ──> Servidor web ── ProxyJump/SSH ──> Servidor interno
```

La conexión al servidor interno se encamina automáticamente a través del servidor web. No es necesario copiar la clave privada a ninguno de los servidores.

## Requisitos

- Un cliente OpenSSH instalado y accesible desde una terminal.
- La clave privada `.pem` proporcionada para las instancias.
- La dirección pública o elástica del servidor web.
- La dirección privada del servidor interno.
- Acceso de red permitido por los grupos de seguridad de AWS.

El usuario configurado para ambas instancias es `ubuntu`. En el despliegue de Terraform, SSH al servidor web y a NAT se permite desde cualquier IPv4 (`0.0.0.0/0`); esto expone el puerto 22 a todo Internet. El servidor interno no tiene IP pública y solo permite SSH desde el grupo de seguridad del servidor web.

En la consola, ve a **EC2 → Instances**, selecciona la instancia y abre **Security → Inbound rules**.

La captura del servidor web muestra la regla del montaje manual original, que estaba limitada a la IP del instituto. Después de desplegar con Terraform, la regla debe mostrar `0.0.0.0/0`.

![Regla SSH del grupo del servidor web en el montaje manual original](./img/req_1.png)

![Regla SSH del grupo del servidor interno: puerto 22 permitido desde el grupo del servidor web](./img/req_2.png)

## 1. Localizar las direcciones de los servidores

En AWS Academy, abre **EC2 → Instances** y consulta los detalles de cada instancia:

1. En **Servidor-Web_G6**, copia la **Elastic IP** o, si no aparece, la **Public IPv4 address**.
![Direccion pública del servidor web](./img/03-direcciones-instancias-web.png)

2. En **Servidor-Interno**, copia la **Private IPv4 address**.
![Direccion privada del servidor interno](./img/03-direcciones-instancias-interno.png)

La dirección privada solo es accesible desde la red de la VPC; por eso la conexión al servidor interno pasa por el servidor web.

## 2. Preparar la clave privada

Guarda el archivo `.pem` en una ubicación local segura. No lo subas al repositorio, no lo compartas y no lo copies a las instancias.

El script de esta guía establece los permisos de la clave en `400` (solo lectura para su propietario). También crea `~/.ssh` con permisos `700` y el archivo `~/.ssh/config` con permisos `600` cuando escribe la configuración.

## 3. Crear los alias SSH

Desde la raíz del repositorio, ejecuta el asistente:

```bash
./INFRAESTRUCTURA/ssh/configure-ssh.sh
```

El asistente solicita, paso a paso:

1. La ruta absoluta al archivo `.pem`.
2. La IP pública o elástica del servidor web.
3. La IP privada del servidor interno.

Al terminar, guarda los alias `surant-web` y `surant-interno` en `~/.ssh/config`. Si ya existían, reemplaza solo esos dos bloques y conserva los demás hosts. También ajusta los permisos de la clave a `400`.

![Ejecución del asistente de configuración SSH](./img/04-asistente-configure-ssh.png)

### Configuración manual

Como alternativa, copia los bloques de [`config.example`](config.example) en `~/.ssh/config` y reemplaza los marcadores por las direcciones y la ruta absoluta de tu clave. Si el archivo ya contiene otros hosts, conserva su contenido y añade estos bloques al final.

La parte importante es `ProxyJump surant-web`: indica a OpenSSH que, para alcanzar `surant-interno`, debe abrir primero una conexión al servidor web.

![Bloques surant-web y surant-interno en el archivo ~/.ssh/config](./img/05-config-ssh.png)

## 4. Conectarse y comprobar el acceso

Con los alias configurados, conecta al servidor web:

```bash
ssh surant-web
```

Y al servidor interno:

```bash
ssh surant-interno
```

La segunda conexión usa automáticamente el servidor web como salto intermedio. Para comprobar desde el interno el nombre del equipo y sus interfaces de red:

```bash
ssh surant-interno 'hostname && ip -br addr'
```

La primera vez, OpenSSH puede preguntar si confías en la identidad del servidor. Comprueba que estás conectando con la instancia esperada antes de aceptar. Para terminar una sesión, ejecuta `exit`.

![Conexión SSH a los servidores web e interno y comprobación del servidor interno](./img/06-conexion-servidores.png)

## Solución de problemas

| Síntoma | Qué comprobar |
|---|---|
| `Connection timed out` al conectar con `surant-web` | Que la IP pública/elástica sea correcta, que la instancia esté encendida y que el grupo de seguridad permita SSH desde tu IP pública actual. |
| `Connection timed out` al conectar con `surant-interno` | Que la IP privada sea correcta, que ambas instancias estén en la misma red y que el grupo de seguridad interno permita SSH desde el grupo del servidor web. |
| `Permission denied (publickey)` | Que la clave corresponda a las instancias y que el usuario sea `ubuntu`. Revisa también que `IdentityFile` apunte al archivo `.pem` correcto. |
| `Identity file ... not accessible` | Que la ruta de la clave exista y que tu usuario pueda leerla. Vuelve a ejecutar el script con la ruta correcta. |
| El alias no usa la configuración esperada | Revisa que los bloques `Host surant-web` y `Host surant-interno` estén en `~/.ssh/config` y que no haya otros bloques con esos mismos nombres. |

No soluciones los errores abriendo SSH a todo Internet. Limita la regla del servidor web a tu IP pública y conserva el acceso al servidor interno a través del servidor web.
