# A Consumption logic app: a workflow that runs when a trigger fires, billed per run.
resource "azurerm_logic_app_workflow" "logic_app_workflow" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  enabled             = var.enabled
  tags                = local.tags

  # Managed identity: system-assigned, user-assigned, both, or none.
  dynamic "identity" {
    for_each = local.identity_type == null ? [] : [1]

    content {
      type         = local.identity_type
      identity_ids = length(var.identity_ids) > 0 ? var.identity_ids : null
    }
  }

  # Restrict who may call the HTTP triggers.
  dynamic "access_control" {
    for_each = length(var.allowed_caller_ip_address_ranges) > 0 ? [1] : []

    content {
      trigger {
        allowed_caller_ip_address_range = var.allowed_caller_ip_address_ranges
      }
    }
  }

  lifecycle {
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# One HTTP request trigger per entry of var.http_triggers.
resource "azurerm_logic_app_trigger_http_request" "http_request_trigger" {
  for_each = var.http_triggers

  name          = each.key
  logic_app_id  = azurerm_logic_app_workflow.logic_app_workflow.id
  schema        = each.value.schema
  method        = each.value.method
  relative_path = each.value.relative_path
}
