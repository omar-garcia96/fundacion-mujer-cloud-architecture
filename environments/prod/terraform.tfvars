project_name = "fundacion-mujer"
environment  = "prod"
aws_region   = "us-east-1"

enable_security_services = true
enable_federation        = true

vpc_cidr             = "10.1.0.0/16"
public_subnet_cidrs  = ["10.1.0.0/24", "10.1.1.0/24"]
private_subnet_cidrs = ["10.1.10.0/24", "10.1.11.0/24"]

cognito_callback_urls = ["https://fundacionmujer.org/callback"]
cognito_logout_urls   = ["https://fundacionmujer.org/logout"]
notification_emails   = ["plataforma@fundacionmujer.org", "seguridad@fundacionmujer.org"]

# En prod, mas capacidad y mayor resiliencia (2+ tareas por servicio)
service_config = {
  usuarios = {
    listener_priority = 10
    container_port    = 8080
    cpu               = 512
    memory            = 1024
    desired_count     = 2
    min_capacity      = 2
    max_capacity      = 10
    task_role_statements = []
  }
  ordenes = {
    listener_priority = 20
    container_port    = 8080
    cpu               = 512
    memory            = 1024
    desired_count     = 2
    min_capacity      = 2
    max_capacity      = 10
    task_role_statements = []
  }
  catalogo = {
    listener_priority = 30
    container_port    = 8080
    cpu               = 256
    memory            = 512
    desired_count     = 2
    min_capacity      = 2
    max_capacity      = 8
    task_role_statements = []
  }
  pagos = {
    listener_priority = 40
    container_port    = 8080
    cpu               = 512
    memory            = 1024
    desired_count     = 2
    min_capacity      = 2
    max_capacity      = 10
    task_role_statements = []
  }
  notificaciones = {
    listener_priority = 50
    container_port    = 8080
    cpu               = 256
    memory            = 512
    desired_count     = 2
    min_capacity      = 2
    max_capacity      = 6
    task_role_statements = []
  }
}
