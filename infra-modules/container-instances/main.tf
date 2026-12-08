# A container group: one or more containers that share a network address and lifetime.
resource "azurerm_container_group" "container_group" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  os_type             = var.os_type
  restart_policy      = var.restart_policy
  ip_address_type     = var.ip_address_type                                       # Private (default), Public (test only) or None
  subnet_ids          = var.ip_address_type == "Private" ? [var.subnet_id] : null # the delegated subnet, private groups only
  tags                = local.tags

  # A user-assigned identity, only when one is given.
  dynamic "identity" {
    for_each = length(var.identity_ids) > 0 ? [1] : []

    content {
      type         = "UserAssigned"
      identity_ids = var.identity_ids
    }
  }

  # Pull from a private registry with a managed identity (no password).
  dynamic "image_registry_credential" {
    for_each = var.image_registry_identities

    content {
      server                    = image_registry_credential.key
      user_assigned_identity_id = image_registry_credential.value
    }
  }

  # One container block per entry of var.containers.
  dynamic "container" {
    for_each = var.containers

    content {
      name                         = container.key
      image                        = container.value.image
      cpu                          = container.value.cpu
      memory                       = container.value.memory
      commands                     = container.value.commands
      environment_variables        = container.value.environment_variables
      secure_environment_variables = lookup(var.secure_environment_variables, container.key, null)

      dynamic "ports" {
        for_each = container.value.ports

        content {
          port     = ports.value
          protocol = "TCP"
        }
      }
    }
  }

  lifecycle {
    precondition {
      condition     = var.ip_address_type != "Private" || var.subnet_id != null
      error_message = "A Private group needs subnet_id."
    }

    precondition {
      condition     = var.ip_address_type == "Private" || var.subnet_id == null
      error_message = "A Public or None group must leave subnet_id null."
    }

    precondition {
      condition     = alltrue([for id in values(var.image_registry_identities) : contains(var.identity_ids, id)])
      error_message = "Every identity in image_registry_identities must also be in identity_ids."
    }

    # The Environment tag must agree with the environment in the name, so a wrong tag is caught at plan.
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}
