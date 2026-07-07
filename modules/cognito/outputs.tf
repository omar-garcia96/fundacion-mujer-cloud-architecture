# =============================================================================
# MODULE: cognito - Salidas (Outputs)
# Expone los identificadores y endpoints clave del User Pool para que otros
# módulos (como 'api-gateway') y el frontend puedan utilizarlos.
# =============================================================================

output "user_pool_id" {
  description = "El ID del User Pool de Cognito."
  value       = aws_cognito_user_pool.this.id
}

output "app_client_id" {
  description = "El ID del cliente de aplicación del User Pool."
  value       = aws_cognito_user_pool_client.app.id
}

output "hosted_ui_endpoint" {
  description = "La URL del dominio para la UI alojada de Cognito (inicio de sesión, registro, etc.)."
  value       = "https://${aws_cognito_user_pool_domain.this.domain}.auth.${data.aws_region.current.name}.amazoncognito.com"
}