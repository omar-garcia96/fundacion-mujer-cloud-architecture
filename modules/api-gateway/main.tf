# =============================================================================
# MODULE: api-gateway
# Bloque "API Y CONTROL DE TRAFICO" del diagrama: punto unico de entrada,
# valida el JWT emitido por Cognito y enruta via VPC Link hacia el ALB
# interno de cada microservicio.
# =============================================================================

# --- API Gateway (HTTP API) --------------------------------------------------
resource "aws_apigatewayv2_api" "this" {
  name          = "${var.project_name}-${var.environment}-api"
  protocol_type = "HTTP"

  cors_configuration {
    allow_origins = var.cors_allow_origins
    allow_methods = ["GET", "POST", "PUT", "DELETE", "OPTIONS"]
    allow_headers = ["Authorization", "Content-Type"]
  }
}

# --- Autorizador JWT de Cognito ----------------------------------------------
# Valida los tokens JWT que los clientes envían en la cabecera 'Authorization'.
resource "aws_apigatewayv2_authorizer" "cognito" {
  api_id           = aws_apigatewayv2_api.this.id
  authorizer_type  = "JWT"
  identity_sources = ["$request.header.Authorization"]
  name             = "${var.project_name}-${var.environment}-cognito-authorizer"

  jwt_configuration {
    # Especifica qué 'audience' (cliente de Cognito) es válido.
    audience = [var.cognito_app_client_id]
    # Especifica el 'issuer' (el User Pool de Cognito) que emitió el token.
    issuer   = "https://cognito-idp.${var.aws_region}.amazonaws.com/${var.cognito_user_pool_id}"
  }
}

# --- Integración con el ALB interno vía VPC Link -----------------------------
# Crea una integración por cada microservicio definido en la variable 'services'.
resource "aws_apigatewayv2_integration" "services" {
  for_each               = var.services
  api_id                 = aws_apigatewayv2_api.this.id
  integration_type       = "HTTP_PROXY"
  integration_method     = "ANY"
  integration_uri        = var.alb_listener_arn
  connection_type        = "VPC_LINK"
  # Conecta la API Gateway con la VPC a través del VPC Link creado en el módulo 'alb'.
  connection_id          = var.vpc_link_id
  payload_format_version = "1.0"
}

# --- Rutas para cada microservicio -------------------------------------------
# Crea una ruta por cada microservicio, ej: /usuarios/*, /donaciones/*
resource "aws_apigatewayv2_route" "services" {
  for_each  = var.services
  api_id    = aws_apigatewayv2_api.this.id
  route_key = "ANY /${each.key}/{proxy+}"
  target    = "integrations/${aws_apigatewayv2_integration.services[each.key].id}"

  authorization_type = "JWT"
  authorizer_id      = aws_apigatewayv2_authorizer.cognito.id
}

# --- Etapa de despliegue (Stage) ---------------------------------------------
# Publica la API en una URL invocable y aplica configuraciones globales.
resource "aws_apigatewayv2_stage" "this" {
  api_id      = aws_apigatewayv2_api.this.id
  name        = var.environment
  auto_deploy = true

  default_route_settings {
    throttling_burst_limit = var.throttling_burst_limit
    throttling_rate_limit  = var.throttling_rate_limit
  }

  access_log_settings {
    destination_arn = var.access_log_group_arn
    format          = jsonencode({
      requestId      = "$context.requestId"
      ip              = "$context.identity.sourceIp"
      requestTime     = "$context.requestTime"
      httpMethod      = "$context.httpMethod"
      routeKey        = "$context.routeKey"
      status          = "$context.status"
      integrationErr  = "$context.integrationErrorMessage"
    })
  }
}
