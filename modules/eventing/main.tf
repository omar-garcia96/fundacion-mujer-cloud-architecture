# =============================================================================
# MODULE: eventing
# Bloque "COMUNICACION ASINCRONA Y NOTIFICACIONES" del diagrama:
# EventBridge (bus) -> SQS (colas) -> Lambda (consumidor) -> SNS (notif.)
# =============================================================================

# --- Bus de Eventos de EventBridge -------------------------------------------
# Crea un bus de eventos personalizado para la aplicación. Es el canal central
# por donde viajarán todos los eventos de dominio (ej. 'PedidoCreado').
resource "aws_cloudwatch_event_bus" "this" {
  name = "${var.project_name}-${var.environment}-event-bus"
}

# --- Una cola SQS por consumidor, con Dead Letter Queue ---------------------
# Crea una cola de "letras muertas" (DLQ) para cada cola principal. Si un mensaje
# falla repetidamente en ser procesado, se mueve aquí para análisis manual.
resource "aws_sqs_queue" "dlq" {
  for_each                  = toset(var.queue_names)
  name                      = "${var.project_name}-${var.environment}-${each.value}-dlq"
  message_retention_seconds = 1209600 # 14 días de retención.
  kms_master_key_id         = var.kms_key_id
}

# Crea una cola SQS principal para cada consumidor de eventos.
resource "aws_sqs_queue" "this" {
  for_each                   = toset(var.queue_names)
  name                       = "${var.project_name}-${var.environment}-${each.value}"
  visibility_timeout_seconds = 60
  kms_master_key_id          = var.kms_key_id

  # Política de re-intento: si un mensaje no se procesa con éxito después de 5
  # intentos, se envía a la DLQ asociada.
  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.dlq[each.value].arn
    maxReceiveCount      = 5
  })
}

# --- Reglas de EventBridge: enrutan eventos a cada cola ---------------------
# Crea una regla en el bus de eventos para cada tipo de consumidor.
# La regla filtra los eventos basándose en su contenido.
resource "aws_cloudwatch_event_rule" "this" {
  for_each       = toset(var.queue_names)
  name           = "${var.project_name}-${var.environment}-${each.value}-rule"
  event_bus_name = aws_cloudwatch_event_bus.this.name

  event_pattern = jsonencode({
    "detail-type" = ["${each.value}.event"]
  }) # Ejemplo: filtra eventos cuyo 'detail-type' sea 'notificaciones.event'.
}

# Crea un "target" (destino) para cada regla, que en este caso es la cola SQS
# correspondiente. Esto conecta la regla con la cola.
resource "aws_cloudwatch_event_target" "this" {
  for_each       = toset(var.queue_names)
  rule           = aws_cloudwatch_event_rule.this[each.value].name
  event_bus_name = aws_cloudwatch_event_bus.this.name
  arn            = aws_sqs_queue.this[each.value].arn
}

# Política de la cola SQS que otorga permiso a EventBridge para enviar mensajes.
# Es una política basada en recursos.
resource "aws_sqs_queue_policy" "allow_eventbridge" {
  for_each  = toset(var.queue_names)
  queue_url = aws_sqs_queue.this[each.value].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "events.amazonaws.com" }
      Action    = "sqs:SendMessage"
      Resource  = aws_sqs_queue.this[each.value].arn
      # Condición de seguridad: solo permite mensajes que provengan de la regla
      # de EventBridge específica para esta cola.
      Condition = {
        ArnEquals = { "aws:SourceArn" = aws_cloudwatch_event_rule.this[each.value].arn }
      }
    }]
  })
}

# --- SNS Topics para notificaciones (Email/SMS/Push) ------------------------
# Crea un tema de SNS para enviar notificaciones a los usuarios o administradores.
resource "aws_sns_topic" "notifications" {
  name              = "${var.project_name}-${var.environment}-notifications"
  kms_master_key_id = var.kms_key_id
}

# Suscribe las direcciones de correo electrónico proporcionadas al tema de SNS.
# Cuando se publica un mensaje en el tema, se enviará un email a estas direcciones.
resource "aws_sns_topic_subscription" "email" {
  count     = length(var.notification_emails)
  topic_arn = aws_sns_topic.notifications.arn
  protocol  = "email"
  endpoint  = var.notification_emails[count.index]
}
