output "resource_group_name" {
  description = "Name of the environment's resource group."
  value       = module.resource_group.name
}

output "vnet_name" {
  description = "Name of the environment's virtual network."
  value       = module.virtual_network.vnet_name
}

output "vnet_id" {
  description = "Resource id of the environment's virtual network."
  value       = module.virtual_network.vnet_id
}

output "subnet_ids" {
  description = "Subnet ids keyed by role: pe, cae, vm, agents, agw, aci, app, func, aks (AzureFirewallSubnet is the separate output firewall_subnet_id)."
  value       = module.virtual_network.subnet_ids
}

output "firewall_subnet_id" {
  description = "Resource id of AzureFirewallSubnet (input of the azure-firewall module)."
  value       = azurerm_subnet.azure_firewall_subnet.id
}
