output "identity_ids" {
  description = "Map of identity key to resource id (attach this to an app)."
  value       = { for k, i in azurerm_user_assigned_identity.user_assigned_identity : k => i.id }
}

output "principal_ids" {
  description = "Map of identity key to principal (object) id, used in role assignments."
  value       = { for k, i in azurerm_user_assigned_identity.user_assigned_identity : k => i.principal_id }
}

output "client_ids" {
  description = "Map of identity key to client id, used by the app's code to pick the identity."
  value       = { for k, i in azurerm_user_assigned_identity.user_assigned_identity : k => i.client_id }
}
