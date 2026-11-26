# =========================================================
# 1. SG-NAT-G6 (Instancia NAT)
# =========================================================
resource "aws_security_group" "nat" {
  name        = "SG-NAT-G6"
  description = "Recibe trafico de Subred-Privada-G6 y SSH de administracion"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "SG-NAT-G6"
  }
}

resource "aws_vpc_security_group_ingress_rule" "nat_from_private" {
  security_group_id = aws_security_group.nat.id
  cidr_ipv4         = var.private_subnet_cidr
  ip_protocol       = "-1"
  description       = "Todo el trafico desde la subred privada para salida a Internet"
}

resource "aws_vpc_security_group_ingress_rule" "nat_ssh" {
  security_group_id = aws_security_group.nat.id
  cidr_ipv4         = var.admin_cidr
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
  description       = "SSH de administracion desde cualquier IPv4"
}

resource "aws_vpc_security_group_egress_rule" "nat_all_out" {
  security_group_id = aws_security_group.nat.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
  description       = "Todo el trafico saliente"
}

# =========================================================
# 2. SG-Web-G6 (Servidor Web / Bastion)
# =========================================================
resource "aws_security_group" "web" {
  name        = "SG-Web-G6"
  description = "HTTP/HTTPS publico y SSH desde cualquier IPv4"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "SG-Web-G6"
  }
}

resource "aws_vpc_security_group_ingress_rule" "web_http" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  description       = "Web"
}

resource "aws_vpc_security_group_ingress_rule" "web_https" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
  description       = "Web segura"
}

resource "aws_vpc_security_group_ingress_rule" "web_ssh" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = var.admin_cidr
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
  description       = "SSH desde cualquier IPv4"
}

resource "aws_vpc_security_group_egress_rule" "web_all_out" {
  security_group_id = aws_security_group.web.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
  description       = "Todo el trafico saliente"
}

# =========================================================
# 3. SG-Interno-G6 (Servidor Interno: MariaDB + DNS)
# =========================================================
resource "aws_security_group" "interno" {
  name        = "SG-Interno-G6"
  description = "Acepta conexiones unicamente desde SG-Web-G6"
  vpc_id      = aws_vpc.main.id

  tags = {
    Name = "SG-Interno-G6"
  }
}

resource "aws_vpc_security_group_ingress_rule" "interno_ssh" {
  security_group_id            = aws_security_group.interno.id
  referenced_security_group_id = aws_security_group.web.id
  from_port                    = 22
  to_port                      = 22
  ip_protocol                  = "tcp"
  description                  = "SSH desde el bastion"
}

resource "aws_vpc_security_group_ingress_rule" "interno_mariadb" {
  security_group_id            = aws_security_group.interno.id
  referenced_security_group_id = aws_security_group.web.id
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
  description                  = "MariaDB"
}

resource "aws_vpc_security_group_ingress_rule" "interno_dns_udp" {
  security_group_id            = aws_security_group.interno.id
  referenced_security_group_id = aws_security_group.web.id
  from_port                    = 53
  to_port                      = 53
  ip_protocol                  = "udp"
  description                  = "DNS UDP"
}

resource "aws_vpc_security_group_ingress_rule" "interno_dns_tcp" {
  security_group_id            = aws_security_group.interno.id
  referenced_security_group_id = aws_security_group.web.id
  from_port                    = 53
  to_port                      = 53
  ip_protocol                  = "tcp"
  description                  = "DNS TCP"
}

resource "aws_vpc_security_group_egress_rule" "interno_all_out" {
  security_group_id = aws_security_group.interno.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
  description       = "Salida a Internet a traves de NAT-G6"
}
