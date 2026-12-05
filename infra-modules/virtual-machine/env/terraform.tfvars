subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
# The role "modtest" gives vm-lira-modtest-dev-cin.
environment         = "dev"
role                = "modtest"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# The vm subnet, made by liraspaces-foundation (virtual-network module).
subnet_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Network/virtualNetworks/vnet-lira-dev-cin/subnets/snet-lira-vm-dev-cin"

size = "Standard_B1s" # small and cheap; if Azure refuses it in Central India, try Standard_B2ats_v2

# admin_ssh_public_key is NOT written here. Before plan, apply or destroy, set it from your own public key:
#   PowerShell: $env:TF_VAR_admin_ssh_public_key = Get-Content "$HOME\.ssh\id_ed25519.pub" -Raw
#   bash:       export TF_VAR_admin_ssh_public_key="$(cat ~/.ssh/id_ed25519.pub)"

create_public_ip = false

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "virtual-machine"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
