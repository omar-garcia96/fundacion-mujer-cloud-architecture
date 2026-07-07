# --- Configuración del Backend Remoto y Provider de AWS ----------------------
terraform {
  required_version = ">= 1.6.0"

  # Configura el estado remoto de Terraform. El estado se almacenará en un bucket S3
  # y se utilizará una tabla de DynamoDB para el bloqueo de estado, evitando
  # ejecuciones concurrentes que puedan corromper el estado.
  backend "s3" {
    bucket         = "fundacion-mujer-terraform-state"
    # La clave (key) es la ruta dentro del bucket donde se guardará el archivo de estado.
    # Cada ambiente tiene su propia clave para mantener los estados completamente aislados.
    key            = "dev/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "fundacion-mujer-terraform-lock"
    encrypt        = true
  }

  # Define los providers de Terraform requeridos por esta configuración.
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

# Configura el provider de AWS.
provider "aws" {
  region = var.aws_region

  # Aplica un conjunto de etiquetas por defecto a TODOS los recursos creados por
  # Terraform en este ambiente. Esto es excelente para la gestión de costos y la organización.
  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}
