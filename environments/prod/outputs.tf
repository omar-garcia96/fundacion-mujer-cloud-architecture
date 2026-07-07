# =============================================================================
# ENVIRONMENT: prod - Salidas
# Expone los valores clave de la infraestructura desplegada en el ambiente de producción.
# =============================================================================

output "api_endpoint" {
  description = "La URL base para invocar la API Gateway de producción."
  value = module.api_gateway.api_endpoint
}

output "cognito_user_pool_id" {
  description = "El ID del User Pool de Cognito de producción, necesario para la configuración del frontend."
  value = module.cognito.user_pool_id
}

output "vpc_id" {
  description = "El ID de la VPC de producción."
  value = module.networking.vpc_id
}

output "ecs_cluster_name" {
  description = "El nombre del clúster de ECS de producción donde se ejecutan los servicios."
  value = module.observability.cluster_name
}