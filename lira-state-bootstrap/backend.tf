# Enable AFTER the first apply, then run:  terraform init -migrate-state
# Leave it commented out for the first apply: the account it points to does not exist yet.
# Wait a few minutes after the first apply so the owner's Storage Blob Data Contributor role takes effect.
#
# terraform {
#   backend "azurerm" {
#     resource_group_name  = "rg-lira-tfstate-shared-cin"
#     storage_account_name = "saliratfstatesharedcin"
#     container_name       = "tfstate-bootstrap"
#     key                  = "bootstrap.tfstate"
#     use_azuread_auth     = true # Entra ID, no storage keys
#   }
# }
