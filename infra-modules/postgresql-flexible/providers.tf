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
