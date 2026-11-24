# MariaDB · T10

MariaDB corre en el servidor interno y escucha en `10.6.2.10:3306`, accesible desde el servidor web.

```bash
cp .env.example .env
sudo docker compose up -d
sudo docker compose ps
sudo docker exec mariadb-g6 healthcheck.sh --connect
```

El volumen `mariadb_data` conserva los datos entre reinicios.
