output "zone_ids" {
  description = "Resource ids of the zones, keyed by zone name. Pass these to the private-endpoint module."
  value       = { for name, zone in azurerm_private_dns_zone.private_dns_zone : name => zone.id }
}

output "zone_names" {
  description = "Names of the zones created."
  value       = [for zone in azurerm_private_dns_zone.private_dns_zone : zone.name]
}
