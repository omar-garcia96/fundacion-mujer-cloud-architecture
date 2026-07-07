# =============================================================================
# MODULE: ecs-service - Variables de entrada (Inputs)
# Define las variables que este módulo necesita para desplegar un microservicio.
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
  description = "Región de AWS donde se despliega el servicio."
  type        = string
}
variable "service_name" {
  description = "Nombre único del microservicio (ej: 'usuarios', 'ordenes')."
  type        = string
}

# --- Configuración de Red y Enrutamiento -------------------------------------
variable "vpc_id" {
  description = "ID de la VPC donde se desplegará el servicio."
  type        = string
}
variable "private_subnet_ids" {
  description = "Lista de IDs de las subredes privadas para las tareas de Fargate."
  type        = list(string)
}
variable "alb_security_group_id" {
  description = "ID del grupo de seguridad del ALB para permitir el tráfico entrante."
  type        = string
}
variable "alb_listener_arn" {
  description = "ARN del listener del ALB para crear la regla de enrutamiento."
  type        = string
}
variable "listener_priority" {
  description = "Prioridad de la regla del listener (debe ser única por listener)."
  type        = number
}

# --- Configuración del Cluster ECS -------------------------------------------
variable "ecs_cluster_id" {
  description = "ID del cluster de ECS donde se ejecutará el servicio."
  type        = string
}
variable "ecs_cluster_name" {
  description = "Nombre del cluster de ECS (necesario para el target de autoescalado)."
  type        = string
}

# --- Configuración del Contenedor --------------------------------------------
variable "container_image" {
  description = "URL completa de la imagen del contenedor en ECR (ej. '...dkr.ecr.us-east-1.amazonaws.com/usuarios:latest')."
  type        = string
}
variable "container_port" {
  description = "Puerto que la aplicación expone dentro del contenedor."
  type    = number
  default = 8080
}
variable "health_check_path" {
  description = "Ruta que el ALB usará para las comprobaciones de estado (ej. '/health')."
  type    = string
  default = "/health"
}

# --- Configuración de Recursos (CPU/Memoria) ---------------------------------
variable "cpu" {
  description = "Unidades de CPU a asignar a la tarea (1024 = 1 vCPU)."
  type    = number
  default = 256
}
variable "memory" {
  description = "Memoria (en MiB) a asignar a la tarea."
  type    = number
  default = 512
}

# --- Configuración de Autoescalado -------------------------------------------
variable "desired_count" {
  description = "Número inicial de tareas que el servicio debe mantener."
  type    = number
  default = 2
}
variable "min_capacity" {
  description = "Número mínimo de tareas a las que el servicio puede escalar hacia abajo."
  type    = number
  default = 2
}
variable "max_capacity" {
  description = "Número máximo de tareas a las que el servicio puede escalar hacia arriba."
  type    = number
  default = 10
}

# --- Configuración de la Aplicación ------------------------------------------
variable "environment_variables" {
  description = "Lista de variables de entorno no sensibles para inyectar en el contenedor."
  type    = list(object({ name = string, value = string }))
  default = []
}

variable "task_role_statements" {
  description = "Lista de 'statements' de IAM para construir la política de permisos de negocio (least-privilege) del servicio."
  type        = list(any)
  default     = []
}

# --- Configuración de Seguridad y Logs ---------------------------------------
variable "kms_key_id" {
  description = "ARN de la clave KMS para cifrar el secreto en Secrets Manager."
  type    = string
  default = null
}

variable "enable_secret_rotation" {
  description = "Si es 'true', habilita la rotación automática del secreto."
  type    = bool
  default = false
}
variable "rotation_lambda_arn" {
  description = "ARN de la función Lambda que se encargará de la rotación del secreto."
  type    = string
  default = null
}

variable "log_retention_days" {
  description = "Número de días que se conservarán los logs del servicio en CloudWatch."
  type    = number
  default = 30
}
