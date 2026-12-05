# One diagnostic setting per entry of var.targets: it sends that resource's logs and metrics
# to the Log Analytics workspace. Diagnostic settings have no tags argument in Azure.
resource "azurerm_monitor_diagnostic_setting" "diagnostic_setting" {
  for_each = var.targets

  name                       = local.names[each.key]
  target_resource_id         = each.value.target_resource_id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  # Logs picked one category at a time, e.g. "AuditEvent".
  dynamic "enabled_log" {
    for_each = each.value.log_categories
    content {
      category = enabled_log.value
    }
  }

  # Logs picked as a group, e.g. "allLogs" or "audit" (not every service offers groups).
  dynamic "enabled_log" {
    for_each = each.value.log_category_groups
    content {
      category_group = enabled_log.value
    }
  }

  # Platform metrics, usually "AllMetrics".
  dynamic "enabled_metric" {
    for_each = each.value.metric_categories
    content {
      category = enabled_metric.value
    }
  }

  lifecycle {
    # The resource has no tags, but the Environment tag must still agree with the name.
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }
  }
}
