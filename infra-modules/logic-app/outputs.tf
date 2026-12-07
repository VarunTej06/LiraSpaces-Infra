output "id" {
  description = "Resource id of the logic app."
  value       = azurerm_logic_app_standard.logic_app_standard.id
}

output "name" {
  description = "Name of the logic app."
  value       = azurerm_logic_app_standard.logic_app_standard.name
}

output "default_hostname" {
  description = "Host name of the logic app (it resolves to a private address once a private endpoint exists)."
  value       = azurerm_logic_app_standard.logic_app_standard.default_hostname
}

output "principal_id" {
  description = "Object id of the system-assigned identity, or null when there is none. Give it the roles the workflows need."
  value       = try(azurerm_logic_app_standard.logic_app_standard.identity[0].principal_id, null)
}
