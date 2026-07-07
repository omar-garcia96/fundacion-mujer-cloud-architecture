# =============================================================================
# ENVIRONMENT: dev - Variables de Entrada
# =============================================================================

variable "project_name" {
  type    = string
  default = "fundacion-mujer"
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "aws_region" {
  type    = string
  default = "us-east-1"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.0.0/24", "10.0.1.0/24"]
}

variable "private_subnet_cidrs" {
  type    = list(string)
  default = ["10.0.10.0/24", "10.0.11.0/24"]
}

variable "microservices" {
  description = "Lista de nombres de todos los microservicios. Usado para crear repositorios ECR y rutas en API Gateway."
  type    = list(string)
  default = ["usuarios", "ordenes", "catalogo", "pagos", "notificaciones"]
}

variable "enable_security_services" {
  description = "GuardDuty/Security Hub pueden desactivarse en dev para ahorrar costo"
  type        = bool
  default     = false
}

variable "enable_federation" {
  description = "Habilita la federación de identidades en Cognito (ej. con Google, SAML)."
  type    = bool
  default = false
}

variable "cognito_callback_urls" {
  description = "URLs a las que Cognito puede redirigir después de un inicio de sesión exitoso."
  type    = list(string)
  default = ["https://dev.fundacionmujer.org/callback"]
}

variable "cognito_logout_urls" {
  description = "URLs a las que Cognito puede redirigir después de cerrar sesión."
  type    = list(string)
  default = ["https://dev.fundacionmujer.org/logout"]
}

variable "notification_emails" {
  description = "Lista de correos para suscribir al tema de notificaciones de SNS."
  type    = list(string)
  default = ["plataforma-dev@fundacionmujer.org"]
}

# --- Configuracion de base de datos por servicio (database-per-service) -----
variable "service_db_config" {
  type = map(object({
    # Valores posibles: "aurora-postgresql", "aurora-mysql", "dynamodb"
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

# --- Configuracion de cada microservicio (modulo ecs-service reutilizado) ---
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
    # Lista de 'statements' de IAM para el rol de la tarea (permisos de negocio).
    task_role_statements = list(any)
  }))
  default = {
    usuarios = {
      listener_priority = 10
      container_port    = 8080
      cpu               = 256
      memory            = 512
      desired_count     = 1
      min_capacity      = 1
      max_capacity      = 3
      task_role_statements = []
    }
    ordenes = {
      listener_priority = 20
      container_port    = 8080
      cpu               = 256
      memory            = 512
      desired_count     = 1
      min_capacity      = 1
      max_capacity      = 3
      task_role_statements = []
    }
    catalogo = {
      listener_priority = 30
      container_port    = 8080
      cpu               = 256
      memory            = 512
      desired_count     = 1
      min_capacity      = 1
      max_capacity      = 3
      task_role_statements = []
    }
    pagos = {
      listener_priority = 40
      container_port    = 8080
      cpu               = 256
      memory            = 512
      desired_count     = 1
      min_capacity      = 1
      max_capacity      = 3
      task_role_statements = []
    }
    notificaciones = {
      listener_priority = 50
      container_port    = 8080
      cpu               = 256
      memory            = 512
      desired_count     = 1
      min_capacity      = 1
      max_capacity      = 3
      task_role_statements = []
    }
  }
}
