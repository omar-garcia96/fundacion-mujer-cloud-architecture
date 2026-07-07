# =============================================================================
# ENVIRONMENT: dev
# Compone todos los módulos siguiendo EXACTAMENTE el flujo del diagrama:
# Cognito -> API Gateway -> VPC Link -> ALB -> ECS/Fargate (x5 servicios)
#   -> Database (per-service) / Eventing (EventBridge+SQS+SNS)
# Seguridad y observabilidad transversales.
# =============================================================================

# --- 1. Seguridad Base (KMS, GuardDuty, Security Hub, CloudTrail) -----------
# Crea los recursos de seguridad fundamentales y centralizados.
module "security" {
  source       = "../../modules/security-iam"
  project_name = var.project_name
  environment  = var.environment

  # En dev se pueden desactivar servicios costosos si se desea
  enable_guardduty    = var.enable_security_services
  enable_security_hub = var.enable_security_services
  enable_cloudtrail   = false
  enable_config       = false
}

# --- 2. Red (VPC - Cuenta de Workloads) -------------------------------------
# Crea la VPC, subredes, NAT Gateways y VPC Endpoints.
module "networking" {
  source               = "../../modules/networking"
  project_name         = var.project_name
  environment          = var.environment
  aws_region           = var.aws_region
  vpc_cidr             = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
}

# --- 3. Identidad y acceso (Cognito) ----------------------------------------
# Crea el User Pool de Cognito para la gestión de identidades.
module "cognito" {
  source            = "../../modules/cognito"
  project_name      = var.project_name
  environment       = var.environment
  callback_urls     = var.cognito_callback_urls
  logout_urls       = var.cognito_logout_urls
  enable_federation = var.enable_federation
}

# --- 4. Observabilidad + Cluster ECS -----------------------------------------
# Crea el clúster de ECS, dashboards y alarmas de CloudWatch.
module "observability" {
  source       = "../../modules/observability"
  project_name = var.project_name
  environment  = var.environment
  aws_region   = var.aws_region
}

# --- 5. ALB interno + VPC Link ------------------------------------------------
# Crea el Application Load Balancer interno y el VPC Link para conectarlo con API Gateway.
module "alb" {
  source              = "../../modules/alb"
  project_name        = var.project_name
  environment         = var.environment
  vpc_id              = module.networking.vpc_id
  vpc_cidr            = var.vpc_cidr
  private_subnet_ids  = module.networking.private_subnet_ids
}

# --- 6. ECR: Un repositorio por microservicio -------------------------------
# Itera sobre la lista de microservicios y crea un repositorio ECR para cada uno.
module "ecr" {
  source       = "../../modules/ecr"
  for_each     = toset(var.microservices)
  project_name = var.project_name
  environment  = var.environment
  service_name = each.value
}

# --- 7. Bases de Datos: Patrón "database-per-service" -----------------------
# Itera sobre la configuración de bases de datos y crea una BD (Aurora o DynamoDB) para cada servicio.
module "database" {
  source       = "../../modules/database"
  for_each     = var.service_db_config
  project_name = var.project_name
  environment  = var.environment
  service_name = each.key
  engine_type  = each.value.engine_type

  vpc_id                     = module.networking.vpc_id
  private_subnet_ids         = module.networking.private_subnet_ids
  # Pasa el ID del grupo de seguridad del servicio ECS para permitir la conexión.
  service_security_group_id  = module.ecs_service[each.key].security_group_id
  kms_key_id                 = module.security.kms_key_arn

  min_acu = 0.5
  max_acu = var.environment == "prod" ? 8 : 2
}

# --- 8. Comunicación Asíncrona: EventBridge + SQS + SNS ---------------------
# Crea el bus de eventos, las colas SQS y los temas SNS para notificaciones.
module "eventing" {
  source               = "../../modules/eventing"
  project_name         = var.project_name
  environment          = var.environment
  queue_names          = ["notificaciones", "procesamiento-pagos"]
  notification_emails  = var.notification_emails
  kms_key_id           = module.security.kms_key_arn
}

# --- 9. Log Group para Access Logs de API Gateway ---------------------------
# Crea un grupo de logs específico para los logs de acceso de API Gateway.
resource "aws_cloudwatch_log_group" "api_access_logs" {
  name              = "/apigateway/${var.project_name}-${var.environment}"
  retention_in_days = 30
}

# --- 10. Microservicios en ECS/Fargate (Módulo Reutilizable) ----------------
# El corazón de la aplicación: itera sobre la configuración de servicios y despliega cada uno como un servicio Fargate.
module "ecs_service" {
  source       = "../../modules/ecs-service"
  for_each     = var.service_config
  project_name = var.project_name
  environment  = var.environment
  aws_region   = var.aws_region
  service_name = each.key

  # Conexiones con otros módulos
  vpc_id                 = module.networking.vpc_id
  private_subnet_ids     = module.networking.private_subnet_ids
  alb_security_group_id  = module.alb.alb_security_group_id
  alb_listener_arn       = module.alb.alb_listener_arn
  listener_priority      = each.value.listener_priority

  ecs_cluster_id   = module.observability.cluster_id
  ecs_cluster_name = module.observability.cluster_name

  # Configuración específica del contenedor y recursos
  container_image = "${module.ecr[each.key].repository_url}:latest"
  container_port  = each.value.container_port
  cpu             = each.value.cpu
  memory          = each.value.memory
  desired_count   = each.value.desired_count
  min_capacity    = each.value.min_capacity
  max_capacity    = each.value.max_capacity

  kms_key_id = module.security.kms_key_arn

  # Inyecta los permisos de IAM específicos para este servicio.
  task_role_statements = each.value.task_role_statements
}

# --- 11. API Gateway: Punto de Entrada Único --------------------------------
# Crea la API, el autorizador JWT y las rutas que conectan con el ALB interno.
module "api_gateway" {
  source       = "../../modules/api-gateway"
  project_name = var.project_name
  environment  = var.environment
  aws_region   = var.aws_region

  cognito_user_pool_id  = module.cognito.user_pool_id
  cognito_app_client_id = module.cognito.app_client_id

  vpc_link_id      = module.alb.vpc_link_id
  alb_listener_arn = module.alb.alb_listener_arn

  # Crea una ruta para cada microservicio definido en la variable.
  services = { for name in var.microservices : name => {} }

  access_log_group_arn = aws_cloudwatch_log_group.api_access_logs.arn
}
