# =============================================================================
# ENVIRONMENT: staging - Salidas
# Expone los valores clave de la infraestructura desplegada en el ambiente de staging.
# =============================================================================

output "api_endpoint" {
  description = "La URL base para invocar la API Gateway de staging."
  value = module.api_gateway.api_endpoint
}

output "cognito_user_pool_id" {
  description = "El ID del User Pool de Cognito de staging, necesario para la configuración del frontend."
  value = module.cognito.user_pool_id
}

output "vpc_id" {
  description = "El ID de la VPC de staging."
  value = module.networking.vpc_id
}

output "ecs_cluster_name" {
  description = "El nombre del clúster de ECS de staging donde se ejecutan los servicios."
  value = module.observability.cluster_name
}