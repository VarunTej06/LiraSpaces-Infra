output "resource_group_name" {
  description = "Name of the state resource group."
  value       = module.state_resource_group.name
}

output "storage_account_name" {
  description = "Name of the state storage account (used in every backend.tf)."
  value       = module.state_storage.name
}

output "storage_account_id" {
  description = "Resource id of the state storage account."
  value       = module.state_storage.id
}

output "container_names" {
  description = "State containers: tfstate-bootstrap, tfstate-dev, tfstate-prod."
  value       = module.state_storage.container_names
}
