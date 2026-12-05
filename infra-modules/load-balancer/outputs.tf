output "id" {
  description = "Resource id of the load balancer."
  value       = azurerm_lb.load_balancer.id
}

output "name" {
  description = "Name of the load balancer."
  value       = azurerm_lb.load_balancer.name
}

output "backend_address_pool_id" {
  description = "Id of the backend address pool."
  value       = azurerm_lb_backend_address_pool.backend_address_pool.id
}

output "private_ip_address" {
  description = "Private frontend address of an internal load balancer; null for a public one."
  value       = var.internal ? azurerm_lb.load_balancer.private_ip_address : null
}

output "public_ip_address" {
  description = "Public frontend address of a public load balancer; null for an internal one."
  value       = one(azurerm_public_ip.public_ip[*].ip_address)
}
