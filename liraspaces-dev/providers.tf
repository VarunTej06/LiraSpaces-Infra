# Pins the Terraform CLI and the azurerm provider EXACTLY (owner's rule 1).
terraform {
  required_version = "1.16.7"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "5.15.0"
    }
  }
}

# The provider block for this root configuration.
# The subscription id is the variable subscription_id, whose value is in the env tfvars file.
provider "azurerm" {
  subscription_id = var.subscription_id
  features {}
}
