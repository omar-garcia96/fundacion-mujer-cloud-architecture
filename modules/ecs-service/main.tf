# =============================================================================
# MODULE: ecs-service
# Modulo REUTILIZABLE: se instancia una vez por cada microservicio
# (usuarios, ordenes, catalogo, pagos, notificaciones), tal como en el bloque
# "MICROSERVICIOS EN ECS/FARGATE" del diagrama.
# Incluye: log group, IAM task role least-privilege, secret en Secrets
# Manager, target group + listener rule en el ALB, servicio Fargate y
# autoscaling.
# =============================================================================

# --- CloudWatch Logs ---------------------------------------------------------
# Crea un grupo de logs dedicado para este servicio, donde se centralizarán
# todos los logs (stdout/stderr) de los contenedores.
resource "aws_cloudwatch_log_group" "this" {
  name              = "/ecs/${var.project_name}-${var.environment}-${var.service_name}"
  retention_in_days = var.log_retention_days
}

# --- Secrets Manager: credenciales propias del microservicio ----------------
# Crea un secreto en AWS Secrets Manager para almacenar información sensible
# específica del servicio, como las credenciales de la base de datos.
resource "aws_secretsmanager_secret" "this" {
  name                    = "${var.project_name}/${var.environment}/${var.service_name}/db-credentials"
  recovery_window_in_days = 7
  kms_key_id              = var.kms_key_id
}

# Configura la rotación automática del secreto si está habilitada.
# Esto requiere una función Lambda de rotación preexistente.
resource "aws_secretsmanager_secret_rotation" "this" {
  count               = var.enable_secret_rotation ? 1 : 0
  secret_id           = aws_secretsmanager_secret.this.id
  rotation_lambda_arn = var.rotation_lambda_arn

  rotation_rules {
    # Rota el secreto automáticamente cada 30 días.
    automatically_after_days = 30
  }
}

# --- IAM: Task Execution Role (pull de imagen, logs, secrets) --------------
# Este rol otorga a AWS Fargate los permisos necesarios para GESTIONAR la tarea:
# descargar la imagen de ECR, enviar logs a CloudWatch y leer el secreto de Secrets Manager.
resource "aws_iam_role" "task_execution" {
  name = "${var.project_name}-${var.environment}-${var.service_name}-exec-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })
}

# Adjunta la política gestionada por AWS que contiene los permisos estándar.
resource "aws_iam_role_policy_attachment" "task_execution_managed" {
  role       = aws_iam_role.task_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Adjunta una política en línea para permitir que este rol lea SU PROPIO secreto.
# Esto sigue el principio de mínimo privilegio.
resource "aws_iam_role_policy" "task_execution_secrets" {
  name = "read-own-secret"
  role = aws_iam_role.task_execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["secretsmanager:GetSecretValue"]
      Resource = [aws_secretsmanager_secret.this.arn]
    }]
  })
}

# --- IAM: Task Role (permisos de negocio - LEAST PRIVILEGE) ----------------
# Cada microservicio solo puede acceder a SUS propios recursos (su tabla
# DynamoDB o su base de datos Aurora, su cola SQS), nunca a los de otro servicio.
# Este rol es asumido por el CÓDIGO de la aplicación dentro del contenedor.
resource "aws_iam_role" "task" {
  name = "${var.project_name}-${var.environment}-${var.service_name}-task-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action    = "sts:AssumeRole"
      Effect    = "Allow"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })
}

# Crea y adjunta una política personalizada basada en los 'statements' pasados
# como variable, asegurando que cada servicio solo tenga los permisos que necesita.
resource "aws_iam_role_policy" "task_permissions" {
  count = length(var.task_role_statements) > 0 ? 1 : 0
  name  = "least-privilege-permissions"
  role  = aws_iam_role.task.id

  policy = jsonencode({
    Version   = "2012-10-17"
    Statement = var.task_role_statements
  })
}

# --- Security Group del servicio (controla el tráfico de red de la tarea) ---
resource "aws_security_group" "service" {
  name_prefix = "${var.project_name}-${var.environment}-${var.service_name}-"
  vpc_id      = var.vpc_id

  # Regla de entrada (Ingress): permite tráfico entrante únicamente desde el
  # grupo de seguridad del Application Load Balancer en el puerto del contenedor.
  ingress {
    description     = "Trafico desde el ALB interno"
    from_port       = var.container_port
    to_port         = var.container_port
    protocol        = "tcp"
    security_groups = [var.alb_security_group_id]
  }

  # Regla de entrada (Ingress) para comunicación entre servicios (Este-Oeste).
  # Permite que otras tareas dentro del mismo grupo de seguridad se comuniquen entre sí.
  ingress {
    description = "Comunicacion este-oeste via App Mesh / Service Connect"
    from_port   = 0
    to_port     = 65535
    protocol    = "tcp"
    self        = true
  }

  # Regla de salida (Egress): permite al contenedor iniciar conexiones salientes a cualquier destino.
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-${var.environment}-${var.service_name}-sg" }
}

