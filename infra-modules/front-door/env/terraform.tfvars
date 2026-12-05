subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

sku_name = "Standard_AzureFrontDoor" # cheapest

origins = {
  test = {
    # A public example site, so the test needs nothing else. For a real check use the host name of
    # something you own, e.g. the web app FQDN from the container-apps module (app_fqdns).
    host_name = "www.example.com"
  }
}

# WAF: apply the waf-policy module first (same sku_name), then set enable_waf = true.
enable_waf    = false
waf_policy_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Network/frontDoorWebApplicationFirewallPolicies/wafliradevcin" # made by the waf-policy module

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "front-door"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
