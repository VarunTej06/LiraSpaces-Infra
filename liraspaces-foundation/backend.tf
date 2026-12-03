# Remote state in the account made by lira-state-bootstrap.
# container_name is left out ON PURPOSE and given at init, one container per environment:
#   terraform init -reconfigure -backend-config="container_name=tfstate-dev"
#   terraform plan -var-file=env/dev.tfvars
# The check block in main.tf warns at plan if the environment and its resource group disagree.
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-lira-tfstate-shared-cin"
    storage_account_name = "saliratfstatesharedcin"
    key                  = "foundation.tfstate"
    use_azuread_auth     = true # Entra ID, no storage keys
  }
}
