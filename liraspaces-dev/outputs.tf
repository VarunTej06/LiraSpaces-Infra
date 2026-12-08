output "attachments_storage_account_name" {
  description = "Name of the attachments storage account."
  value       = module.attachments_storage.name
}

output "attachments_storage_account_id" {
  description = "Resource id of the attachments storage account."
  value       = module.attachments_storage.id
}

output "function_storage_account_name" {
  description = "Name of the Function's storage account (queues, dead-letter and deployment containers)."
  value       = module.function_storage.name
}

output "event_grid_topic_name" {
  description = "Name of the Event Grid topic Defender for Storage publishes scan results to."
  value       = module.event_grid.topic_name
}

output "function_app_name" {
  description = "Name of the scan Function app."
  value       = module.function_app.name
}

output "action_group_id" {
  description = "Id of the alerts action group."
  value       = module.alerts.action_group_id
}
