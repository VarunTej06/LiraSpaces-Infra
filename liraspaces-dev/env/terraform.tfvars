subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret (DESIGN.md section 5)

# dev (committed: names only, no secrets, no IP address).
# To browse blobs from your laptop set public access and your IP outside git:
#   attachments_public_network_access = "Enabled" (in this file) and
#   $env:TF_VAR_allowed_ip_addresses = '["<your-public-ip>"]'
cors_allowed_origins = [] # add the dev site address when it exists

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

# Attachment malware-scan pipeline (ADR-0016).
# Keep false on the first apply: the Event Grid topic identity must get its roles before the event
# subscription exists. After the first apply succeeds, set it to true and apply again.
create_scan_subscription = false

# Placeholders: the owner sets the real public https address of the API and the Application ID URI of its Entra app.
api_base_url      = "https://api.example.invalid"
scan_api_audience = "api://309ad858-f44d-4456-a4ec-b633ce1468da" # Application ID URI of the rehearsal Entra app (an identifier, not a secret)

# Alert receivers are never committed: $env:TF_VAR_alert_email_receivers = '{"name":"address"}'
