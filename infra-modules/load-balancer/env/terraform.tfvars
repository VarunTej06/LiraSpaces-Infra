subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
# The role "modtest" gives lb-lira-modtest-dev-cin.
environment         = "dev"
role                = "modtest"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# Internal load balancer with an address in the vm subnet (made by liraspaces-foundation).
internal  = true
subnet_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Network/virtualNetworks/vnet-lira-dev-cin/subnets/snet-lira-vm-dev-cin"

probes = {
  ssh = { port = 22 } # TCP check on SSH, which a fresh Ubuntu VM already answers
}

rules = {
  ssh = { frontend_port = 22, backend_port = 22, probe_key = "ssh" }
}

# Empty, so the module can be tested without a VM. To add the test VM of the virtual-machine module
# (apply that first), uncomment the three lines inside the braces.
backend_network_interfaces = {
  # vm = {
  #   network_interface_id  = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Network/networkInterfaces/nic-lira-vmmodtest-dev-cin"
  #   ip_configuration_name = "ipconfig-lira-vmmodtest-dev-cin" }
}

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "load-balancer"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
