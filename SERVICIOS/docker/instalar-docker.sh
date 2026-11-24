#!/usr/bin/env bash

set -euo pipefail

HOSTS=("$@")
if [[ ${#HOSTS[@]} -eq 0 ]]; then
    HOSTS=("surant-interno" "surant-web")
fi

for HOST in "${HOSTS[@]}"; do
    echo "[*] Configurando Docker en $HOST..."
    ssh "$HOST" bash -s <<'REMOTE_EOF'
set -euo pipefail

if command -v docker >/dev/null 2>&1; then
    sudo usermod -aG docker "$USER" 2>/dev/null || true
    echo "[✓] Docker ya está instalado: $(docker --version)"
    exit 0
fi

export DEBIAN_FRONTEND=noninteractive
sudo apt-get update -y
sudo apt-get install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] \
https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
| sudo tee /etc/apt/sources.list.d/docker.list >/dev/null

sudo apt-get update -y
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo usermod -aG docker "$USER"
sudo systemctl enable --now docker
echo "[✓] Docker instalado correctamente: $(docker --version)"
REMOTE_EOF
done
