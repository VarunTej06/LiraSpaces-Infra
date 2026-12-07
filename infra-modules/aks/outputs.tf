output "id" {
  description = "Resource id of the cluster."
  value       = azurerm_kubernetes_cluster.kubernetes_cluster.id
}

output "name" {
  description = "Name of the cluster."
  value       = azurerm_kubernetes_cluster.kubernetes_cluster.name
}

output "node_resource_group_name" {
  description = "Name of the resource group Azure fills with the cluster's nodes, disks and load balancer."
  value       = azurerm_kubernetes_cluster.kubernetes_cluster.node_resource_group
}

output "oidc_issuer_url" {
  description = "Issuer address for workload identity (federated credentials)."
  value       = azurerm_kubernetes_cluster.kubernetes_cluster.oidc_issuer_url
}

output "principal_id" {
  description = "Object id of the cluster's identity."
  value       = azurerm_kubernetes_cluster.kubernetes_cluster.identity[0].principal_id
}

output "kubelet_object_id" {
  description = "Object id of the kubelet identity. Give it the AcrPull role on the container registry so nodes can pull images."
  value       = azurerm_kubernetes_cluster.kubernetes_cluster.kubelet_identity[0].object_id
}
