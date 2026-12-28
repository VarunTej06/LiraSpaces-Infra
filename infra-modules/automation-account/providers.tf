# Pins the Terraform CLI and the azurerm provider EXACTLY (owner's rule 1).
# No provider block: this module is called from a root (liraspaces-dev), which holds the azurerm
# provider block, so the call can take depends_on (decided 17 Dec 2026, same as the other root-only modules).
terraform {
  required_version = "1.16.7"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "5.15.0"
    }
  }
}
