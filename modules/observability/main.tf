# =============================================================================
# MODULE: observability
# Bloque "OBSERVABILIDAD Y OPERACIONES": cluster ECS (con Container Insights),
# dashboard centralizado y alarmas basicas de CloudWatch.
# =============================================================================

# --- Clúster de ECS ----------------------------------------------------------
# Es un agrupamiento lógico para todos los servicios y tareas. No tiene costo
# por sí mismo, pero es el contenedor principal de los microservicios.
resource "aws_ecs_cluster" "this" {
  name = "${var.project_name}-${var.environment}-cluster"

  setting {
    # Habilita Container Insights para obtener métricas detalladas de rendimiento
    # a nivel de contenedor, tarea y servicio. Esencial para la observabilidad.
    name  = "containerInsights"
    value = "enabled"
  }

  tags = {
    Environment = var.environment
  }
}

# --- Dashboard de CloudWatch -------------------------------------------------
# Crea un dashboard centralizado para visualizar las métricas más importantes de la aplicación.
resource "aws_cloudwatch_dashboard" "main" {
  dashboard_name = "${var.project_name}-${var.environment}-overview"

  dashboard_body = jsonencode({
    widgets = [
      {
        type   = "metric"
        x      = 0
        y      = 0
        width  = 12
        height = 6
        properties = {
          # Este widget de ejemplo muestra el uso promedio de CPU y memoria
          # para todo el clúster de ECS.
          title   = "ECS - CPU/Memoria por servicio"
          region  = var.aws_region
          metrics = [
            # Métrica de utilización de CPU a nivel de clúster.
            ["AWS/ECS", "CPUUtilization", "ClusterName", aws_ecs_cluster.this.name],
            # Métrica de utilización de memoria a nivel de clúster.
            ["AWS/ECS", "MemoryUtilization", "ClusterName", aws_ecs_cluster.this.name]
          ]
        }
      }
    ]
  })
}

# --- Tema de SNS para Alarmas ------------------------------------------------
# Crea un tema de SNS al que se publicarán las notificaciones de las alarmas.
# Se pueden suscribir endpoints como emails, SMS o funciones Lambda.
resource "aws_sns_topic" "alarms" {
  name = "${var.project_name}-${var.environment}-alarms"
}

# --- Alarma de CloudWatch para Alta CPU --------------------------------------
# Define una alarma que se dispara cuando el uso de CPU del clúster es demasiado alto.
resource "aws_cloudwatch_metric_alarm" "high_cpu" {
  alarm_name          = "${var.project_name}-${var.environment}-high-cpu"
  comparison_operator = "GreaterThanThreshold"
  # La alarma se dispara si la condición se cumple durante 3 periodos consecutivos.
  evaluation_periods  = 3
  metric_name         = "CPUUtilization"
  namespace           = "AWS/ECS"
  # La métrica se evalúa cada 60 segundos.
  period              = 60
  statistic           = "Average"
  # El umbral que activa la alarma es un 80% de uso de CPU.
  threshold           = 80
  dimensions          = { ClusterName = aws_ecs_cluster.this.name }
  # Cuando la alarma se activa, envía una notificación al tema de SNS.
  alarm_actions       = [aws_sns_topic.alarms.arn]
}
