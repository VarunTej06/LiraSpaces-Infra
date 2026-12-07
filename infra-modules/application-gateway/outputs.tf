output "id" {
  description = "Resource id of the Application Gateway."
  value       = azurerm_application_gateway.application_gateway.id
}

output "name" {
  description = "Name of the Application Gateway."
  value       = azurerm_application_gateway.application_gateway.name
}

output "waf_policy_id" {
  description = "Resource id of the WAF policy attached to the gateway."
  value       = azurerm_web_application_firewall_policy.waf_policy.id
}

output "public_ip_address" {
  description = "Public address of the gateway. Point the site's DNS name at it."
  value       = azurerm_public_ip.gateway_public_ip.ip_address
}
