subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# The role "modtest" gives app-lira-modtest-dev-cin (the name must be unique in all of Azure).
role = "modtest"

sku_name = "P1v3" # Premium v3: VNet integration and private endpoints

# Test only; the default is private. Public access lets a friend test from a laptop without the
# foundation subnets. Never set it in prod. For a private test, remove this line and set
# virtual_network_subnet_id (snet-lira-app-dev-cin, delegated to Microsoft.Web/serverFarms).
public_network_access_enabled = true

application_stack = { node_version = "20-lts" }

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "app-service"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
