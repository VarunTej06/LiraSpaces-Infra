output "id" {
  description = "Resource id of the virtual machine."
  value       = azurerm_linux_virtual_machine.linux_virtual_machine.id
}

output "name" {
  description = "Name of the virtual machine."
  value       = azurerm_linux_virtual_machine.linux_virtual_machine.name
}

output "private_ip_address" {
  description = "Private IP address of the VM."
  value       = azurerm_network_interface.network_interface.private_ip_address
}

output "public_ip_address" {
  description = "Public IP address of the VM; null when create_public_ip is false."
  value       = one(azurerm_public_ip.public_ip[*].ip_address)
}

output "network_interface_id" {
  description = "Id of the VM's network card (for the load-balancer module's backend_network_interfaces)."
  value       = azurerm_network_interface.network_interface.id
}

output "ip_configuration_name" {
  description = "Name of the network card's IP configuration (for the load-balancer module's backend_network_interfaces)."
  value       = local.ip_configuration_name
}

output "principal_id" {
  description = "Object id of the VM's system-assigned identity, for role assignments."
  value       = azurerm_linux_virtual_machine.linux_virtual_machine.identity[0].principal_id
}
