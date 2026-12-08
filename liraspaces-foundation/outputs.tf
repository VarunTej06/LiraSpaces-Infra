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
  description = "Subnet ids keyed by role: pe, cae, vm, agents, agw, aci, app, func, aks (the subnets with a fixed Azure name are in special_subnet_ids)."
  value       = module.virtual_network.subnet_ids
}

output "special_subnet_ids" {
  description = "Ids of the subnets whose name Azure fixes, keyed by that name (AzureFirewallSubnet and so on)."
  value       = { for name, subnet in azurerm_subnet.special_subnet : name => subnet.id }
}

output "firewall_subnet_id" {
  description = "Resource id of AzureFirewallSubnet (input of the azure-firewall module), or null when it is not in special_subnets."
  value       = try(azurerm_subnet.special_subnet["AzureFirewallSubnet"].id, null)
}
