subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# The two firewall subnets are NOT in liraspaces-foundation yet (DESIGN.md section 11, decision 3):
# the owner adds them first. Azure fixes their names. Ids use the dev VNet.
firewall_subnet_id   = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Network/virtualNetworks/vnet-lira-dev-cin/subnets/AzureFirewallSubnet"
management_subnet_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Network/virtualNetworks/vnet-lira-dev-cin/subnets/AzureFirewallManagementSubnet"

sku_tier = "Basic" # cheapest; it still costs money every hour, so destroy right after testing

# One example rule: allow HTTPS to one website from the vm subnet range (10.10.0.0/16 is the dev VNet).
rule_collection_groups = {
  egress = {
    priority = 200
    application_rule_collections = {
      allowweb = {
        priority = 200
        action   = "Allow"
        rules = {
          github = {
            protocols         = [{ type = "Https", port = 443 }]
            source_addresses  = ["10.10.0.0/16"]
            destination_fqdns = ["github.com"]
          }
        }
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
  TerraformRoot         = "azure-firewall"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
