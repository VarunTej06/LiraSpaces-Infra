output "id" {
  description = "Resource id of the container group."
  value       = azurerm_container_group.container_group.id
}

output "name" {
  description = "Name of the container group."
  value       = azurerm_container_group.container_group.name
}

output "ip_address" {
  description = "Address of the group: private for a Private group, public for a Public one, empty for None."
  value       = azurerm_container_group.container_group.ip_address
}
