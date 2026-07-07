# =============================================================================
# MODULE: eventing - Salidas (Outputs)
# Expone los identificadores de los recursos de eventos para que los servicios
# puedan interactuar con ellos (publicar eventos, leer de colas, etc.).
# =============================================================================

output "event_bus_name" {
  description = "El nombre del bus de eventos de EventBridge."
  value = aws_cloudwatch_event_bus.this.name
}

output "event_bus_arn" {
  description = "El ARN del bus de eventos. Los servicios lo necesitan para obtener permiso para publicar eventos."
  value = aws_cloudwatch_event_bus.this.arn
}

output "queue_arns" {
  description = "Un mapa con los ARNs de todas las colas SQS creadas, indexado por su nombre."
  value = { for k, v in aws_sqs_queue.this : k => v.arn }
}

output "sns_topic_arn" {
  description = "El ARN del tema de notificaciones de SNS. Útil para que los servicios publiquen notificaciones."
  value = aws_sns_topic.notifications.arn
}
