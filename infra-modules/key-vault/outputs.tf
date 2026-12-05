output "id" {
  description = "Resource id of the Key Vault."
  value       = azurerm_key_vault.key_vault.id
}

output "name" {
  description = "Name of the Key Vault."
  value       = azurerm_key_vault.key_vault.name
}

output "vault_uri" {
  description = "Address of the vault, e.g. https://kv-lira-dev-cin.vault.azure.net/."
  value       = azurerm_key_vault.key_vault.vault_uri
}
