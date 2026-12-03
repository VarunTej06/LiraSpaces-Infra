subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret (DESIGN.md section 5)

# Committed: no secrets and no IP address.
# The firewall IP is passed outside git:
#   PowerShell:  $env:TF_VAR_allowed_ip_addresses = '["<your-public-ip>"]'
#   bash:        export TF_VAR_allowed_ip_addresses='["<your-public-ip>"]'
tags = {
  Application           = "Lira Spaces"
  Owner                 = "Varun"
  CostCenter            = "CC-Bootstrap"
  CostCenterEnvironment = "CC-Bootstrap"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  Purpose               = "State management - Bootstrap-Resources"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "high"
}

# Management lock on the resource group (CanNotDelete). Off while testing so destroy works; switch it on when needed.
resource_group_lock_enabled = false
