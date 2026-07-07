# =============================================================================
# MODULE: observability - Variables de entrada (Inputs)
# Define las variables que este módulo necesita para crear los recursos de observabilidad.
# =============================================================================

variable "project_name" {
  description = "Nombre del proyecto (ej. 'fundacion-mujer')."
  type        = string
}
variable "environment" {
  description = "Ambiente de despliegue (ej. 'dev', 'staging', 'prod')."
  type        = string
}
variable "aws_region" {
  description = "Región de AWS donde se despliegan los recursos."
  type        = string
}
