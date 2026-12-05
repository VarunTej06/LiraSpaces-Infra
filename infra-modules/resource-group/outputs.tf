output "name" {
  description = "Name of the resource group."
  value       = azurerm_resource_group.resource_group.name
}

output "id" {
  description = "Resource id of the resource group."
  value       = azurerm_resource_group.resource_group.id
}
