output "network_security_group_ids" {
  description = "NSG resource ids, keyed by the NSG key (pe, cae, vm, agents ...). Pass to the virtual-network module as network_security_group_ids."
  value       = { for key, nsg in azurerm_network_security_group.network_security_group : key => nsg.id }
}

output "network_security_group_names" {
  description = "NSG names, keyed by the NSG key (pe, cae, vm, agents ...)."
  value       = { for key, nsg in azurerm_network_security_group.network_security_group : key => nsg.name }
}
