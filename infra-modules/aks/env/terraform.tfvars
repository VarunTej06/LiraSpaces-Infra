subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# Test only; the default is a private cluster. A public API lets a friend test from a laptop, and Azure
# makes its own node network (node_subnet_id stays null). The caller's IP goes in TF_VAR_authorized_ip_ranges
# (for example ["x.x.x.x/32"]); never write it here. Never set this in prod. For a private test, remove
# this line and set node_subnet_id (snet-lira-aks-dev-cin), then run terraform from inside the VNet.
private_cluster_enabled = false

sku_tier       = "Standard"
node_vm_size   = "Standard_D4ds_v5"
node_min_count = 1 # test only: one node saves quota; the three zones stay in the config
node_max_count = 1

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
