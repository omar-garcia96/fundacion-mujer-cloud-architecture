# =============================================================================
# MODULE: cognito - Variables de entrada (Inputs)
# Define las variables que este módulo necesita para crear el User Pool y
# sus componentes asociados.
# =============================================================================

variable "project_name" {
  description = "Nombre del proyecto (ej. 'fundacion-mujer'). Se usa para nombrar recursos."
  type        = string
}

variable "environment" {
  description = "Ambiente de despliegue (ej. 'dev', 'staging', 'prod')."
  type        = string
}

variable "callback_urls" {
  description = "Lista de URLs a las que se puede redirigir al usuario después de un inicio de sesión exitoso."
  type        = list(string)
}

variable "logout_urls" {
  description = "Lista de URLs a las que se puede redirigir al usuario después de cerrar sesión."
  type        = list(string)
}

variable "enable_federation" {
  description = "Si es 'true', habilita la federación con proveedores de identidad externos (ej. Google, SAML)."
  type        = bool
  default     = false
}