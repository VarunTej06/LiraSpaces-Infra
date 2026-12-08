# Pins the Terraform CLI and the azurerm provider EXACTLY (owner's rule 1).
# No provider block: this module is called from a root (lira-state-bootstrap, liraspaces-foundation, liraspaces-dev),
# which holds the azurerm provider block, so the call can take depends_on (decided 8 Dec 2026).
terraform {
  required_version = "1.16.7"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "5.15.0"
    }
  }
}
