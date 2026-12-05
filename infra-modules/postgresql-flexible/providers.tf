# Pins the Terraform CLI and the providers EXACTLY (owner's rule 1).
terraform {
  required_version = "1.16.7"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "5.15.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "3.9.1"
    }
  }
}

# A provider block lives here so the module can be run on its own from this folder.
# The subscription id is the variable subscription_id, whose value is in the env tfvars file.
provider "azurerm" {
  subscription_id = var.subscription_id
  features {}
}
