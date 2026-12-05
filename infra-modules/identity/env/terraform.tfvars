subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

identities = ["modtest"] # gives id-lira-modtest-dev-cin

# Role assignments are left empty so Contributor is enough for the test. To test them
# (needs "Role Based Access Control Administrator" on the resource group), replace with:
# role_assignments = {
#   "modtest-reader" = {
#     identity_key         = "modtest"
#     scope                = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin" # made by liraspaces-foundation
#     role_definition_name = "Reader"
#   }
# }
role_assignments = {}

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "identity"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
