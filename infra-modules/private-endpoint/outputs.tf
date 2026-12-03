output "id" {
  description = "Resource id of the private endpoint."
  value       = azurerm_private_endpoint.private_endpoint.id
}

output "name" {
  description = "Name of the private endpoint."
  value       = azurerm_private_endpoint.private_endpoint.name
}

output "private_ip_address" {
  description = "Private IP address the endpoint received in the subnet."
  value       = azurerm_private_endpoint.private_endpoint.private_service_connection[0].private_ip_address
}
