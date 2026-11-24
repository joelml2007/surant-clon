output "vpc_id" {
  value = aws_vpc.main.id
}

output "nat_public_ip" {
  description = "IP pública temporal de NAT-G6 (cambia al reiniciar el Learner Lab)"
  value       = aws_instance.nat.public_ip
}

output "nat_private_ip" {
  value = aws_instance.nat.private_ip
}

output "web_elastic_ip" {
  description = "IP elástica fija (EIP-Web-G6) de Servidor-Web_G6"
  value       = aws_eip.web.public_ip
}

output "web_private_ip" {
  value = aws_instance.web.private_ip
}

output "interno_private_ip" {
  value = aws_instance.interno.private_ip
}
