subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret (DESIGN.md section 5)

# Standalone test values (committed: names and ranges only, no secrets).
# role = "test" gives vnet-lira-test-dev-cin and a separate, non-overlapping range,
# so a test never collides with the real dev network made by liraspaces-foundation.
environment         = "dev"
role                = "test"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

address_space = ["10.99.0.0/16"] # test-only range, outside the dev and prod ranges

subnets = {
  pe = { address_prefix = "10.99.0.0/27" }
  vm = { address_prefix = "10.99.0.32/27" }
  cae = {
    address_prefix = "10.99.0.128/26"
    delegation = {
      service_name = "Microsoft.App/environments"
      actions      = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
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
  TerraformRoot         = "virtual-network"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
