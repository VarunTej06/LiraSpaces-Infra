subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret (DESIGN.md section 5)

# Standalone test values (committed: names only, no secrets).
# The key "test" gives nsg-lira-test-dev-cin, so it never clashes with the real pe/cae/vm/agents NSGs.
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

network_security_groups = {
  test = {
    rules = {
      allow-https-from-vnet = {
        priority                     = 100
        direction                    = "Inbound"
        access                       = "Allow"
        protocol                     = "Tcp"
        destination_port_ranges      = ["443"]
        source_address_prefixes      = ["VirtualNetwork"]
        destination_address_prefixes = ["*"]
        description                  = "Example rule: HTTPS from inside the VNet"
      }
      allow-web-and-api-from-two-ranges = { # several ports and several prefixes in one rule
        priority                     = 110
        direction                    = "Inbound"
        access                       = "Allow"
        protocol                     = "Tcp"
        destination_port_ranges      = ["80", "443", "8000-8100"]
        source_address_prefixes      = ["10.99.0.0/27", "10.99.0.32/27"]
        destination_address_prefixes = ["*"]
        description                  = "Example rule: three ports, two source ranges"
      }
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
  TerraformRoot         = "network-security-group"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
