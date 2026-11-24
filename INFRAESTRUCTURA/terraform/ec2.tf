data "aws_ami" "ubuntu_2404" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }
}

# =========================================================
# Servidor Web / Bastion (Subred Pública + Elastic IP)
# =========================================================
resource "aws_instance" "web" {
  ami                         = data.aws_ami.ubuntu_2404.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.publica.id
  vpc_security_group_ids      = [aws_security_group.web.id]
  key_name                    = var.key_name
  iam_instance_profile        = var.iam_instance_profile
  associate_public_ip_address = true

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = var.encrypt_ebs_volumes
  }

  user_data = <<-EOF
    #!/bin/bash
    set -euo pipefail
    hostnamectl set-hostname servidor-web-g6
    grep -q "127.0.1.1 servidor-web-g6" /etc/hosts || echo "127.0.1.1 servidor-web-g6" >> /etc/hosts
    echo "preserve_hostname: true" > /etc/cloud/cloud.cfg.d/99-hostname.cfg
  EOF

  tags = {
    Name = "Servidor-Web_G6"
  }
}

resource "aws_eip" "web" {
  domain     = "vpc"
  depends_on = [aws_internet_gateway.igw]

  tags = {
    Name = "EIP-Web-G6"
  }
}

resource "aws_eip_association" "web" {
  instance_id   = aws_instance.web.id
  allocation_id = aws_eip.web.id
}

# =========================================================
# Servidor Interno (Subred Privada, IP fija 10.6.2.10)
# =========================================================
resource "aws_instance" "interno" {
  ami                         = data.aws_ami.ubuntu_2404.id
  instance_type               = var.instance_type
  subnet_id                   = aws_subnet.privada.id
  private_ip                  = var.interno_private_ip
  vpc_security_group_ids      = [aws_security_group.interno.id]
  key_name                    = var.key_name
  associate_public_ip_address = false

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = var.encrypt_ebs_volumes
  }

  user_data = <<-EOF
    #!/bin/bash
    set -euo pipefail
    hostnamectl set-hostname servidor-interno-g6
    grep -q "127.0.1.1 servidor-interno-g6" /etc/hosts || echo "127.0.1.1 servidor-interno-g6" >> /etc/hosts
    echo "preserve_hostname: true" > /etc/cloud/cloud.cfg.d/99-hostname.cfg
  EOF

  tags = {
    Name = "Servidor-Interno_G6"
  }
}
