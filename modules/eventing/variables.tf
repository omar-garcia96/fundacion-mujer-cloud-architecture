# =============================================================================
# MODULE: eventing - Variables de entrada (Inputs)
# Define las variables que este módulo necesita para crear la infraestructura de eventos.
# =============================================================================

variable "project_name" {
  description = "Nombre del proyecto (ej. 'fundacion-mujer')."
  type        = string
}
variable "environment" {
  description = "Ambiente de despliegue (ej. 'dev', 'staging', 'prod')."
  type        = string
}

variable "queue_names" {
  description = "Lista de nombres para las colas SQS y las reglas de EventBridge (ej: ['notificaciones', 'procesamiento-pagos'])."
  type        = list(string)
  default     = ["notificaciones"]
}

variable "notification_emails" {
  description = "Lista de direcciones de correo electrónico para suscribir al tema de notificaciones de SNS."
  type    = list(string)
  default = []
}

variable "kms_key_id" {
  description = "ARN de la clave KMS para cifrar las colas SQS y los temas SNS en reposo."
  type    = string
  default = null
}
