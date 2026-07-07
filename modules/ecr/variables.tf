# =============================================================================
# MODULE: ecr - Variables de entrada (Inputs)
# Define las variables que este módulo necesita para crear un repositorio ECR.
# =============================================================================

variable "project_name" {
  description = "Nombre del proyecto (ej. 'fundacion-mujer')."
  type = string
}

variable "environment" {
  description = "Ambiente de despliegue (ej. 'dev', 'staging', 'prod')."
  type = string
}

variable "service_name" {
  description = "Nombre del microservicio para el cual se crea el repositorio."
  type = string
}
