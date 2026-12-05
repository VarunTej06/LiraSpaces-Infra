subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets). Creates appi-lira-dev-cin.
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# Made by the log-analytics module: apply it first.
log_analytics_workspace_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.OperationalInsights/workspaces/log-lira-dev-cin"

# Testing from a laptop, with no private link and an app that uses only the connection string.
public_network_access_enabled = true
local_authentication_enabled  = true

# To also test the Key Vault secret: apply the key-vault module with its test tfvars, make sure you
# hold "Key Vault Secrets Officer" on that vault and can reach it, then set the flag to true.
write_connection_string_secret = false
# The test vault kv-lira-dev-99-cin: the key-vault module test creates it.
key_vault_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.KeyVault/vaults/kv-lira-dev-99-cin"

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "app-insights"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
