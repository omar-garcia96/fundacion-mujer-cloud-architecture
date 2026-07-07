# =============================================================================
# MODULE: networking - Salidas (Outputs)
# Expone los identificadores de los recursos de red creados para que otros
# módulos (como 'alb' y 'ecs-service') puedan utilizarlos.
# =============================================================================

output "vpc_id" {
  description = "El ID de la VPC creada."
  value = aws_vpc.this.id
}

output "public_subnet_ids" {
  description = "Lista de IDs de las subredes públicas."
  value = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Lista de IDs de las subredes privadas. Usado por el ALB, ECS y las bases de datos."
  value = aws_subnet.private[*].id
}

output "vpc_endpoints_sg_id" {
  description = "El ID del grupo de seguridad para los VPC Endpoints."
  value = aws_security_group.vpc_endpoints.id
}
