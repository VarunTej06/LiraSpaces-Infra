subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# Server names are unique across all of Azure. If psql-lira-dev-cin is taken, set unique_suffix = "01".
unique_suffix = ""

# Cheapest size and smallest storage.
postgresql_version    = "16"
sku_name              = "B_Standard_B1ms"
storage_mb            = 32768
backup_retention_days = 7
# After ANY failed first apply, raise password_version to 2 before applying again, so the server
# and Key Vault are sure to get the same password.
password_version = 1

# The test vault made by the key-vault module with its test tfvars (kv-lira-dev-99-cin).
key_vault_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.KeyVault/vaults/kv-lira-dev-99-cin"

# Public access is on for testing from a laptop. Firewall rules hold your IP, so they are NOT here:
#   export TF_VAR_firewall_rules='{"my-laptop":{"start_ip_address":"<your public IP>","end_ip_address":"<your public IP>"}}'
public_network_access_enabled = true

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "postgresql-flexible"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
  DataClassification    = "Confidential"
}
