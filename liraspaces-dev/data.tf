# Data blocks live only in the environment folders (never in modules).
# They read what liraspaces-foundation already built, so apply the foundation for dev first.
# Only what a module call needs is read here. Add the VNet and subnets (and azurerm_client_config)
# when the first module that needs them is added.

# rg-lira-dev-cin, made by liraspaces-foundation.
data "azurerm_resource_group" "resource_group" {
  name = local.resource_group_name
}

# The Function's VNet-integration subnet, made by liraspaces-foundation (snet-lira-func-dev-cin).
data "azurerm_subnet" "func_subnet" {
  name                 = "snet-lira-func-${var.environment}-${var.location_short}"
  virtual_network_name = "vnet-lira-${var.environment}-${var.location_short}"
  resource_group_name  = data.azurerm_resource_group.resource_group.name
}
