# =============================================================================
# MODULE: alb - Salidas (Outputs)
# Expone los identificadores y atributos clave de los recursos creados en este
# módulo para que otros módulos (como 'ecs-service' y 'api-gateway') puedan
# referenciarlos y conectarse a ellos.
# =============================================================================

output "alb_arn" {
  description = "El ARN (Amazon Resource Name) del Application Load Balancer."
  value       = aws_lb.internal.arn
}

output "alb_dns_name" {
  description = "El nombre DNS interno del ALB. Útil para pruebas o acceso directo dentro de la VPC."
  value       = aws_lb.internal.dns_name
}

output "alb_listener_arn" {
  description = "El ARN del listener HTTP del ALB. El módulo 'ecs-service' lo necesita para crear las reglas de enrutamiento."
  value       = aws_lb_listener.http.arn
}

output "alb_security_group_id" {
  description = "El ID del grupo de seguridad del ALB. El módulo 'ecs-service' lo necesita para permitir el tráfico entrante desde el ALB."
  value       = aws_security_group.alb.id
}

output "vpc_link_id" {
  description = "El ID del VPC Link. El módulo 'api-gateway' lo necesita para conectar la API con el ALB interno."
  value       = aws_apigatewayv2_vpc_link.this.id
}
