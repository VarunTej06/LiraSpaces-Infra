subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# The role "modtest" gives ci-lira-modtest-dev-cin.
role = "modtest"

# Test only; the default is a Private address. "None" gives the group no address at all, so it needs
# no subnet and is not reachable from the internet. Never use "Public" in prod. For a private test,
# remove this line and set subnet_id (snet-lira-aci-dev-cin, delegated to Microsoft.ContainerInstance/containerGroups).
ip_address_type = "None"

containers = {
  hello = { image = "mcr.microsoft.com/azuredocs/aci-helloworld:latest", cpu = 0.5, memory = 1 }
}

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "container-instances"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
