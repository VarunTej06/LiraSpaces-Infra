subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# 99 keeps this test vault away from the real dev name kv-lira-dev-cin: a deleted vault
# keeps its name reserved. Gives kv-lira-dev-99-cin.
unique_suffix = "99"

# Placeholder: set the real one with `az account show --query tenantId -o tsv`.
tenant_id = "00000000-0000-0000-0000-000000000000"

sku_name                   = "standard"
purge_protection_enabled   = false # so the test vault can be removed completely
soft_delete_retention_days = 7

# Public access is on for testing from a laptop. Your IP is NOT written here:
#   export TF_VAR_allowed_ip_addresses='["<your public IP>"]'
public_network_access_enabled = true

# To test a role (needs "Role Based Access Control Administrator" on the resource group):
# role_assignments = {
#   "me-secrets" = {
#     principal_id         = "<your object id: az ad signed-in-user show --query id -o tsv>"
#     role_definition_name = "Key Vault Secrets Officer"
#   }
# }
role_assignments = {}

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "key-vault"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
  DataClassification    = "Confidential"
}
