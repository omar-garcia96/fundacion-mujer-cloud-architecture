# --- Configuración del Backend Remoto y Provider de AWS para Producción -------
terraform {
  required_version = ">= 1.6.0"

  # Configura el estado remoto de Terraform para el ambiente de producción.
  # Utiliza una ruta (key) específica para 'prod' dentro del bucket S3 central,
  # garantizando un aislamiento total y previniendo que cambios en otros
  # ambientes afecten a producción.
  backend "s3" {
    bucket         = "fundacion-mujer-terraform-state"
    key            = "prod/terraform.tfstate"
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

  # Aplica etiquetas por defecto a todos los recursos en producción,
  # lo cual es fundamental para la gestión de costos, la automatización y la auditoría.
  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}