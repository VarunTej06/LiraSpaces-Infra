output "id" {
  description = "Resource id of the WAF policy. Pass to the front-door module as waf_policy_id."
  value       = azurerm_cdn_frontdoor_firewall_policy.firewall_policy.id
}

output "name" {
  description = "Name of the WAF policy."
  value       = azurerm_cdn_frontdoor_firewall_policy.firewall_policy.name
}
