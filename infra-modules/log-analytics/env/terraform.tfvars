subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names only, no secrets). Creates log-lira-dev-cin.
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

sku               = "PerGB2018"
retention_in_days = 30 # the shortest this module allows
daily_quota_gb    = 1  # caps the daily ingestion while testing

# Testing from a laptop, with no private link: allow the public endpoints.
public_network_access_enabled = true

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "log-analytics"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
