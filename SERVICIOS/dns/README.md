# DNS · T11

BIND9 resuelve la zona interna `surant.local` y la zona inversa `2.6.10.in-addr.arpa`.

```bash
sudo docker compose up -d
sudo docker compose ps
dig @10.6.2.10 db.surant.local +short
```
