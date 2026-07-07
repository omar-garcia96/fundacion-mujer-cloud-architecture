# =============================================================================
# ENVIRONMENT: staging - Variables de Entrada
# Define los valores de configuración para el ambiente de pre-producción.
# =============================================================================

variable "project_name" {
  description = "Nombre del proyecto."
  type        = string
  default     = "fundacion-mujer"
}

variable "environment" {
  description = "Nombre del ambiente actual."
  type        = string
  default     = "staging"
}

variable "aws_region" {
  description = "Región de AWS para el despliegue."
  type        = string
  default     = "us-east-1"
}

variable "vpc_cidr" {
  description = "Bloque CIDR para la VPC de staging."
  type        = string
  default     = "10.1.0.0/16" # Se usa un CIDR diferente a 'dev' para evitar solapamientos.
}

variable "public_subnet_cidrs" {
  description = "Bloques CIDR para las subredes públicas."
  type        = list(string)
  default     = ["10.1.0.0/24", "10.1.1.0/24"]
}

variable "private_subnet_cidrs" {
  description = "Bloques CIDR para las subredes privadas."
  type        = list(string)
  default     = ["10.1.10.0/24", "10.1.11.0/24"]
}

variable "microservices" {
  description = "Lista de nombres de todos los microservicios."
  type        = list(string)
  default     = ["usuarios", "ordenes", "catalogo", "pagos", "notificaciones"]
}

variable "enable_security_services" {
  description = "Controla la activación de GuardDuty y Security Hub."
  type        = bool
  default     = true # Activado por defecto en staging.
}

variable "enable_federation" {
  description = "Habilita la federación de identidades en Cognito."
  type        = bool
  default     = false
}

variable "cognito_callback_urls" {
  description = "URLs de callback para Cognito en staging."
  type        = list(string)
  default     = ["https://staging.fundacionmujer.org/callback"]
}

variable "cognito_logout_urls" {
  description = "URLs de logout para Cognito en staging."
  type        = list(string)
  default     = ["https://staging.fundacionmujer.org/logout"]
}

variable "notification_emails" {
  description = "Lista de correos para notificaciones en staging."
  type        = list(string)
  default     = ["plataforma-staging@fundacionmujer.org"]
}

# --- Configuración de base de datos por servicio (database-per-service) -----
variable "service_db_config" {
  description = "Define el motor de base de datos para cada servicio."
  type = map(object({
    engine_type = string
  }))
  default = {
    usuarios       = { engine_type = "aurora-postgresql" }
    ordenes        = { engine_type = "dynamodb" }
    catalogo       = { engine_type = "aurora-mysql" }
    pagos          = { engine_type = "dynamodb" }
    notificaciones = { engine_type = "aurora-postgresql" }
  }
}

# --- Configuración de cada microservicio (módulo ecs-service reutilizado) ---
variable "service_config" {
  description = "Mapa con la configuración de recursos y enrutamiento para cada microservicio."
  type = map(object({
    listener_priority    = number
    container_port       = number
    cpu                  = number
    memory               = number
    desired_count        = number
    min_capacity         = number
    max_capacity         = number
    task_role_statements = list(any)
  }))
  default = {
    # En staging, se puede aumentar la capacidad base (ej. desired_count = 2)
    # para simular mejor el comportamiento de producción.
    usuarios       = { listener_priority = 10, container_port = 8080, cpu = 512, memory = 1024, desired_count = 2, min_capacity = 2, max_capacity = 5, task_role_statements = [] }
    ordenes        = { listener_priority = 20, container_port = 8080, cpu = 512, memory = 1024, desired_count = 2, min_capacity = 2, max_capacity = 5, task_role_statements = [] }
    catalogo       = { listener_priority = 30, container_port = 8080, cpu = 512, memory = 1024, desired_count = 2, min_capacity = 2, max_capacity = 5, task_role_statements = [] }
    pagos          = { listener_priority = 40, container_port = 8080, cpu = 512, memory = 1024, desired_count = 2, min_capacity = 2, max_capacity = 5, task_role_statements = [] }
    notificaciones = { listener_priority = 50, container_port = 8080, cpu = 512, memory = 1024, desired_count = 2, min_capacity = 2, max_capacity = 5, task_role_statements = [] }
  }
}