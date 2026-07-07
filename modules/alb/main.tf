# =============================================================================
# MODULE: alb
# ALB interno dentro de la VPC de workloads, recibe trafico desde API Gateway
# via VPC Link y enruta a los target groups de cada microservicio ECS.
# =============================================================================

# --- Security Group del ALB --------------------------------------------------
# Define las reglas de firewall para el Application Load Balancer.
resource "aws_security_group" "alb" {
  name_prefix = "${var.project_name}-${var.environment}-alb-"
  vpc_id      = var.vpc_id

  # Regla de entrada (Ingress): permite el tráfico entrante.
  ingress {
    description = "Trafico interno desde VPC Link / API Gateway"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    # Solo permite tráfico que se origine DENTRO de la VPC. Esto es seguro porque
    # las interfaces de red del VPC Link de API Gateway residen en la VPC.
    cidr_blocks = [var.vpc_cidr]
  }

  # Regla de salida (Egress): permite que el ALB envíe tráfico.
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    # Permite al ALB enviar tráfico a cualquier destino, principalmente a los
    # target groups de los servicios ECS en sus puertos correspondientes.
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-${var.environment}-alb-sg" }
}

# --- Application Load Balancer (interno) -------------------------------------
resource "aws_lb" "internal" {
  name               = "${var.project_name}-${var.environment}-alb"
  internal           = true # Clave: El ALB es privado, no accesible desde internet.
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  # Se despliega en las subredes privadas para alta disponibilidad.
  subnets            = var.private_subnet_ids 

  tags = {
    Environment = var.environment
  }
}

# --- Listener HTTP -----------------------------------------------------------
# Escucha en el puerto 80 las peticiones que llegan al ALB.
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.internal.arn
  port              = 80
  protocol          = "HTTP"

  # Acción por defecto: si ninguna regla de enrutamiento (creada en el módulo
  # ecs-service) coincide con la petición, se devuelve una respuesta 404.
  default_action {
    type = "fixed-response"
    fixed_response {
      content_type = "text/plain"
      message_body = "servicio no encontrado"
      status_code  = "404"
    }
  }
}

# --- VPC Link para que API Gateway (HTTP API) llegue al ALB interno --------
# Este recurso es el puente que conecta el servicio de API Gateway (que vive
# fuera de nuestra VPC) con el ALB interno (que vive dentro de la VPC).
resource "aws_apigatewayv2_vpc_link" "this" {
  name               = "${var.project_name}-${var.environment}-vpc-link"
  # Asocia el VPC Link con el mismo grupo de seguridad del ALB.
  security_group_ids = [aws_security_group.alb.id]
  # Crea interfaces de red en las subredes privadas para comunicarse con el ALB.
  subnet_ids         = var.private_subnet_ids 

  tags = {
    Environment = var.environment
  }
}
