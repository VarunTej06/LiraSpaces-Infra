output "id" {
  description = "Resource id of Application Insights (a scope for metric and log alerts)."
  value       = azurerm_application_insights.application_insights.id
}

output "name" {
  description = "Name of Application Insights."
  value       = azurerm_application_insights.application_insights.name
}

output "connection_string_secret_id" {
  description = "Versionless Key Vault secret id (URI) of the connection string, or null when it is not stored. The value itself is never output."
  value       = one(azurerm_key_vault_secret.connection_string_secret[*].versionless_id)
}