# --- Task Definition ----------------------------------------------------------
# Es el "plano" o "blueprint" de la tarea. Define qué imagen de contenedor usar,
# los recursos de CPU/memoria, los roles de IAM, la configuración de red y más.
resource "aws_ecs_task_definition" "this" {
  family                   = "${var.project_name}-${var.environment}-${var.service_name}"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = aws_iam_role.task_execution.arn
  task_role_arn            = aws_iam_role.task.arn

  # La definición del contenedor principal en formato JSON.
  container_definitions = jsonencode([
    {
      name      = var.service_name
      image     = var.container_image
      essential = true
      portMappings = [{
        containerPort = var.container_port
        protocol      = "tcp"
      }]
      # Inyecta variables de entorno no sensibles.
      environment = var.environment_variables
      # Inyecta secretos de forma segura desde Secrets Manager. La aplicación los
      # lee como si fueran variables de entorno, pero nunca se exponen en la consola.
      secrets = [
        {
          name      = "DB_CREDENTIALS"
          valueFrom = aws_secretsmanager_secret.this.arn
        }
      ]
      # Configura el driver de logs para enviar la salida a CloudWatch.
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.this.name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = var.service_name
        }
      }
    }
  ])

  tags = {
    Environment = var.environment
    Service     = var.service_name
  }
}

# --- Target Group + Listener Rule en el ALB ---------------------------------
# El Target Group agrupa las IPs de las tareas de Fargate para que el ALB sepa
# a dónde enviar el tráfico. También gestiona los health checks.
resource "aws_lb_target_group" "this" {
  name        = "${var.project_name}-${var.environment}-${var.service_name}-tg"
  port        = var.container_port
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    # El ALB enviará peticiones a esta ruta para determinar si la tarea está saludable.
    path                = var.health_check_path
    healthy_threshold   = 3
    unhealthy_threshold = 3
    interval            = 30
    timeout             = 5
    matcher             = "200-299"
  }

  tags = { Environment = var.environment }
}

# La regla del listener en el ALB que enruta el tráfico a este Target Group.
# Se basa en la ruta de la petición (ej. /usuarios/*).
resource "aws_lb_listener_rule" "this" {
  listener_arn = var.alb_listener_arn
  priority     = var.listener_priority

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }

  condition {
    path_pattern {
      values = ["/${var.service_name}/*"]
    }
  }
}

# --- ECS Service ---------------------------------------------------------------
# Este recurso es el responsable de mantener el número deseado de tareas
# ('desired_count') corriendo y registrarlas en el Target Group.
resource "aws_ecs_service" "this" {
  name            = "${var.project_name}-${var.environment}-${var.service_name}"
  cluster         = var.ecs_cluster_id
  task_definition = aws_ecs_task_definition.this.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  # Configuración de red para las tareas, especificando subredes y grupo de seguridad.
  network_configuration {
    subnets         = var.private_subnet_ids
    security_groups = [aws_security_group.service.id]
    assign_public_ip = false
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.this.arn
    container_name   = var.service_name
    container_port   = var.container_port
  }

  deployment_controller {
    type = "ECS"
  }

  # Despliegue progresivo (rolling / blue-green vía CodeDeploy si se desea)
  deployment_maximum_percent         = 200
  deployment_minimum_healthy_percent = 100

  # Ignora los cambios en 'desired_count' hechos por Terraform, ya que esta
  # propiedad será gestionada exclusivamente por el servicio de Auto Scaling.
  lifecycle {
    ignore_changes = [desired_count] # lo controla el autoscaling
  }

  # Asegura que la regla del listener exista antes de intentar crear el servicio.
  depends_on = [aws_lb_listener_rule.this]
}

# --- Auto Scaling (mitiga picos, escala horizontalmente) --------------------
# Define el objetivo de escalado (el número de tareas del servicio ECS).
resource "aws_appautoscaling_target" "this" {
  max_capacity       = var.max_capacity
  min_capacity       = var.min_capacity
  resource_id        = "service/${var.ecs_cluster_name}/${aws_ecs_service.this.name}"
  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

# Define la política de escalado. En este caso, es una política de seguimiento
# de objetivo (Target Tracking) para el uso promedio de CPU.
resource "aws_appautoscaling_policy" "cpu" {
  name               = "${var.service_name}-cpu-scaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.this.resource_id
  scalable_dimension = aws_appautoscaling_target.this.scalable_dimension
  service_namespace  = aws_appautoscaling_target.this.service_namespace

  target_tracking_scaling_policy_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
    # El objetivo es mantener el uso promedio de CPU en un 60%.
    target_value       = 60
    scale_in_cooldown  = 120
    scale_out_cooldown = 60
  }
}
