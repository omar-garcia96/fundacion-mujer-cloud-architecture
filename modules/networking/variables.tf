
# =============================================================================
# MODULE: networking - Variables de entrada (Inputs)
# Define las variables que este módulo necesita para crear la infraestructura de red.
# =============================================================================

variable "project_name" {
  description = "Nombre del proyecto (ej. 'fundacion-mujer')."
  type = string
}

variable "environment" {
  description = "Ambiente de despliegue (ej. 'dev', 'staging', 'prod')."
  type = string
}

variable "aws_region" {
  description = "Región de AWS donde se desplegará la red."
  type = string
}

variable "vpc_cidr" {
  description = "Bloque de direcciones IP para la VPC (ej. '10.0.0.0/16')."
  type = string
}

variable "public_subnet_cidrs" {
  description = "Lista de bloques CIDR para las subredes públicas."
  type = list(string)
}

variable "private_subnet_cidrs" {
  description = "Lista de bloques CIDR para las subredes privadas."
  type = list(string)
}
