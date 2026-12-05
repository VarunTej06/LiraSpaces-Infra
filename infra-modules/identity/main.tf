# One user-assigned managed identity per key of var.identities (e.g. web, api).
# An app signs in to Azure as this identity, so it needs no password or key.
resource "azurerm_user_assigned_identity" "user_assigned_identity" {
  for_each = var.identities

  name                = local.identity_names[each.key]
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags

  lifecycle {
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# The roles given to those identities, one per entry of var.role_assignments.
# azurerm_role_assignment has no tags argument in Azure.
resource "azurerm_role_assignment" "role_assignment" {
  for_each = var.role_assignments

  scope                = each.value.scope                # what the role applies to
  role_definition_name = each.value.role_definition_name # what is allowed there
  principal_id         = azurerm_user_assigned_identity.user_assigned_identity[each.value.identity_key].principal_id

  # Saying the principal type stops Azure failing with "PrincipalNotFound" while a
  # brand new identity is still spreading through Microsoft Entra ID.
  principal_type = "ServicePrincipal"

  depends_on = [azurerm_user_assigned_identity.user_assigned_identity]
}
