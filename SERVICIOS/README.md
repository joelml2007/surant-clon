# Servicios · Sprint 2

Esta carpeta contiene la configuración de Docker Compose de los servicios desplegados en los dos servidores EC2.

| Carpeta | Servidor | Servicios |
|---|---|---|
| `docker/` | Ambos | Instalación de Docker y despliegue automatizado |
| `mariadb/` | Servidor interno (`10.6.2.10`) | MariaDB |
| `dns/` | Servidor interno (`10.6.2.10`) | BIND9 |
| `wordpress/` | Servidor web (`10.6.1.10`) | WordPress |

## Arranque

Instala Docker en ambos servidores y copia/despliega las composiciones:

```bash
./SERVICIOS/docker/deploy_servicios.sh
```

En el servidor interno:

```bash
cd ~/servicios/mariadb && sudo docker compose up -d
cd ~/servicios/dns && sudo docker compose up -d
```

En el servidor web:

```bash
cd ~/wordpress && sudo docker compose up -d
```
