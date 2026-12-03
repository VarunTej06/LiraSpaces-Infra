output "vnet_name" {
  description = "Name of the virtual network."
  value       = azurerm_virtual_network.virtual_network.name
}

output "vnet_id" {
  description = "Resource id of the virtual network."
  value       = azurerm_virtual_network.virtual_network.id
}

output "subnet_ids" {
  description = "Subnet resource ids, keyed by the subnet key (pe, cae, vm, agents ...)."
  value       = { for key, subnet in azurerm_subnet.subnet : key => subnet.id }
}

output "subnet_names" {
  description = "Subnet names, keyed by the subnet key (pe, cae, vm, agents ...)."
  value       = { for key, subnet in azurerm_subnet.subnet : key => subnet.name }
}
