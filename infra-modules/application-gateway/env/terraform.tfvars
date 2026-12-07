subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# A subnet used only by the gateway. It is NOT in liraspaces-foundation yet (DESIGN.md section 11,
# decision 3): the owner adds snet-lira-agw-dev-cin first.
subnet_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Network/virtualNetworks/vnet-lira-dev-cin/subnets/snet-lira-agw-dev-cin"

# Cheapest: scales to zero instances when idle. It still costs money, so destroy right after testing.
min_capacity = 0
max_capacity = 2

# Detection logs only; a test needs no blocking. Use Prevention in real use.
waf_mode = "Detection"

# A test backend: a public site, so no server is needed. Replace with the Container Apps address in real use.
backend_pools = {
  web = { fqdns = ["example.com"] }
}

probes = {
  web = { protocol = "Https", path = "/" }
}

backend_http_settings = {
  web = { port = 443, protocol = "Https", probe_key = "web" }
}

# Http only for the test, so no certificate is needed.
listeners = {
  web = { port = 80, protocol = "Http" }
}

routing_rules = {
  web = {
    priority                  = 100
    listener_key              = "web"
    backend_pool_key          = "web"
    backend_http_settings_key = "web"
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
  TerraformRoot         = "application-gateway"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
