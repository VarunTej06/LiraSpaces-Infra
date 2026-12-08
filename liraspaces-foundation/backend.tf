# Remote state in the account made by lira-state-bootstrap.
# container_name is left out ON PURPOSE and given at init, one container per environment:
#   terraform init -reconfigure -backend-config="container_name=tfstate-dev"
#   terraform plan -var-file=env/dev.tfvars
# terraform_data.environment_marker in main.tf makes plan fail if the state belongs to another environment than var.environment.
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-lira-tfstate-shared-cin"
    storage_account_name = "saliratfstatesharedcin"
    key                  = "foundation.tfstate"
    use_azuread_auth     = true # Entra ID, no storage keys
  }
}
