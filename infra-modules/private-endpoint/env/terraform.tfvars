subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret (DESIGN.md section 5)

# Standalone test values (committed: names and ids only, no secrets).
# The ids below are PLACEHOLDERS and will not plan. Fill them from the table in CONTRIBUTING.md:
#   subnet_id            - the 'pe' subnet id from liraspaces-foundation's outputs
#   private_dns_zone_ids - the zone id from the private-dns-zone module
#   target_resource_id   - a resource YOU created for the test (e.g. your own test storage account)
environment         = "dev"
role                = "modtest"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

subnet_id          = "/subscriptions/<subscription-id>/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Network/virtualNetworks/vnet-lira-dev-cin/subnets/snet-lira-pe-dev-cin"
target_resource_id = "/subscriptions/<subscription-id>/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Storage/storageAccounts/<your-test-account>"
subresource_names  = ["blob"]

private_dns_zone_ids = [
  "/subscriptions/<subscription-id>/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Network/privateDnsZones/privatelink.blob.core.windows.net",
]

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "private-endpoint"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
