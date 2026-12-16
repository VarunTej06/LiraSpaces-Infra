output "environment_id" {
  description = "Resource id of the Container Apps environment (also the target of its diagnostic setting for logs)."
  value       = azurerm_container_app_environment.container_app_environment.id
}

output "environment_name" {
  description = "Name of the Container Apps environment."
  value       = azurerm_container_app_environment.container_app_environment.name
}

output "default_domain" {
  description = "Domain of the environment. An internal environment needs a private DNS zone of this name."
  value       = azurerm_container_app_environment.container_app_environment.default_domain
}

output "static_ip_address" {
  description = "IP address of the environment (private when public_network_access_enabled is false). Target of that DNS zone."
  value       = azurerm_container_app_environment.container_app_environment.static_ip_address
}

output "app_ids" {
  description = "Container app resource ids, keyed by the app key."
  value       = { for key, app in azurerm_container_app.container_app : key => app.id }
}

output "app_fqdns" {
  description = "Ingress host name of each app, keyed by the app key."
  value       = { for key, app in azurerm_container_app.container_app : key => app.ingress[0].fqdn }
}

output "custom_domain_verification_id" {
  description = "Verification id of the environment: the value of the TXT record asuid.<host name> for a custom domain."
  value       = azurerm_container_app_environment.container_app_environment.custom_domain_verification_id
}
