# =============================================================================
# MODULE: database
# Reutilizable para el patron "database-per-service": cada microservicio pasa
# engine_type = "aurora-postgresql" | "aurora-mysql" | "dynamodb"
# tal como se ve en el bloque "DATOS (DATABASE-PER-SERVICE)" del diagrama.
# =============================================================================

# ---------------------------------------------------------------------------
# Opción A: Aurora Serverless v2 (PostgreSQL o MySQL)
# ---------------------------------------------------------------------------

# --- Grupo de Seguridad para la base de datos Aurora -------------------------
resource "aws_security_group" "aurora" {
  # Se crea solo si el motor NO es DynamoDB.
  count       = var.engine_type != "dynamodb" ? 1 : 0
  name_prefix = "${var.project_name}-${var.environment}-${var.service_name}-db-"
  vpc_id      = var.vpc_id

  ingress {
    # Regla de entrada: permite conexiones ENTRANTES únicamente desde el grupo de seguridad
    # del microservicio que es dueño de esta base de datos. Es un control de acceso de red muy estricto.
    description     = "Solo el microservicio dueño puede conectarse"
    from_port       = var.engine_type == "aurora-postgresql" ? 5432 : 3306
    to_port         = var.engine_type == "aurora-postgresql" ? 5432 : 3306
    protocol        = "tcp"
    security_groups = [var.service_security_group_id]
  }

  # Regla de salida: permite a la base de datos iniciar conexiones salientes (ej. para parches).
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# --- Grupo de Subredes para la base de datos ---------------------------------
# Le indica a RDS en qué subredes privadas debe desplegar el clúster.
resource "aws_db_subnet_group" "aurora" {
  count      = var.engine_type != "dynamodb" ? 1 : 0
  name       = "${var.project_name}-${var.environment}-${var.service_name}-subnets"
  subnet_ids = var.private_subnet_ids
}

# --- Clúster de Aurora Serverless v2 -----------------------------------------
resource "aws_rds_cluster" "aurora" {
  count                   = var.engine_type != "dynamodb" ? 1 : 0
  cluster_identifier      = "${var.project_name}-${var.environment}-${var.service_name}"
  engine                  = var.engine_type == "aurora-postgresql" ? "aurora-postgresql" : "aurora-mysql"
  # Aunque el modo es 'provisioned', la configuración de 'serverlessv2_scaling_configuration'
  # y la clase de instancia 'db.serverless' lo convierten en un clúster Serverless v2.
  engine_mode             = "provisioned" 
  database_name           = replace(var.service_name, "-", "_")
  master_username         = "admin_${var.service_name}"
  # Clave: delega la gestión (creación, rotación) de la contraseña maestra a AWS Secrets Manager.
  # El microservicio leerá la contraseña desde Secrets Manager, no desde variables de entorno.
  manage_master_user_password = true
  db_subnet_group_name    = aws_db_subnet_group.aurora[0].name
  vpc_security_group_ids  = [aws_security_group.aurora[0].id]
  storage_encrypted       = true
  kms_key_id              = var.kms_key_id
  skip_final_snapshot     = var.environment != "prod"
  final_snapshot_identifier = var.environment == "prod" ? "${var.service_name}-final-snapshot" : null
  backup_retention_period = var.environment == "prod" ? 7 : 1

  # Define los límites de escalado automático para las ACU (Aurora Capacity Units).
  serverlessv2_scaling_configuration {
    min_capacity = var.min_acu
    max_capacity = var.max_acu
  }

  tags = {
    Environment = var.environment
    Service     = var.service_name
  }
}

# --- Instancias del Clúster de Aurora ----------------------------------------
# Define las instancias de cómputo que pertenecen al clúster.
resource "aws_rds_cluster_instance" "aurora" {
  count              = var.engine_type != "dynamodb" ? var.instance_count : 0
  cluster_identifier = aws_rds_cluster.aurora[0].id
  instance_class     = "db.serverless"
  engine             = aws_rds_cluster.aurora[0].engine
}

# ---------------------------------------------------------------------------
# Opción B: DynamoDB (para servicios de alto throughput / esquema flexible)
# ---------------------------------------------------------------------------

# --- Tabla de DynamoDB -------------------------------------------------------
resource "aws_dynamodb_table" "this" {
  count        = var.engine_type == "dynamodb" ? 1 : 0
  name         = "${var.project_name}-${var.environment}-${var.service_name}"
  # Modo bajo demanda: paga por lectura/escritura, sin provisionar capacidad. Ideal para cargas variables.
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = var.dynamodb_hash_key

  # Define la clave de partición de la tabla.
  attribute {
    name = var.dynamodb_hash_key
    type = "S"
  }

  point_in_time_recovery {
    enabled = true
  }

  # Cifra la tabla usando la clave KMS centralizada del módulo de seguridad.
  server_side_encryption {
    enabled     = true
    kms_key_arn = var.kms_key_id
  }

  tags = {
    Environment = var.environment
    Service     = var.service_name
  }
}
