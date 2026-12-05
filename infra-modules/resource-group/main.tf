# The resource group itself.
resource "azurerm_resource_group" "resource_group" {
  name     = local.name
  location = var.location
  tags     = local.tags

  lifecycle {
    # The Environment tag must agree with the environment in the name, so a wrong tag is caught at plan.
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# Optional management lock: one when resource_group_lock_enabled is true, none otherwise.
resource "azurerm_management_lock" "resource_group_lock" {
  count = var.resource_group_lock_enabled ? 1 : 0

  name       = local.lock_name
  scope      = azurerm_resource_group.resource_group.id
  lock_level = var.lock_level
  notes      = "Managed by Terraform (module resource-group). Remove the lock before destroying."

  # Explicit order: the group first, even though scope already references it.
  depends_on = [azurerm_resource_group.resource_group]
}
