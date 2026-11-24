# Acceso SSH independiente de Terraform

Terraform crea la infraestructura y permite consultar sus datos, pero no necesita SSH para trabajar.
Esta carpeta se ocupa solo del acceso desde tu equipo:

- IP pública/elástica del servidor web: punto de entrada directo.
- IP privada del servidor interno: solo puede alcanzarse desde el servidor web.
- Clave privada `labsuser.pem`: permanece en tu equipo y nunca se guarda en Git.

Los archivos SSH pueden seguir utilizándose aunque se elimine la carpeta Terraform.

## Cómo obtener las IPs

### AWS Academy

1. Abre **EC2 → Instances**.
2. Selecciona **Servidor-Web_G6**.
3. Copia su **Elastic IP** o **Public IPv4 address**.
4. Selecciona **Servidor-Interno**.
5. Copia su **Private IPv4 address**.

Normalmente los valores conocidos en este proyecto son `10.6.2.10` para el interno y una IP pública elástica asignada al servidor web.

### Terraform

Si todavía tienes Terraform disponible y el estado existe:

```bash
cd INFRAESTRUCTURA/terraform
terraform output -raw web_elastic_ip
terraform output -raw interno_private_ip
```

Terraform solo proporciona las IPs: no crea ni modifica `~/.ssh/config`.

## Archivos

- `config.example`: plantilla de los alias.
- `configure-ssh.sh`: genera o reemplaza los bloques `surant-web` y `surant-interno` en `~/.ssh/config`.

## Configuración interactiva

Desde la raíz del repositorio:

```bash
./INFRAESTRUCTURA/ssh/configure-ssh.sh
```

Si no escribes las tres opciones, el script te las preguntará. Para comprobar primero qué va a crear sin modificar tu equipo:

```bash
./INFRAESTRUCTURA/ssh/configure-ssh.sh --dry-run
```

## Configuración con argumentos

Es útil para scripts o para repetir exactamente los mismos valores:

```bash
./INFRAESTRUCTURA/ssh/configure-ssh.sh \
  --key /ruta/absoluta/labsuser.pem \
  --web-ip 203.0.113.10 \
  --internal-ip 10.6.2.10
```

## Pruebas

```bash
ssh surant-web
ssh surant-interno
ssh surant-interno 'hostname && ip -br addr'
```

El servidor interno se alcanza mediante `ProxyJump` a través del servidor web. Esta configuración no consulta ni modifica Terraform.
