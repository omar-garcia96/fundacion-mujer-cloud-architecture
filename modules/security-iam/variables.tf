# =============================================================================
# MODULE: security-iam - Variables de entrada (Inputs)
# =============================================================================

variable "project_name" {
  description = "Nombre del proyecto (ej. 'fundacion-mujer')."
  type        = string
}
variable "environment" {
  description = "Ambiente de despliegue (ej. 'dev', 'staging', 'prod')."
  type        = string
}

variable "enable_guardduty" {
  description = "Si es 'true', activa AWS GuardDuty. Recomendado para todos los ambientes."
  type    = bool
  default = true
}
variable "enable_security_hub" {
  description = "Si es 'true', activa AWS Security Hub. Recomendado para todos los ambientes."
  type    = bool
  default = true
}
variable "enable_cloudtrail" {
  description = "Si es 'true', crea un trail de CloudTrail. Requiere un bucket S3 preexistente."
  type    = bool
  default = true
}
variable "enable_config" {
  description = "Si es 'true', activa el grabador de AWS Config. Requiere un rol IAM preexistente."
  type    = bool
  default = true
}

variable "cloudtrail_bucket_name" {
  description = "Nombre del bucket S3 donde CloudTrail almacenará los logs."
  type    = string
  default = null
}
variable "config_role_arn" {
  description = "ARN del rol IAM que AWS Config usará para registrar los recursos."
  type    = string
  default = null
}
