subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# Test only: a public API (the default is private, reachable from the VNet) and Azure's own network, so
# no subnet is needed. The caller's address goes in with TF_VAR_authorized_ip_ranges, never in this file.
private_cluster_enabled = false
node_subnet_id          = null

sku_tier       = "Free"
node_vm_size   = "Standard_B2s"
node_min_count = 1
node_max_count = 1 # one node: the cheapest test

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "aks"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
