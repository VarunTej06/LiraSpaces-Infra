subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# The role "modtest" gives logic-lira-modtest-dev-cin.
role = "modtest"

sku_name = "WS1" # Workflow Standard: VNet integration and private endpoints

# Subnet for outbound VNet integration, delegated to Microsoft.Web/serverFarms (shared with app-service).
# It is NOT in liraspaces-foundation yet (DESIGN.md section 11, decision 3): the owner adds it first.
virtual_network_subnet_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Network/virtualNetworks/vnet-lira-dev-cin/subnets/snet-lira-app-dev-cin"

# A storage account made for the test (for example with the storage-account module). The key comes
# from TF_VAR_storage_account_access_key; never write it here.
storage_account_name = "saliramodtestdevcin"

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "logic-app"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
