resource "aws_instance" "nat" {
  ami                         = data.aws_ami.ubuntu_2404.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.publica.id
  vpc_security_group_ids      = [aws_security_group.nat.id]
  key_name                    = var.key_name
  associate_public_ip_address = true
  source_dest_check           = false

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = var.encrypt_ebs_volumes
  }

  user_data = <<-EOF
    #!/bin/bash
    set -euo pipefail

    # 1. Hostname persistente
    hostnamectl set-hostname nat-g6
    grep -q "127.0.1.1 nat-g6" /etc/hosts || echo "127.0.1.1 nat-g6" >> /etc/hosts
    echo "preserve_hostname: true" > /etc/cloud/cloud.cfg.d/99-hostname.cfg

    # 2. Activar reenvio de paquetes IPv4 persistente
    echo "net.ipv4.ip_forward=1" > /etc/sysctl.d/99-nat.conf
    sysctl -p /etc/sysctl.d/99-nat.conf

    # 3. Detectar interfaz por defecto (ens5 en t3, eth0 en t2) y aplicar MASQUERADE
    IFACE=$(ip route show default | awk '{print $5; exit}')
    iptables -t nat -C POSTROUTING -o "$IFACE" -s ${var.private_subnet_cidr} -j MASQUERADE 2>/dev/null || \
      iptables -t nat -A POSTROUTING -o "$IFACE" -s ${var.private_subnet_cidr} -j MASQUERADE

    # 4. Guardar reglas de forma persistente (sin prompts interactivos)
    export DEBIAN_FRONTEND=noninteractive
    apt-get update -y
    apt-get install -y iptables-persistent
    netfilter-persistent save
  EOF

  tags = {
    Name = "NAT-G6"
  }
}
