output "profile_id" {
  description = "Resource id of the Front Door profile (e.g. for diagnostic settings)."
  value       = azurerm_cdn_frontdoor_profile.frontdoor_profile.id
}

output "profile_name" {
  description = "Name of the Front Door profile."
  value       = azurerm_cdn_frontdoor_profile.frontdoor_profile.name
}

output "endpoint_host_name" {
  description = "Public host name of the endpoint (ends in azurefd.net)."
  value       = azurerm_cdn_frontdoor_endpoint.frontdoor_endpoint.host_name
}

output "resource_guid" {
  description = "Front Door id that it sends in the X-Azure-FDID header. A back end can reject requests without it, so nobody bypasses Front Door."
  value       = azurerm_cdn_frontdoor_profile.frontdoor_profile.resource_guid
}
