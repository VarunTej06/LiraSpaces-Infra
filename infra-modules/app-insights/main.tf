# Application Insights: traces, requests and metrics from the API. It is workspace-based,
# so the data is stored in the Log Analytics workspace.
resource "azurerm_application_insights" "application_insights" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags

  workspace_id     = var.log_analytics_workspace_id
  application_type = "web"

  # Secure defaults: only Microsoft Entra ID may send data, client IPs stay masked,
  # and the public endpoints are off unless the caller turns them on.
  local_authentication_enabled = var.local_authentication_enabled
  ip_masking_enabled           = true
  internet_ingestion_enabled   = var.public_network_access_enabled
  internet_query_enabled       = var.public_network_access_enabled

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

# The connection string, stored in Key Vault so apps can read it with their managed identity.
resource "azurerm_key_vault_secret" "connection_string_secret" {
  # A bool drives count: key_vault_id is often unknown until apply, which count cannot use.
  count = var.write_connection_string_secret ? 1 : 0

  name         = local.secret_name
  key_vault_id = var.key_vault_id
  content_type = "text/plain"
  tags         = local.secret_tags

  # Write-only argument: this secret resource does not keep the value in state.
  # The value is sent again only when the version number changes.
  value_wo         = azurerm_application_insights.application_insights.connection_string
  value_wo_version = var.connection_string_secret_version

  # Explicit order: Application Insights first, even though value_wo already references it.
  depends_on = [azurerm_application_insights.application_insights]

  lifecycle {
    precondition {
      condition     = var.key_vault_id != null
      error_message = "write_connection_string_secret is true, so key_vault_id must be given."
    }

    precondition {
      condition     = length(local.secret_tags) <= 15
      error_message = "A Key Vault secret allows at most 15 tags: shorten the allowlist in local.secret_tags."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}
