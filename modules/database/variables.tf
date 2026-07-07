# =============================================================================
# MODULE: database - Variables de entrada (Inputs)
# Define las variables que este módulo necesita para crear una base de datos
# relacional (Aurora) o NoSQL (DynamoDB).
# =============================================================================

variable "project_name" {
  description = "Nombre del proyecto (ej. 'fundacion-mujer')."
  type        = string
}

variable "environment" {
  description = "Ambiente de despliegue (ej. 'dev', 'staging', 'prod')."
  type        = string
}

variable "service_name" {
  description = "Nombre del microservicio dueño de la base de datos."
  type        = string
}

variable "engine_type" {
  description = "Tipo de motor de base de datos: 'aurora-postgresql', 'aurora-mysql', o 'dynamodb'."
  type        = string
}

variable "vpc_id" {
  description = "ID de la VPC donde se desplegará la base de datos."
  type        = string
}

variable "private_subnet_ids" {
  description = "Lista de IDs de las subredes privadas para la base de datos."
  type        = list(string)
}

variable "service_security_group_id" {
  description = "ID del grupo de seguridad del microservicio para permitirle el acceso a la BD."
  type        = string
}

variable "kms_key_id" {
  description = "ARN de la clave KMS para cifrar la base de datos en reposo."
  type        = string
}

variable "min_acu" {
  description = "Capacidad mínima de Aurora (ACU) para el escalado de Serverless v2."
  type        = number
}

variable "max_acu" {
  description = "Capacidad máxima de Aurora (ACU) para el escalado de Serverless v2."
  type        = number
}

variable "instance_count" {
  description = "Número de instancias en el clúster de Aurora (mínimo 2 para alta disponibilidad en prod)."
  type        = number
  default     = 1
}

variable "dynamodb_hash_key" {
  description = "Nombre del atributo para la clave de partición (hash key) de DynamoDB."
  type        = string
  default     = "id"
}