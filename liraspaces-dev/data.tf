# Data blocks live only in the environment folders (never in modules).
# They read what liraspaces-foundation already built, so apply the foundation for dev first.
# Only what a module call needs is read here. Add the VNet and subnets (and azurerm_client_config)
# when the first module that needs them is added.

# rg-lira-dev-cin, made by liraspaces-foundation.
data "azurerm_resource_group" "resource_group" {
  name = local.resource_group_name
}
