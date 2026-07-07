# =============================================================================
# MODULE: security-iam - Salidas (Outputs)
# =============================================================================

output "kms_key_id" {
  description = "El ID de la clave KMS principal."
  value = aws_kms_key.main.key_id
}

output "kms_key_arn" {
  description = "El ARN de la clave KMS principal. Requerido por otros módulos para el cifrado."
  value = aws_kms_key.main.arn
}
