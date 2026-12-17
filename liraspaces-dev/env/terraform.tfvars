subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret (DESIGN.md section 5)

# dev (committed: names only, no secrets, no IP address).
# Everything is private. To apply from a laptop (Terraform writes Key Vault secrets, queues and containers
# over the data plane) set, outside git:
#   bootstrap_public_access = true (in this file, or -var) and
#   $env:TF_VAR_allowed_ip_addresses = '["<your-public-ip>"]'
# Also set $env:TF_VAR_vm_admin_ssh_public_key (the .pub key of the deployment VM) and $env:TF_VAR_alert_email_receivers.
bootstrap_public_access = false

tags = {
  Application           = "Lira Spaces"
  Owner                 = "Varun"
  CostCenter            = "CC-Dev"
  CostCenterEnvironment = "CC-Dev"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  Purpose               = "Lira Spaces Dev-Resources"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}

# Attachment malware-scan pipeline (ADR-0016), only with create_scan_pipeline = true.
# Keep false on the first apply: the Event Grid topic identity must get its roles before the event
# subscription exists. After the first apply succeeds, set it to true and apply again.
create_scan_subscription = true

# The malware-scan pipeline is on (DESIGN.md, 15 Dec 2026, attachments and scan in dev). Defender scans at most 1 GB a month in dev.
create_scan_pipeline              = true
malware_scanning_cap_gb_per_month = 1

# Scan pipeline only: the Application ID URI of the Entra app that protects the scan endpoints.
scan_api_audience = "api://309ad858-f44d-4456-a4ec-b633ce1468da" # Application ID URI of the rehearsal Entra app (an identifier, not a secret)

# Alert receivers are never committed: $env:TF_VAR_alert_email_receivers = '{"name":"address"}'

# Container apps: true now (15 Dec 2026): the images liraspaces-web and liraspaces-api are in acrliradevcin and the secret database-url exists. Set false to remove the apps.
create_container_apps = true
web_image_tag         = "dev"
api_image_tag         = "dev"

# Google sign-in: the OAuth client id (an identifier, not a secret). The client secret and the token key are Key Vault
# secrets (google-client-secret, token-encryption-key) read by the API's identity.
google_client_id = "258895473399-ppfpe00ptve9kd0jntv2ssj0tuio6gmv.apps.googleusercontent.com"

# Custom domain of the web app (pass 3, 15 Dec 2026): the CNAME dev and the TXT asuid.dev records exist at the DNS host.
enable_web_custom_domain = true
web_custom_domain        = "dev.liraspaces.com"

# Database schedule (decided 17 Dec 2026): the Automation account starts psql-lira-dev-cin at 09:00 IST Monday to Friday
# and stops it at 21:00 IST every day (about Rs 550 a day saved while stopped). The server refuses changes while stopped:
# start it by hand before a terraform apply on this root. Times and days: db_start_time, db_stop_time, db_start_days, db_stop_days.
create_db_schedule = true

# Private endpoints (decided 17 Dec 2026, cost): dev keeps only the database endpoint. The others (kv, attblob, funcblob, funcqueue)
# cost about Rs 600 a month each; their services take traffic from any address with Entra authentication only. Prod keeps all five.
private_endpoint_keys = ["psql"]
