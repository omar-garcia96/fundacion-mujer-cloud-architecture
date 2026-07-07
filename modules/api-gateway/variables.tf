# =============================================================================
# MODULE: api-gateway - Variables de entrada (Inputs)
# Define las variables que este módulo necesita para crear y configurar la API.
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
  description = "Región de AWS donde se despliega la API."
  type        = string
}

variable "cognito_user_pool_id" {
  description = "ID del User Pool de Cognito para el autorizador JWT."
  type        = string
}
variable "cognito_app_client_id" {
  description = "ID del App Client de Cognito para la validación de 'audience' en el JWT."
  type        = string
}

variable "vpc_link_id" {
  description = "ID del VPC Link que conecta la API con el ALB interno."
  type        = string
}
variable "alb_listener_arn" {
  description = "ARN del listener del ALB al que se enrutará el tráfico."
  type        = string
}

variable "services" {
  description = "Mapa de nombres de microservicios para crear las rutas, ej: {usuarios={}, ordenes={}}."
  type        = map(any)
}

variable "access_log_group_arn" {
  description = "ARN del Log Group de CloudWatch para los logs de acceso de la API."
  type        = string
}

# --- Opcionales con valores por defecto --------------------------------------
variable "cors_allow_origins" {
  description = "Lista de orígenes permitidos para CORS."
  type        = list(string)
  default     = ["*"]
}

variable "throttling_burst_limit" {
  description = "Límite de ráfaga (burst) de peticiones por segundo para la API."
  type        = number
  default     = 200
}
variable "throttling_rate_limit" {
  description = "Tasa sostenida de peticiones por segundo para la API."
  type        = number
  default     = 100
}
