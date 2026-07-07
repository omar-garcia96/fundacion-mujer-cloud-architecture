# =============================================================================
# MODULE: security-iam
# Bloque "SEGURIDAD Y CUMPLIMIENTO" del diagrama: crea recursos de seguridad
# centralizados como la clave KMS para cifrado, y activa servicios de monitoreo
# como GuardDuty, Security Hub, CloudTrail y AWS Config.
# =============================================================================

# --- Clave Maestra de Cliente (CMK) de KMS -----------------------------------
# Crea una clave de cifrado centralizada que se usará para cifrar datos en reposo
# en servicios como Aurora, DynamoDB, SQS, S3, etc.
resource "aws_kms_key" "main" {
  description             = "${var.project_name}-${var.environment} - cifrado general (datos sensibles, Ley 1581)"
  deletion_window_in_days = 30 # Periodo de espera antes de la eliminación definitiva.
  enable_key_rotation     = true

  tags = {
    Environment = var.environment
  }
}

# --- Alias de la Clave KMS ---------------------------------------------------
# Crea un nombre amigable (alias) para la clave KMS, facilitando su referencia.
resource "aws_kms_alias" "main" {
  name          = "alias/${var.project_name}-${var.environment}"
  target_key_id = aws_kms_key.main.key_id
}

# --- AWS GuardDuty -----------------------------------------------------------
# Activa el servicio de detección de amenazas que monitorea continuamente en
# busca de actividad maliciosa o no autorizada.
resource "aws_guardduty_detector" "this" {
  count  = var.enable_guardduty ? 1 : 0
  enable = true
}

# --- AWS Security Hub --------------------------------------------------------
# Activa Security Hub para tener una vista centralizada de las alertas de
# seguridad y comprobaciones de cumplimiento de varios servicios de AWS.
resource "aws_securityhub_account" "this" {
  count = var.enable_security_hub ? 1 : 0
}

# --- AWS CloudTrail ----------------------------------------------------------
# Crea un "trail" para registrar toda la actividad de la API en la cuenta de AWS.
# Es fundamental para auditoría, análisis de seguridad y resolución de problemas.
resource "aws_cloudtrail" "this" {
  count                         = var.enable_cloudtrail ? 1 : 0
  name                          = "${var.project_name}-${var.environment}-trail"
  s3_bucket_name                = var.cloudtrail_bucket_name
  include_global_service_events = true
  is_multi_region_trail         = true
  enable_log_file_validation    = true
  kms_key_id                    = aws_kms_key.main.arn
}

# --- AWS Config --------------------------------------------------------------
# Activa el servicio de AWS Config para registrar y evaluar las configuraciones
# de los recursos de AWS, permitiendo auditorías de cumplimiento y cambios.
resource "aws_config_configuration_recorder" "this" {
  count    = var.enable_config ? 1 : 0
  name     = "${var.project_name}-${var.environment}-recorder"
  role_arn = var.config_role_arn

  recording_group {
    # Registra todos los tipos de recursos soportados en la región.
    all_supported = true
  }
}
