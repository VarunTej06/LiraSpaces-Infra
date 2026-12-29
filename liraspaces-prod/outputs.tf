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
  value       = one(module.function_storage[*].name)
}

output "event_grid_topic_name" {
  description = "Name of the Event Grid topic Defender for Storage publishes scan results to."
  value       = one(module.event_grid[*].topic_name)
}

output "function_app_name" {
  description = "Name of the scan Function app."
  value       = one(module.function_app[*].name)
}

output "action_group_id" {
  description = "Id of the alerts action group."
  value       = module.alerts.action_group_id
}

# The scan Function's identity object id. The API container needs it as SCAN_FUNCTION_PRINCIPAL_ID (with SCAN_ENTRA_TENANT_ID
# = the tenant id and SCAN_API_AUDIENCE = var.scan_api_audience) once container-apps is added here.
output "scan_function_principal_id" {
  description = "Object id of the scan Function's system-assigned identity (for the API's SCAN_FUNCTION_PRINCIPAL_ID)."
  value       = one(module.function_app[*].principal_id)
}

output "key_vault_name" {
  description = "Name of the Key Vault."
  value       = module.key_vault.name
}

output "container_registry_login_server" {
  description = "Login server of the registry (acrliraprodcin.azurecr.io): the images are pushed here."
  value       = module.container_registry.login_server
}

output "postgresql_server_name" {
  description = "Name of the PostgreSQL Flexible Server."
  value       = module.postgresql.name
}

output "container_apps_environment_name" {
  description = "Name of the Container Apps environment."
  value       = module.container_apps.environment_name
}

output "app_insights_name" {
  description = "Name of Application Insights."
  value       = module.app_insights.name
}

output "virtual_machine_name" {
  description = "Name of the deployment VM."
  value       = one(module.virtual_machine[*].name) # null while create_deployment_vm is false
}

output "app_identity_client_id" {
  description = "Client id of id-lira-api-prod-cin (an identifier, not a secret)."
  value       = module.identity.client_ids["api"]
}

output "web_origin" {
  description = "Public https address of the web app (the origin the API allows). Known once the Container Apps environment exists."
  value       = local.web_origin
}

output "web_default_fqdn" {
  description = "Default address of the web app: the target of the CNAME record for the custom domain. Empty until create_container_apps is true."
  value       = try(module.container_apps.app_fqdns["web"], null)
}

output "custom_domain_verification_id" {
  description = "Value of the TXT record asuid.<custom domain> that proves the domain is yours (an identifier, not a secret)."
  value       = module.container_apps.custom_domain_verification_id
}

output "automation_account_name" {
  description = "Name of the Automation account that stops the database every evening. Null while create_db_schedule is false."
  value       = one(module.automation_account[*].name)
}
