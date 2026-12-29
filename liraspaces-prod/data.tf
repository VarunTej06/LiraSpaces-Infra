# Data blocks live only in the environment folders (never in modules).
# They read what liraspaces-foundation already built, so apply the foundation for prod first.
# Their names and ids are passed into the module calls in main.tf.

# The tenant id (Key Vault) and the object id of whoever runs Terraform (Key Vault secrets role).
data "azurerm_client_config" "current" {}

# rg-lira-prod-cin, made by liraspaces-foundation.
data "azurerm_resource_group" "resource_group" {
  name = local.resource_group_name
}

# vnet-lira-prod-cin, made by liraspaces-foundation (the private DNS zones link to it).
data "azurerm_virtual_network" "virtual_network" {
  name                = local.virtual_network_name
  resource_group_name = data.azurerm_resource_group.resource_group.name
}

# Subnets made by liraspaces-foundation, read by name (snet-lira-<key>-prod-cin).
# pe: the private endpoints.
data "azurerm_subnet" "pe_subnet" {
  name                 = "snet-lira-pe-${var.environment}-${var.location_short}"
  virtual_network_name = data.azurerm_virtual_network.virtual_network.name
  resource_group_name  = data.azurerm_resource_group.resource_group.name
}

# cae: the Container Apps environment (delegated to Microsoft.App/environments).
data "azurerm_subnet" "cae_subnet" {
  name                 = "snet-lira-cae-${var.environment}-${var.location_short}"
  virtual_network_name = data.azurerm_virtual_network.virtual_network.name
  resource_group_name  = data.azurerm_resource_group.resource_group.name
}

# vm: the deployment VM.
data "azurerm_subnet" "vm_subnet" {
  name                 = "snet-lira-vm-${var.environment}-${var.location_short}"
  virtual_network_name = data.azurerm_virtual_network.virtual_network.name
  resource_group_name  = data.azurerm_resource_group.resource_group.name
}

# func: the scan Function's VNet integration.
data "azurerm_subnet" "func_subnet" {
  name                 = "snet-lira-func-${var.environment}-${var.location_short}"
  virtual_network_name = data.azurerm_virtual_network.virtual_network.name
  resource_group_name  = data.azurerm_resource_group.resource_group.name
}
