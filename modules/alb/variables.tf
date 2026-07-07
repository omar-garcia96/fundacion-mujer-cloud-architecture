# =============================================================================
# MODULE: alb - Variables de entrada (Inputs)
# Define las variables que este módulo espera recibir desde el código que lo
# llama (en este caso, desde environments/dev/main.tf).
# =============================================================================

variable "project_name" {
  description = "Nombre del proyecto (ej. 'fundacion-mujer'). Se usa para nombrar recursos."
  type        = string
}

variable "environment" {
  description = "Ambiente de despliegue (ej. 'dev', 'staging', 'prod')."
  type        = string
}

variable "vpc_id" {
  description = "El ID de la VPC donde se desplegará el ALB."
  type        = string
}

variable "vpc_cidr" {
  description = "El bloque CIDR de la VPC, usado para la regla de seguridad del ALB."
  type        = string
}

variable "private_subnet_ids" {
  description = "Lista de IDs de las subredes privadas donde se ubicarán las instancias del ALB."
  type        = list(string)
}
