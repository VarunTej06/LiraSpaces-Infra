subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# The role "modtest" gives func-lira-modtest-dev-cin (the name must be unique in all of Azure).
role = "modtest"

sku_name = "EP1" # Elastic Premium: VNet integration and private endpoints (always_on stays false)
# sku_name = "FC1" # Flex Consumption: see the commented FC1 block below (swap the lines and the subnet)

# Test only; the default is private. Public access lets a friend test from a laptop without the
# foundation subnets. Never set it in prod. For a private test, remove this line and set
# virtual_network_subnet_id (snet-lira-app-dev-cin, delegated to Microsoft.Web/serverFarms).
public_network_access_enabled = true

# A storage account made for the test (for example with the storage-account module); the function
# app's identity needs the storage roles on it before any function runs (see the README).
storage_account_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Storage/storageAccounts/saliramodtestdevcin"

application_stack = { node_version = "20" }

# ---- FC1 (Flex Consumption) example: set sku_name = "FC1", remove application_stack, and use these instead ----
# For a private FC1 test the subnet must be snet-lira-func-dev-cin, delegated to Microsoft.App/environments (not yet in the foundation).
# virtual_network_subnet_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Network/virtualNetworks/vnet-lira-dev-cin/subnets/snet-lira-func-dev-cin"
# runtime_name           = "node"
# runtime_version        = "22"
# maximum_instance_count = 40
# instance_memory_in_mb  = 2048

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "function-app"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
