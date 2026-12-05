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
