output "name" {
  description = "Name of the storage account."
  value       = azurerm_storage_account.storage_account.name
}

output "id" {
  description = "Resource id of the storage account."
  value       = azurerm_storage_account.storage_account.id
}

output "container_names" {
  description = "Names of the containers created."
  value       = [for c in azurerm_storage_container.storage_container : c.name]
}

output "primary_blob_endpoint" {
  description = "Blob endpoint URL of the account."
  value       = azurerm_storage_account.storage_account.primary_blob_endpoint
}
