output "attachments_storage_account_name" {
  description = "Name of the attachments storage account."
  value       = module.attachments_storage.name
}

output "attachments_storage_account_id" {
  description = "Resource id of the attachments storage account."
  value       = module.attachments_storage.id
}
