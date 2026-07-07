# =============================================================================
# MODULE: ecs-service - Salidas (Outputs)
# Expone los identificadores de los recursos creados para que otros módulos
# o el código raíz puedan referenciarlos.
# =============================================================================

output "service_name" {
  description = "El nombre del servicio ECS creado."
  value = aws_ecs_service.this.name
}

output "task_role_arn" {
  description = "El ARN del rol de IAM de la tarea. Útil para depuración y políticas."
  value = aws_iam_role.task.arn
}

output "security_group_id" {
  description = "El ID del grupo de seguridad del servicio. Esencial para que el módulo 'database' permita la conexión desde este servicio."
  value = aws_security_group.service.id
}

output "secret_arn" {
  description = "El ARN del secreto creado en Secrets Manager para este servicio."
  value = aws_secretsmanager_secret.this.arn
}

output "target_group_arn" {
  description = "El ARN del Target Group del ALB. Útil para configuraciones avanzadas o alarmas."
  value = aws_lb_target_group.this.arn
}
