subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner
data_location       = "India"
unique_suffix       = "" # set two digits, e.g. "01", if Azure says the name is taken

# To test the Key Vault secret: apply the key-vault module with its test tfvars (with your IP allowed),
# make sure you have Key Vault Secrets Officer on that vault, then set write_connection_string_secret = true.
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
  TerraformRoot         = "communication-services"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
