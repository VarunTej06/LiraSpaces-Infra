subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# Registry names are unique across all of Azure. If acrliradevcin is taken, set unique_suffix = "01".
unique_suffix = ""

# Cheapest SKU for a test. Basic cannot switch public access off, so it is on here.
sku                           = "Basic"
public_network_access_enabled = true

# Empty so Contributor is enough. To test AcrPull (needs "Role Based Access Control Administrator"):
# pull_principal_ids = { "modtest" = "<principal id output by the identity module>" }
pull_principal_ids = {}

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "container-registry"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
