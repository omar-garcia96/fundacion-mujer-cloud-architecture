# =============================================================================
# MODULE: observability - Salidas (Outputs)
# Expone los identificadores de los recursos creados para que otros módulos,
# como 'ecs-service', puedan utilizarlos.
# =============================================================================

output "cluster_id" {
  description = "El ID del clúster de ECS. Requerido por el módulo 'ecs-service'."
  value = aws_ecs_cluster.this.id
}

output "cluster_name" {
  description = "El nombre del clúster de ECS. Requerido por el módulo 'ecs-service' para el autoescalado."
  value = aws_ecs_cluster.this.name
}

output "alarms_topic_arn" {
  description = "El ARN del tema de SNS para las alarmas. Útil para suscribir endpoints de notificación."
  value = aws_sns_topic.alarms.arn
}
