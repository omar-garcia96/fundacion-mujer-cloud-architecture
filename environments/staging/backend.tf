# --- Configuración del Backend Remoto y Provider de AWS para Staging ---------
terraform {
  required_version = ">= 1.6.0"

  # Configura el estado remoto de Terraform para el ambiente de staging.
  # El estado se almacena en un bucket S3 centralizado, pero en una ruta (key)
  # específica para staging, garantizando un aislamiento total de otros ambientes.
  backend "s3" {
    bucket         = "fundacion-mujer-terraform-state"
    key            = "staging/terraform.tfstate"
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