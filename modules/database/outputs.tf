# =============================================================================
# MODULE: database - Salidas (Outputs)
# Expone los identificadores y endpoints de la base de datos creada para que
# el microservicio correspondiente pueda conectarse a ella.
# =============================================================================

output "db_endpoint" {
  description = "El endpoint de escritura del clúster de Aurora o el nombre de la tabla de DynamoDB."
  value       = var.engine_type == "dynamodb" ? try(aws_dynamodb_table.this[0].name, null) : try(aws_rds_cluster.aurora[0].endpoint, null)
}

output "db_reader_endpoint" {
  description = "El endpoint de solo lectura del clúster de Aurora (null para DynamoDB)."
  value       = var.engine_type == "dynamodb" ? null : try(aws_rds_cluster.aurora[0].reader_endpoint, null)
}

output "db_name" {
  description = "El nombre de la base de datos (para Aurora) o el nombre de la tabla (para DynamoDB)."
  value       = var.engine_type == "dynamodb" ? try(aws_dynamodb_table.this[0].name, null) : try(aws_rds_cluster.aurora[0].database_name, null)
}

output "db_master_password_secret_arn" {
  description = "El ARN del secreto en Secrets Manager que contiene la contraseña maestra de Aurora."
  value       = var.engine_type == "dynamodb" ? null : try(aws_rds_cluster.aurora[0].master_user_secret[0].secret_arn, null)
}