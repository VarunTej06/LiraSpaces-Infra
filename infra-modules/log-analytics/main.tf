# The Log Analytics workspace: the one place where an environment's logs and metrics are collected.
resource "azurerm_log_analytics_workspace" "log_analytics_workspace" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags

  sku               = var.sku
  retention_in_days = var.retention_in_days
  daily_quota_gb    = var.daily_quota_gb # ingestion stops for the day once reached (-1 = no limit)

  # Secure default: the workspace shared keys are off (Microsoft Entra ID only).
  local_authentication_enabled = var.local_authentication_enabled

  # Sending and querying logs over the public internet. Azure takes "Enabled" or "Disabled".
  internet_ingestion_access_type = var.public_network_access_enabled ? "Enabled" : "Disabled"
  internet_query_access_type     = var.public_network_access_enabled ? "Enabled" : "Disabled"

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
