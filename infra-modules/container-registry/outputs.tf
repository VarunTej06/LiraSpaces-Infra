output "id" {
  description = "Resource id of the registry."
  value       = azurerm_container_registry.container_registry.id
}

output "name" {
  description = "Name of the registry."
  value       = azurerm_container_registry.container_registry.name
}

output "login_server" {
  description = "Server name used in image references, e.g. acrliradevcin.azurecr.io."
  value       = azurerm_container_registry.container_registry.login_server
}
