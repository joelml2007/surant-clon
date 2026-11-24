variable "aws_region" {
  description = "Región de AWS (Learner Lab)"
  type        = string
  default     = "us-east-1"
}

variable "availability_zone" {
  description = "Zona de disponibilidad para ambas subredes"
  type        = string
  default     = "us-east-1a"
}

variable "vpc_cidr" {
  description = "Bloque CIDR de la VPC del Grupo 6"
  type        = string
  default     = "10.6.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR de la subred pública (DMZ)"
  type        = string
  default     = "10.6.1.0/24"
}

variable "private_subnet_cidr" {
  description = "CIDR de la subred privada"
  type        = string
  default     = "10.6.2.0/24"
}

variable "interno_private_ip" {
  description = "IP privada fija del servidor interno (DNS + MariaDB)"
  type        = string
  default     = "10.6.2.10"
}

variable "admin_cidr" {
  description = "IP pública autorizada para SSH (IP del instituto o tu IP actual en /32)"
  type        = string
  default     = "213.0.87.121/32"

  validation {
    condition     = can(cidrnetmask(var.admin_cidr))
    error_message = "admin_cidr debe ser un bloque CIDR IPv4 válido (ej. 213.0.87.121/32)."
  }
}

variable "key_name" {
  description = "Nombre del par de claves preexistente en Learner Lab"
  type        = string
  default     = "vockey"
}

variable "iam_instance_profile" {
  description = "Perfil IAM preexistente en Learner Lab"
  type        = string
  default     = "LabInstanceProfile"
}

variable "instance_type" {
  description = "Tipo único de instancia EC2 para NAT-G6, Servidor-Web_G6 y Servidor-Interno_G6"
  type        = string
  default     = "t3.micro"
}

variable "encrypt_ebs_volumes" {
  description = "Mantener en false en Learner Lab si la política IAM bloquea KMS; true en AWS estándar"
  type        = bool
  default     = false
}
