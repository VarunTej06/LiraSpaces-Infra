output "id" {
  description = "Resource id of the Defender for Storage setting (the storage account id followed by /providers/Microsoft.Security/defenderForStorageSettings/current)."
  value       = azurerm_security_center_storage_defender.storage_defender.id
}
