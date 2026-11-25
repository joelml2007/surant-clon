# T11 · DNS interno (BIND9)

Servidor DNS del proyecto. Corre en un contenedor Docker con **BIND9** en el **servidor interno** (`10.6.2.10`) y resuelve los nombres internos de la VPC con el dominio `surant.local`. Lo que no es de `surant.local` lo reenvía a DNS públicos.

## Índice

1. [Resumen](#resumen)
2. [Archivos](#archivos)
3. [Configuración de BIND9](#configuración-de-bind9)
4. [Zonas](#zonas)
5. [Despliegue](#despliegue)
6. [Conflicto con systemd-resolved](#conflicto-con-systemd-resolved)
7. [Comprobaciones](#comprobaciones)
8. [Modificar una zona](#modificar-una-zona)
9. [Pendiente](#pendiente)

---

## Resumen

| Dato | Valor |
|---|---|
| Servidor | `Servidor-Interno_G6` (`10.6.2.10`) |
| Imagen | `ubuntu/bind9:latest` |
| Contenedor | `dns-g6` |
| Puertos | `53/udp` y `53/tcp` |
| Zona directa | `surant.local` |
| Zona inversa | `2.6.10.in-addr.arpa` (subred privada `10.6.2.0/24`) |
| Quién puede consultar | Toda la VPC (`10.6.0.0/16`) según BIND9; en la práctica solo el servidor web, por `SG-Interno-G6` |
| Reenviadores | `8.8.8.8`, `8.8.4.4`, `1.1.1.1` |
| Zona horaria | `Europe/Madrid` |
| Reinicio | `unless-stopped` |

```mermaid
flowchart LR
    WEB["Servidor web"] -- "¿db.surant.local?" --> DNS["dns-g6<br/>10.6.2.10:53"]
    DNS -- "10.6.2.10" --> WEB
    WEB -- "¿google.com?" --> DNS
    DNS -- "reenvía" --> FW["8.8.8.8 · 8.8.4.4 · 1.1.1.1"]
```

---

## Archivos

| Archivo | Montado en el contenedor como | Para qué |
|---|---|---|
| [`docker-compose.yml`](docker-compose.yml) | — | Define el contenedor, los puertos y los volúmenes |
| [`named.conf.options`](named.conf.options) | `/etc/bind/named.conf.options` | Opciones globales: quién consulta, reenviadores, DNSSEC |
| [`named.conf.local`](named.conf.local) | `/etc/bind/named.conf.local` | Declara las dos zonas |
| [`zonas/db.surant.local`](zonas/db.surant.local) | `/etc/bind/zones/db.surant.local` | Zona directa (nombre → IP) |
| [`zonas/db.2.6.10`](zonas/db.2.6.10) | `/etc/bind/zones/db.2.6.10` | Zona inversa (IP → nombre) |

Todos se montan en **solo lectura** (`:ro`): la configuración se cambia en el repositorio, no dentro del contenedor.

---

## Configuración de BIND9

### `named.conf.options`

| Opción | Valor | Por qué |
|---|---|---|
| `listen-on` | `any` | Escucha en todas las interfaces del contenedor |
| `listen-on-v6` | `none` | La VPC no usa IPv6 |
| `allow-query` | `10.6.0.0/16; localhost;` | Solo responde a la VPC del grupo 6; si algún día quedara expuesto, no serviría de resolvedor abierto |
| `forwarders` | `8.8.8.8; 8.8.4.4; 1.1.1.1;` | Los nombres de Internet se preguntan a Google y Cloudflare |
| `forward first` | — | Si los reenviadores no responden, intenta resolver por su cuenta |
| `dnssec-validation` | `no` | Desactivado para evitar errores en el laboratorio |
| `version` | `"not available"` | No revela la versión de BIND a quien la pregunte |

### `named.conf.local`

Declara las dos zonas como `master` (BIND9 es el servidor autoritativo):

```
zone "surant.local"         { type master; file "/etc/bind/zones/db.surant.local"; };
zone "2.6.10.in-addr.arpa"  { type master; file "/etc/bind/zones/db.2.6.10"; };
```

Usamos `.local` porque es un dominio que nunca existirá en Internet, así que no hay riesgo de chocar con un dominio real.

---

## Zonas

Las dos zonas tienen el mismo SOA: servidor primario `ns.surant.local`, contacto `admin.surant.local`, TTL de 7 días y serial `2025010101` (formato `AAAAMMDDNN`).

### Zona directa `surant.local`

| Nombre | Tipo | Valor | Qué es |
|---|---|---|---|
| `surant.local` | NS | `ns.surant.local.` | Servidor de nombres de la zona |
| `ns.surant.local` | A | `10.6.2.10` | El propio DNS |
| `interno.surant.local` | A | `10.6.2.10` | Servidor interno |
| `db.surant.local` | A | `10.6.2.10` | Base de datos |
| `web.surant.local` | A | `10.6.1.166` | Servidor web ⚠️ |
| `nat.surant.local` | A | `10.6.1.214` | Instancia NAT ⚠️ |
| `mariadb.surant.local` | CNAME | `db.surant.local.` | Alias de la base de datos |
| `dns.surant.local` | CNAME | `ns.surant.local.` | Alias del DNS |

⚠️ Las IPs de la subred pública **no son fijas**: cambian en cada despliegue con Terraform (por ejemplo, en el despliegue manual el servidor web tenía la `10.6.1.246`). Después de cada redespliegue hay que actualizarlas con:

```bash
cd INFRAESTRUCTURA/terraform
terraform output -raw web_private_ip
terraform output -raw nat_private_ip
```

Los servicios importantes (`db`, `ns`, `interno`) apuntan a `10.6.2.10`, que sí es fija, así que no se ven afectados.

### Zona inversa `2.6.10.in-addr.arpa`

| IP | Tipo | Nombre |
|---|---|---|
| `10.6.2.10` | PTR | `interno.surant.local.` |
| `10.6.2.10` | PTR | `db.surant.local.` |
| `10.6.2.10` | PTR | `ns.surant.local.` |

Solo cubre la subred privada. Como `10.6.2.10` tiene tres PTR, una consulta inversa puede devolver cualquiera de los tres nombres.

---

## Despliegue

Se despliega automáticamente con [`../docker/desplegar-interno.sh`](../docker/README.md#desplegar-internosh), que copia los archivos a `~/servicios/dns`, libera el puerto 53 y levanta el contenedor.

A mano, en el servidor interno:

```bash
cd ~/servicios/dns
sudo docker compose up -d
sudo docker compose ps
sudo docker compose logs     # debe cargar las dos zonas sin errores
```

---

## Conflicto con systemd-resolved

Ubuntu 24.04 trae `systemd-resolved`, que tiene un DNS local escuchando en `127.0.0.53:53`. Con él activo, Docker no puede publicar el puerto 53 y el contenedor no arranca (`address already in use`).

El script de despliegue lo soluciona así:

```bash
sudo mkdir -p /etc/systemd/resolved.conf.d/
printf "[Resolve]\nDNSStubListener=no\n" | sudo tee /etc/systemd/resolved.conf.d/bind9.conf
sudo ln -sf /run/systemd/resolve/resolv.conf /etc/resolv.conf
sudo systemctl restart systemd-resolved
```

1. Desactiva solo el *stub listener* (el que ocupa el 53); `systemd-resolved` sigue funcionando.
2. Apunta `/etc/resolv.conf` al archivo con los DNS reales de la VPC (el resolvedor de AWS), porque el antiguo apuntaba a `127.0.0.53`, que ya no existe. Así el propio servidor interno sigue pudiendo resolver nombres para `apt` o `docker pull`.

---

## Comprobaciones

Las pruebas se hacen **desde el servidor web**, que es el que tiene permiso en `SG-Interno-G6` para el puerto 53.

```bash
ssh surant-web

# Zona directa
dig @10.6.2.10 db.surant.local +short          # 10.6.2.10
dig @10.6.2.10 interno.surant.local +short     # 10.6.2.10
dig @10.6.2.10 mariadb.surant.local +short     # db.surant.local. → 10.6.2.10
dig @10.6.2.10 surant.local NS +short          # ns.surant.local.

# Zona inversa
dig @10.6.2.10 -x 10.6.2.10 +short             # interno / db / ns.surant.local.

# Reenvío a Internet
dig @10.6.2.10 google.com +short               # IPs de Google

# También por TCP
dig @10.6.2.10 db.surant.local +tcp +short     # 10.6.2.10
```

En el servidor interno:

```bash
sudo docker ps --filter name=dns-g6                 # Up
sudo ss -tulpn | grep ":53 "                        # docker-proxy en 53 tcp y udp
sudo docker exec dns-g6 named-checkconf             # sin salida = configuración correcta
sudo docker exec dns-g6 named-checkzone surant.local /etc/bind/zones/db.surant.local
sudo docker exec dns-g6 named-checkzone 2.6.10.in-addr.arpa /etc/bind/zones/db.2.6.10
```

---

## Modificar una zona

1. Editar el archivo de la zona en el repositorio (`zonas/db.surant.local` o `zonas/db.2.6.10`).
2. **Subir el serial** (por ejemplo `2025010101` → `2025010102`). Si no se cambia, los servidores que tengan la zona en caché no se enteran del cambio.
3. Volver a desplegar y reiniciar el contenedor:

   ```bash
   ./SERVICIOS/docker/desplegar-interno.sh surant-interno
   ssh surant-interno 'cd ~/servicios/dns && sudo docker compose restart'
   ```

4. Comprobar con `named-checkzone` y `dig`.

---

## Pendiente

- Hacer que los servidores **usen** este DNS por defecto (ahora usan el resolvedor de AWS y hay que indicar `@10.6.2.10` en cada consulta). Se puede hacer con un *DHCP options set* de la VPC o configurando `systemd-resolved` en cada servidor.
- Añadir la zona inversa de la subred pública (`1.6.10.in-addr.arpa`).
- Fijar las IPs privadas del servidor web y de la NAT en Terraform para no tener que actualizar la zona tras cada despliegue.
