output "id" {
  description = "Resource id of the Communication Service."
  value       = azurerm_communication_service.communication_service.id
}

output "name" {
  description = "Name of the Communication Service."
  value       = azurerm_communication_service.communication_service.name
}

output "email_service_id" {
  description = "Resource id of the Email Communication Service."
  value       = azurerm_email_communication_service.email_service.id
}

output "sender_domain" {
  description = "The Azure managed domain that mail is sent from (ends in azurecomm.net)."
  value       = azurerm_email_communication_service_domain.email_domain.from_sender_domain
}

output "connection_string_secret_id" {
  description = "Versionless id of the Key Vault secret holding the connection string; null when the secret is not written."
  value       = one(azurerm_key_vault_secret.connection_string_secret[*].versionless_id)
}
