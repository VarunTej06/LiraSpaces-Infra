subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# The delegated cae subnet, made by liraspaces-foundation (virtual-network module).
infrastructure_subnet_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Network/virtualNetworks/vnet-lira-dev-cin/subnets/snet-lira-cae-dev-cin"

# Logs go to Azure Monitor; this standalone test stores none (the log stream in the portal still works).
# To keep them, add a monitor-diagnostics target for the environment id (see the README).

# true only for testing, so the app can be opened from your laptop. The default is false.
public_network_access_enabled = true

# One small test app from Microsoft's public sample image: no registry, identity or secret needed.
# The key "modtest" gives ca-lira-modtest-dev-cin.
apps = {
  modtest = {
    image            = "mcr.microsoft.com/azuredocs/containerapps-helloworld:latest"
    target_port      = 80
    external_ingress = true
    env              = { GREETING = "hello" }
  }
}

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "container-apps"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
