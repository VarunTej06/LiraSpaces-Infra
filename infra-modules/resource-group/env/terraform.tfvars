# Standalone test values (committed: names only, no secrets).
# role = "test" makes the name rg-lira-test-dev-cin, so it never clashes with the real rg-lira-dev-cin.
# This module is the owner's: friends never create resource groups (rule 24).
environment = "dev"
role        = "test"

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "resource-group"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
