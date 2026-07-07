# =============================================================================
# MODULE: cognito
# Bloque "IDENTIDAD Y ACCESO" del diagrama: crea el proveedor de identidad
# (IdP) centralizado con Amazon Cognito. Gestiona el registro, inicio de sesión
# y la emisión de tokens JWT para los usuarios de la aplicación.
# =============================================================================

# --- User Pool ---------------------------------------------------------------
# El User Pool es el directorio de usuarios. Aquí se almacenan los perfiles,
# credenciales y se definen las políticas de contraseñas y MFA.
resource "aws_cognito_user_pool" "this" {
  name = "${var.project_name}-${var.environment}-users"

  # Configuración de cómo los usuarios pueden registrarse e iniciar sesión.
  username_attributes = ["email"]
  auto_verified_attributes = ["email"]

  # Políticas de contraseña para mayor seguridad.
  password_policy {
    minimum_length    = 8
    require_lowercase = true
    require_numbers   = true
    require_symbols   = true
    require_uppercase = true
  }

  # Configuración del Multi-Factor Authentication (MFA).
  mfa_configuration = "OFF" # Se puede cambiar a "ON" u "OPTIONAL".

  # Esquema de atributos personalizados (opcional).
  # schema {
  #   name                = "tipo_documento"
  #   attribute_data_type = "String"
  #   mutable             = true
  #   required            = false
  # }

  tags = {
    Environment = var.environment
    Project     = var.project_name
  }
}

# --- App Client --------------------------------------------------------------
# Un cliente de aplicación permite que el frontend (u otra aplicación)
# interactúe con el User Pool. Es el que tiene las URLs de callback.
resource "aws_cognito_user_pool_client" "app" {
  name         = "${var.project_name}-${var.environment}-app-client"
  user_pool_id = aws_cognito_user_pool.this.id

  # No se genera un secreto de cliente para aplicaciones de lado del cliente (SPA).
  generate_secret = false

  # Flujos de autenticación permitidos.
  # 'ALLOW_USER_SRP_AUTH' es el flujo seguro recomendado.
  # 'ALLOW_REFRESH_TOKEN_AUTH' permite renovar sesiones sin volver a pedir credenciales.
  explicit_auth_flows = [
    "ALLOW_USER_SRP_AUTH",
    "ALLOW_REFRESH_TOKEN_AUTH"
  ]

  # URLs a las que Cognito puede redirigir al usuario después de un inicio de sesión exitoso.
  callback_urls = var.callback_urls

  # URLs a las que Cognito puede redirigir al usuario después de cerrar sesión.
  logout_urls = var.logout_urls

  # Scopes de OAuth2 que el cliente puede solicitar.
  # 'openid' es para OIDC, 'email' para acceder al email del usuario.
  # 'aws.cognito.signin.user.admin' permite a la app llamar a APIs de Cognito.
  allowed_oauth_scopes = ["openid", "email", "aws.cognito.signin.user.admin"]
  allowed_oauth_flows  = ["code"] # Se usa el flujo 'Authorization Code Grant'.
  allowed_oauth_flows_user_pool_client = true
}

# --- Dominio del User Pool ---------------------------------------------------
# Crea un subdominio único para alojar la UI de inicio de sesión y registro
# que Cognito provee (Hosted UI).
resource "aws_cognito_user_pool_domain" "this" {
  domain       = "${var.project_name}-${var.environment}"
  user_pool_id = aws_cognito_user_pool.this.id
}

# --- Grupos de Usuarios (Opcional) -------------------------------------------
# Permite segmentar usuarios en roles (ej. 'administradores', 'donantes').
# Se puede usar un for_each para crear múltiples grupos.
resource "aws_cognito_user_group" "admins" {
  name         = "Administradores"
  user_pool_id = aws_cognito_user_pool.this.id
  description  = "Usuarios con permisos administrativos en el sistema."
  # precedence = 0 # El 'precedence' más bajo tiene prioridad si un usuario está en varios grupos.
}