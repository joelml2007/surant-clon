# Docker · T9

Docker Engine y Docker Compose se gestionan mediante SSH. Esta automatización no requiere Terraform ni consulta su estado.

Primero configura los hosts locales como se indica en `INFRAESTRUCTURA/ssh/README.md`.

```bash
./SERVICIOS/docker/instalar-docker.sh surant-interno surant-web
./SERVICIOS/docker/desplegar-interno.sh surant-interno
./SERVICIOS/docker/desplegar-web.sh surant-web
```

También puedes ejecutar el wrapper completo:

```bash
./SERVICIOS/docker/deploy_servicios.sh \
  --internal-host surant-interno \
  --web-host surant-web
```

Los scripts aceptan cualquier alias SSH o nombre definido en `~/.ssh/config`; no son específicos de Terraform.
