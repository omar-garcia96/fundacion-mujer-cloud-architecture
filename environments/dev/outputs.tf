# =============================================================================
# ENVIRONMENT: dev - Salidas
# Expone los valores clave de la infraestructura desplegada.
# =============================================================================

output "api_endpoint" {
  description = "La URL base para invocar la API Gateway."
  value = module.api_gateway.api_endpoint
}

output "cognito_user_pool_id" {
  description = "El ID del User Pool de Cognito, necesario para la configuración del frontend."
  value = module.cognito.user_pool_id
}

output "vpc_id" {
  description = "El ID de la VPC creada."
  value = module.networking.vpc_id
}

output "ecs_cluster_name" {
  description = "El nombre del clúster de ECS donde se ejecutan los servicios."
  value = module.observability.cluster_name
}
