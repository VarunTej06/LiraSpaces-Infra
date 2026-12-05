output "id" {
  description = "Resource id of the workspace (what other modules take as log_analytics_workspace_id)."
  value       = azurerm_log_analytics_workspace.log_analytics_workspace.id
}

output "name" {
  description = "Name of the workspace."
  value       = azurerm_log_analytics_workspace.log_analytics_workspace.name
}

output "workspace_id" {
  description = "Workspace (customer) GUID used by agents and the query API. Not the resource id."
  value       = azurerm_log_analytics_workspace.log_analytics_workspace.workspace_id
}
