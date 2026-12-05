subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret (DESIGN.md section 5)

# Standalone test values (committed: names only, no secrets).
# role = "modtest" gives the account name saliramodtestdevcin.
# Public access stays Disabled, so Terraform can create it (control plane) but the
# portal cannot browse blobs. To look inside while testing, set public_network_access = "Enabled"
# and pass your IP with: export TF_VAR_allowed_ip_addresses='["<your-public-ip>"]'  (never commit it).
environment         = "dev"
role                = "modtest"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

containers = ["attachments"]

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "storage-account"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
  DataClassification    = "Confidential"
}
