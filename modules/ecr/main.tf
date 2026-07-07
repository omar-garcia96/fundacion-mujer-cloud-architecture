# =============================================================================
# MODULE: ecr
# Crea un repositorio de imágenes de contenedor en Amazon ECR para un
# microservicio específico. Se instancia una vez por cada servicio.
# =============================================================================

# --- Repositorio de ECR ------------------------------------------------------
resource "aws_ecr_repository" "this" {
  # El nombre del repositorio es único por proyecto, ambiente y servicio.
  name                 = "${var.project_name}-${var.environment}-${var.service_name}"
  # Mejor práctica de seguridad: una vez que una etiqueta (ej. 'v1.0.1') se asigna a una imagen,
  # no se puede reasignar a otra. Esto garantiza la trazabilidad y evita confusiones.
  image_tag_mutability = "IMMUTABLE"

  # Escanea automáticamente las imágenes en busca de vulnerabilidades (CVEs)
  # en el momento en que se suben al repositorio.
  image_scanning_configuration {
    scan_on_push = true
  }

  # Configura el cifrado en reposo para las imágenes almacenadas.
  encryption_configuration {
    # Usa una clave gestionada por AWS KMS para cifrar las imágenes. Por defecto,
    # si no se especifica un 'kms_key', utiliza la clave gestionada por AWS para ECR.
    encryption_type = "KMS"
  }

  tags = {
    Environment = var.environment
    Service     = var.service_name
  }
}

# --- Política de Ciclo de Vida del Repositorio -------------------------------
# Define reglas para limpiar automáticamente imágenes antiguas y así controlar costos.
resource "aws_ecr_lifecycle_policy" "this" {
  repository = aws_ecr_repository.this.name

  # La política se define en formato JSON.
  policy = jsonencode({
    rules = [
      {
        rulePriority = 1
        description  = "Mantener solo las ultimas 10 imagenes"
        selection = {
          tagStatus   = "any"
          # El criterio de selección es contar imágenes.
          countType   = "imageCountMoreThan"
          # Cuando el número de imágenes supera 10...
          countNumber = 10
        }
        # ...la acción es expirar (eliminar) las más antiguas.
        action = { type = "expire" }
      }
    ]
  })
}
