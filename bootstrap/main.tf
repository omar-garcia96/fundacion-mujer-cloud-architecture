# =============================================================================
# BOOTSTRAP - Terraform Remote State (S3 + DynamoDB Lock)
# Se aplica UNA sola vez, por separado, antes de tocar environments/.
# No usa backend remoto (chicken-and-egg problem): su propio state queda local
# o en un bucket ya existente gestionado manualmente.
# =============================================================================

# --- Configuración de Terraform ----------------------------------------------
terraform {
  required_version = ">= 1.6.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# --- Configuración del Provider de AWS ---------------------------------------
provider "aws" {
  # La región se toma de la variable 'aws_region'.
  region = var.aws_region
}

# --- Variables de Entrada ----------------------------------------------------
variable "aws_region" {
  description = "Región donde vive el estado remoto"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Nombre del proyecto, usado como prefijo para los recursos."
  type        = string
  default     = "fundacion-mujer"
}

# -----------------------------------------------------------------------------
# S3 bucket para el Terraform State
# -----------------------------------------------------------------------------
# Este bucket almacenará los archivos de estado (.tfstate) de cada ambiente.
resource "aws_s3_bucket" "terraform_state" {
  bucket = "${var.project_name}-terraform-state"

  lifecycle {
    # Previene la eliminación accidental del bucket de estado. Si se borra,
    # Terraform pierde la noción de la infraestructura que gestiona.
    prevent_destroy = true
  }

  tags = {
    Name    = "${var.project_name}-terraform-state"
    Purpose = "terraform-remote-state"
  }
}

# Habilita el versionado en el bucket S3.
resource "aws_s3_bucket_versioning" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  versioning_configuration {
    # El versionado es una capa de seguridad crucial: si un archivo de estado
    # se corrompe, se puede revertir a una versión anterior.
    status = "Enabled"
  }
}

# Configura el cifrado del lado del servidor para el bucket.
resource "aws_s3_bucket_server_side_encryption_configuration" "terraform_state" {
  bucket = aws_s3_bucket.terraform_state.id
  rule {
    apply_server_side_encryption_by_default {
      # Todos los objetos subidos al bucket se cifrarán automáticamente
      # usando una clave gestionada por AWS KMS.
      sse_algorithm = "aws:kms"
    }
    # Reduce el costo de las llamadas a KMS al reutilizar una clave de datos.
    bucket_key_enabled = true
  }
}

# Bloquea todo acceso público al bucket.
resource "aws_s3_bucket_public_access_block" "terraform_state" {
  bucket                  = aws_s3_bucket.terraform_state.id
  # Estas cuatro configuraciones garantizan que el bucket y sus objetos
  # nunca puedan ser expuestos públicamente, protegiendo el estado.
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# -----------------------------------------------------------------------------
# DynamoDB table para el State Lock
# -----------------------------------------------------------------------------
# Esta tabla se usa para el "locking" del estado. Evita que dos personas o
# pipelines ejecuten 'terraform apply' al mismo tiempo, lo que podría corromper el estado.
resource "aws_dynamodb_table" "terraform_lock" {
  name         = "${var.project_name}-terraform-lock"
  # Paga solo por las lecturas/escrituras realizadas, ideal para esta carga de trabajo
  # que tiene muy poco tráfico (solo al inicio y fin de un 'apply').
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID"

  # Define la clave de partición que Terraform usará para crear el item de bloqueo.
  attribute {
    name = "LockID"
    type = "S"
  }

  tags = {
    Name    = "${var.project_name}-terraform-lock"
    Purpose = "terraform-state-lock"
  }
}

# --- Salidas (Outputs) -------------------------------------------------------
# Expone los nombres de los recursos creados para que puedan ser referenciados
# fácilmente en la configuración del backend de los ambientes.
output "state_bucket_name" {
  value = aws_s3_bucket.terraform_state.bucket
}

output "lock_table_name" {
  value = aws_dynamodb_table.terraform_lock.name
}
