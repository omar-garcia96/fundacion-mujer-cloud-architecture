# Fundación de la Mujer — Infraestructura Cloud-Native (Terraform)

Infraestructura como código que implementa la arquitectura cloud-native, multicuenta,
orientada a eventos y segura diseñada para la Fundación de la Mujer de Colombia.
Replica exactamente el flujo del diagrama de arquitectura: Cognito → API Gateway →
VPC Link → ALB interno → Microservicios en ECS/Fargate → Bases de datos
(database-per-service) → EventBridge/SQS/SNS, con seguridad y observabilidad
transversales.

## Estructura del repositorio

```
.
├── bootstrap/              # Crea el bucket S3 + tabla DynamoDB del remote state (se aplica UNA vez)
├── modules/                # Módulos reutilizables (usados por los 3 ambientes)
│   ├── networking/         # VPC, subnets públicas/privadas, NAT Gateway, VPC Endpoints
│   ├── security-iam/       # KMS, GuardDuty, Security Hub, Config, CloudTrail
│   ├── cognito/            # IdP centralizado (OIDC/SAML), grupos, federación
│   ├── ecr/                # Repositorio de imágenes con escaneo automático
│   ├── alb/                # ALB interno + VPC Link hacia API Gateway
│   ├── ecs-service/        # Microservicio Fargate reutilizable (task def, IAM
│   │                         least-privilege, secrets, target group, autoscaling)
│   ├── database/           # Aurora Serverless v2 o DynamoDB (database-per-service)
│   ├── eventing/           # EventBridge + SQS (con DLQ) + SNS
│   ├── api-gateway/        # HTTP API con Cognito JWT Authorizer + VPC Link
│   └── observability/      # Cluster ECS, dashboard y alarmas de CloudWatch
├── environments/
│   ├── dev/                # Ambiente de desarrollo (recursos mínimos, bajo costo)
│   ├── staging/            # Ambiente de pre-producción (paridad con prod)
│   └── prod/                # Producción (alta disponibilidad, más capacidad)
└── .github/workflows/
    ├── terraform-plan.yml   # Se activa al abrir un PR (dev/staging/main): init, validate, plan
    └── terraform-apply.yml  # Se activa al fusionar el PR: aplica el mismo tfplan revisado
```

## Prerrequisitos

- Terraform >= 1.6.0
- AWS CLI configurado con credenciales válidas
- Una cuenta (o cuentas) de AWS ya organizadas bajo AWS Organizations, según la
  estrategia multicuenta del diagrama (seguridad, red, plataforma, workloads)

## 1. Bootstrap (una sola vez)

El estado remoto de Terraform (S3 + DynamoDB lock) se crea por separado, ya que
no puede depender de sí mismo (*chicken-and-egg problem*):

```bash
cd bootstrap
terraform init
terraform apply
```

Esto crea:
- `fundacion-mujer-terraform-state` (bucket S3, versionado + cifrado KMS)
- `fundacion-mujer-terraform-lock` (tabla DynamoDB para locking)

## 2. Modelo de ramas y ambientes

Cada ambiente tiene su propia rama, y cada rama mapea 1:1 a un ambiente y a su
`key` dentro del mismo bucket de state (`dev/terraform.tfstate`,
`staging/terraform.tfstate`, `prod/terraform.tfstate`), por lo que un cambio en
una rama **nunca** afecta a otra:

```
rama dev      → Environment "dev"
rama staging  → Environment "staging"
rama main     → Environment "prod"
```

Para desplegar manualmente (fuera del pipeline):

```bash
cd environments/dev      # o staging / prod
terraform init
terraform plan  -out=tfplan
terraform apply tfplan
```

## 3. Flujo de CI/CD: Pull Request → Plan → Merge → Apply

```
PR hacia dev/staging/main  →  terraform-plan.yml  →  revisión humana  →  merge  →  terraform-apply.yml
```

El pipeline vive en dos workflows separados, cada uno con **un solo proceso
reutilizado** para los 3 ambientes (el ambiente se resuelve dinámicamente según
la rama destino del PR, no se duplica el job por ambiente):

1. **`terraform-plan.yml`** (al abrir/actualizar un PR): resuelve el ambiente
   según `github.base_ref`, corre `init` → `validate` → `plan`, y sube el
   archivo `tfplan` como artefacto para su revisión.
2. **`terraform-apply.yml`** (al fusionar el PR): descarga ese mismo `tfplan`
   y lo aplica tal cual — nunca genera un plan nuevo, para garantizar que lo
   aplicado es exactamente lo que se revisó en el PR.
3. **`prod`** (PRs hacia `main`): requiere **aprobación manual** vía GitHub
   Environment protection rules (configurar *required reviewers* en
   Settings > Environments > prod).

Las variables de cada ambiente (`terraform.tfvars`) se generan en tiempo de
ejecución a partir de las Variables/Secrets del Environment de GitHub
correspondiente — no se versionan en el repositorio.

## 4. Reutilización de módulos

El módulo `ecs-service` se instancia una vez por microservicio usando `for_each`
en `environments/<env>/main.tf`:

```hcl
module "ecs_service" {
  source   = "../../modules/ecs-service"
  for_each = var.service_config
  ...
}
```

Así, agregar un nuevo microservicio (ej. "donaciones") es solo cuestión de:
1. Agregarlo a `microservices` en `variables.tf`
2. Agregar su configuración en `service_config` y `service_db_config`
3. Correr `terraform plan` / `apply`

Ningún módulo necesita duplicarse — es el mismo patrón que discutimos para
garantizar escalabilidad y colaboración entre equipos.

## 5. Seguridad y cumplimiento

- Cifrado en reposo con KMS (rotación automática) para Aurora, DynamoDB, SQS, SNS y S3.
- Cada microservicio tiene su propio `IAM Task Role` con permisos mínimos
  (least privilege) — nunca comparte credenciales con otro servicio.
- Credenciales de base de datos en **Secrets Manager**, nunca en variables de entorno planas.
- Imágenes en **ECR** con escaneo automático (`scan_on_push`).
- Diseño alineado con la Ley 1581 de 2012 (Habeas Data) de Colombia para el
  tratamiento de datos personales sensibles.

## 6. Notas de costos por ambiente

- **dev**: GuardDuty/Security Hub desactivados, Aurora en modo serverless mínimo
  (0.5 ACU), 1 tarea por servicio — pensado para bajo costo.
- **staging**: paridad funcional con prod pero con menor capacidad.
- **prod**: alta disponibilidad (mínimo 2 tareas por servicio, autoscaling hasta
  10), servicios de seguridad activos, snapshot final antes de cualquier destroy.
