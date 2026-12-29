subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret (DESIGN.md section 5)

# prod (committed: names only, no secrets, no IP address).
# Public for now except PostgreSQL (DESIGN.md, 30 Dec 2026). To apply from a laptop set, outside git:
#   -var bootstrap_public_access=true and TF_VAR_allowed_ip_addresses (database firewall, for the migration)
# Also set TF_VAR_alert_email_receivers. The database must be started before any apply.
bootstrap_public_access = false

tags = {
  Application           = "Lira Spaces"
  Owner                 = "Varun"
  CostCenter            = "CC-Prod"
  CostCenterEnvironment = "CC-Prod"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  Purpose               = "Lira Spaces Prod-Resources"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "high"
}

# Malware-scan pipeline, as in dev. On the very first apply keep create_scan_subscription false (the topic identity needs its roles first).
create_scan_pipeline              = true
create_scan_subscription          = true
malware_scanning_cap_gb_per_month = 1
scan_api_audience                 = "api://309ad858-f44d-4456-a4ec-b633ce1468da" # the same Entra app as dev (an identifier, not a secret)

# Container apps: false until the images are in acrliraprodcin and the secret database-url exists.
create_container_apps = true
web_image_tag         = "prod-2"
api_image_tag         = "prod"

# Database: stopped at 18:00 IST every day; start it by hand when needed and before an apply.
create_db_schedule = true
db_stop_time       = "18:00"

# Only the database keeps a private endpoint for now.
private_endpoint_keys = ["psql"]

# The web app's default address, allowed by the attachments CORS (no custom domain yet).
web_default_origin = "https://ca-lira-web-prod-cin.blackhill-2bd16069.centralindia.azurecontainerapps.io"

# Google sign-in, on by default in prod (30 Dec 2026). The client id is an identifier; the secret and token key are Key Vault secrets.
google_client_id = "258895473399-ppfpe00ptve9kd0jntv2ssj0tuio6gmv.apps.googleusercontent.com"

# Public address of prod. The DNS records (A @ and TXT asuid) are at the DNS host; the certificate is bound with az (README).
enable_web_custom_domain = true
web_custom_domain        = "liraspaces.com"
enable_web_www_domain    = true
