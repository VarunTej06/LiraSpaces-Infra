subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret (DESIGN.md section 5)

# Standalone test values (committed: names and ids only, no secrets).
# Replace the placeholder VNet id with the real dev VNet id from liraspaces-foundation's outputs
# (the table in CONTRIBUTING.md) before you plan. The value below is a placeholder and will not plan.
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

zones = {
  "privatelink.blob.core.windows.net" = {
    role = "blob"
    vnet_ids = [
      "/subscriptions/<subscription-id>/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Network/virtualNetworks/vnet-lira-dev-cin",
    ]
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
  TerraformRoot         = "private-dns-zone"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
