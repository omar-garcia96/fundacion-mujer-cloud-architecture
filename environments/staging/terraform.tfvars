project_name = "fundacion-mujer"
environment  = "staging"
aws_region   = "us-east-1"

enable_security_services = true
enable_federation        = false

cognito_callback_urls = ["https://staging.fundacionmujer.org/callback"]
cognito_logout_urls   = ["https://staging.fundacionmujer.org/logout"]
notification_emails   = ["plataforma-staging@fundacionmujer.org"]
