# Remote state for dev, in the account made by lira-state-bootstrap.
# A backend cannot use variables or data blocks, so every value is written out here.
# The dev container is its own, so the dev pipeline identity can be limited to it.
terraform {
  backend "azurerm" {
    resource_group_name  = "rg-lira-tfstate-shared-cin"
    storage_account_name = "saliratfstatesharedcin"
    container_name       = "tfstate-dev"
    key                  = "liraspaces.tfstate"
    use_azuread_auth     = true # Entra ID, no storage keys
  }
}
