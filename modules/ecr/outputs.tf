# =============================================================================
# MODULE: ecr - Salidas (Outputs)
# Expone los identificadores clave del repositorio creado para que puedan ser
# utilizados por el pipeline de CI/CD y el módulo 'ecs-service'.
# =============================================================================

output "repository_url" {
  description = "La URL del repositorio ECR. Se usa en el pipeline para hacer 'docker push' y en la definición de tarea de ECS."
  value = aws_ecr_repository.this.repository_url
}

output "repository_arn" {
  description = "El ARN (Amazon Resource Name) del repositorio. Útil para definir políticas de IAM."
  value = aws_ecr_repository.this.arn
}
