output "id" {
  description = "Resource id of the firewall."
  value       = azurerm_firewall.firewall.id
}

output "name" {
  description = "Name of the firewall."
  value       = azurerm_firewall.firewall.name
}

output "firewall_policy_id" {
  description = "Resource id of the firewall policy. Add more rule collection groups to it elsewhere if needed."
  value       = azurerm_firewall_policy.firewall_policy.id
}

output "private_ip_address" {
  description = "Private address of the firewall inside the VNet. Use it as the next hop of a route table."
  value       = azurerm_firewall.firewall.ip_configuration[0].private_ip_address
}

output "public_ip_address" {
  description = "Public address of the firewall (traffic side)."
  value       = azurerm_public_ip.firewall_public_ip.ip_address
}
