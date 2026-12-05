output "id" {
  description = "Resource id of the server."
  value       = azurerm_postgresql_flexible_server.postgresql_flexible_server.id
}

output "name" {
  description = "Name of the server."
  value       = azurerm_postgresql_flexible_server.postgresql_flexible_server.name
}

output "fqdn" {
  description = "Host name the application connects to."
  value       = azurerm_postgresql_flexible_server.postgresql_flexible_server.fqdn
}

output "database_name" {
  description = "Name of the application database."
  value       = azurerm_postgresql_flexible_server_database.database.name
}

output "password_secret_id" {
  description = "Versionless id of the Key Vault secret holding the administrator password (an address, not the password)."
  value       = azurerm_key_vault_secret.administrator_password.versionless_id
}
