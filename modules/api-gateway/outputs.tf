# =============================================================================
# MODULE: api-gateway - Salidas (Outputs)
# Expone los puntos de acceso y los identificadores de la API creada.
# =============================================================================

output "api_endpoint" {
  description = "La URL base para invocar la API desplegada."
  value       = aws_apigatewayv2_stage.this.invoke_url
}

output "api_id" {
  description = "El ID de la API Gateway."
  value       = aws_apigatewayv2_api.this.id
}
