output "id" {
  description = "Resource id of the logic app."
  value       = azurerm_logic_app_workflow.logic_app_workflow.id
}

output "name" {
  description = "Name of the logic app."
  value       = azurerm_logic_app_workflow.logic_app_workflow.name
}

output "principal_id" {
  description = "Object id of the system-assigned identity, or null when there is none. Give it the roles the workflow needs."
  value       = try(azurerm_logic_app_workflow.logic_app_workflow.identity[0].principal_id, null)
}
