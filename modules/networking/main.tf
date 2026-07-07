# =============================================================================
# MODULE: networking
# Bloque "RED" del diagrama: crea la infraestructura de red fundamental,
# incluyendo la VPC, subredes públicas y privadas, NAT Gateways para
# permitir el acceso a internet desde las subredes privadas, y VPC Endpoints
# para comunicación privada con servicios de AWS.
# =============================================================================

# Obtiene las zonas de disponibilidad (AZs) disponibles en la región actual.
data "aws_availability_zones" "available" {
  state = "available"
}

# --- Virtual Private Cloud (VPC) ---------------------------------------------
# Crea una red virtual lógicamente aislada para la aplicación.
resource "aws_vpc" "this" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name        = "${var.project_name}-${var.environment}-vpc"
    Environment = var.environment
  }
}

# --- Subredes Públicas -------------------------------------------------------
# Estas subredes tienen una ruta directa al Internet Gateway. Se usan para
# recursos que deben ser accesibles desde internet (como un ALB público) o que
# necesitan una IP pública, como el NAT Gateway.
resource "aws_subnet" "public" {
  count                   = length(var.public_subnet_cidrs)
  vpc_id                  = aws_vpc.this.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  availability_zone       = data.aws_availability_zones.available.names[count.index] # Distribuye las subredes en diferentes AZs para alta disponibilidad.
  map_public_ip_on_launch = true

  tags = {
    Name        = "${var.project_name}-${var.environment}-public-${count.index + 1}"
    Environment = var.environment
    Tier        = "public"
  }
}

# --- Subredes Privadas -------------------------------------------------------
# Estas subredes NO tienen una ruta directa a internet. Los recursos aquí
# (tareas de Fargate, bases de datos) están protegidos del acceso externo.
resource "aws_subnet" "private" {
  count             = length(var.private_subnet_cidrs)
  vpc_id            = aws_vpc.this.id
  cidr_block        = var.private_subnet_cidrs[count.index]
  availability_zone = data.aws_availability_zones.available.names[count.index] # También se distribuyen para alta disponibilidad.

  tags = {
    Name        = "${var.project_name}-${var.environment}-private-${count.index + 1}"
    Environment = var.environment
    Tier        = "private"
  }
}

# --- Internet Gateway (IGW) --------------------------------------------------
# Permite la comunicación entre la VPC y el internet.
resource "aws_internet_gateway" "this" {
  vpc_id = aws_vpc.this.id
  tags = {
    Name = "${var.project_name}-${var.environment}-igw"
  }
}

# --- NAT Gateway -------------------------------------------------------------
# Permite a los recursos en subredes privadas (ej. Fargate) iniciar conexiones
# salientes a internet (ej. para descargar parches) sin permitir conexiones entrantes.
resource "aws_eip" "nat" {
  domain = "vpc"
  tags = {
    Name = "${var.project_name}-${var.environment}-nat-eip"
  }
}

# El NAT Gateway se coloca en una subred pública.
resource "aws_nat_gateway" "this" {
  allocation_id = aws_eip.nat.id
  subnet_id     = aws_subnet.public[0].id

  tags = {
    Name = "${var.project_name}-${var.environment}-nat"
  }
  depends_on = [aws_internet_gateway.this]
}

# --- Tablas de Rutas ---------------------------------------------------------
# Definen cómo se dirige el tráfico de red.
# Tabla de rutas para las subredes públicas: el tráfico a internet (0.0.0.0/0) va al IGW.
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.this.id
  }
  tags = { Name = "${var.project_name}-${var.environment}-public-rt" }
}

# Asocia la tabla de rutas pública con todas las subredes públicas.
resource "aws_route_table_association" "public" {
  count          = length(aws_subnet.public)
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

# Tabla de rutas para las subredes privadas: el tráfico a internet (0.0.0.0/0) va al NAT Gateway.
resource "aws_route_table" "private" {
  vpc_id = aws_vpc.this.id
  route {
    cidr_block     = "0.0.0.0/0"
    nat_gateway_id = aws_nat_gateway.this.id
  }
  tags = { Name = "${var.project_name}-${var.environment}-private-rt" }
}

# Asocia la tabla de rutas privada con todas las subredes privadas.
resource "aws_route_table_association" "private" {
  count          = length(aws_subnet.private)
  subnet_id      = aws_subnet.private[count.index].id
  route_table_id = aws_route_table.private.id
}

# --- VPC Endpoints -----------------------------------------------------------
# Permiten a los recursos de la VPC comunicarse con servicios de AWS de forma
# privada, sin que el tráfico salga a internet. Mejora la seguridad y puede reducir costos.
# Grupo de seguridad para los endpoints de tipo "Interface".
resource "aws_security_group" "vpc_endpoints" {
  name_prefix = "${var.project_name}-${var.environment}-vpce-"
  vpc_id      = aws_vpc.this.id

  # Permite el tráfico HTTPS entrante desde cualquier recurso dentro de la VPC.
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = [var.vpc_cidr]
  }

  # Permite todo el tráfico saliente.
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "${var.project_name}-${var.environment}-vpce-sg" }
}

# Endpoint de tipo "Gateway" para S3. Es una entrada en la tabla de rutas.
resource "aws_vpc_endpoint" "s3" {
  vpc_id            = aws_vpc.this.id
  service_name      = "com.amazonaws.${var.aws_region}.s3"
  vpc_endpoint_type = "Gateway"
  route_table_ids   = [aws_route_table.private.id]
}

# Endpoint de tipo "Interface" para Secrets Manager. Crea una ENI en las subredes privadas.
resource "aws_vpc_endpoint" "secretsmanager" {
  vpc_id              = aws_vpc.this.id
  service_name        = "com.amazonaws.${var.aws_region}.secretsmanager"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = aws_subnet.private[*].id
  security_group_ids  = [aws_security_group.vpc_endpoints.id]
  private_dns_enabled = true
}

# Endpoint para la API de ECR (ej. para describir repositorios).
resource "aws_vpc_endpoint" "ecr_api" {
  vpc_id              = aws_vpc.this.id
  service_name        = "com.amazonaws.${var.aws_region}.ecr.api"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = aws_subnet.private[*].id
  security_group_ids  = [aws_security_group.vpc_endpoints.id]
  private_dns_enabled = true
}

# Endpoint para el registry de ECR (para hacer 'docker pull/push').
resource "aws_vpc_endpoint" "ecr_dkr" {
  vpc_id              = aws_vpc.this.id
  service_name        = "com.amazonaws.${var.aws_region}.ecr.dkr"
  vpc_endpoint_type   = "Interface"
  subnet_ids          = aws_subnet.private[*].id
  security_group_ids  = [aws_security_group.vpc_endpoints.id]
  private_dns_enabled = true
}
