# The Communication Service: what the API connects to when it sends mail.
resource "azurerm_communication_service" "communication_service" {
  name                = local.communication_service_name
  resource_group_name = var.resource_group_name
  data_location       = var.data_location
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

# The Email Communication Service: holds the domains that mail is sent from.
resource "azurerm_email_communication_service" "email_service" {
  name                = local.email_service_name
  resource_group_name = var.resource_group_name
  data_location       = var.data_location # must match the Communication Service to link the domain
  tags                = local.tags

  lifecycle {
    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# A sender domain that Azure creates and verifies itself (ends in azurecomm.net): no DNS records to add.
resource "azurerm_email_communication_service_domain" "email_domain" {
  name              = local.email_domain_name
  email_service_id  = azurerm_email_communication_service.email_service.id
  domain_management = "AzureManaged"
  tags              = local.tags

  # No open or click tracking in confirm-your-email and password-reset mail.
  user_engagement_tracking_enabled = false

  lifecycle {
    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }

  depends_on = [azurerm_email_communication_service.email_service]
}

# Links the domain to the Communication Service, which is then allowed to send from it.
resource "azurerm_communication_service_email_domain_association" "email_domain_association" {
  communication_service_id = azurerm_communication_service.communication_service.id
  email_service_domain_id  = azurerm_email_communication_service_domain.email_domain.id

  depends_on = [
    azurerm_communication_service.communication_service,
    azurerm_email_communication_service_domain.email_domain,
  ]
}

# The connection string (it contains an access key) goes to Key Vault, never to an output.
resource "azurerm_key_vault_secret" "connection_string_secret" {
  count = var.write_connection_string_secret ? 1 : 0

  name         = local.connection_string_secret_name
  key_vault_id = var.key_vault_id
  tags         = local.secret_tags

  # Write-only: this resource does not keep the value in plan or state. It is written again only
  # when value_wo_version changes.
  value_wo         = azurerm_communication_service.communication_service.primary_connection_string
  value_wo_version = var.connection_string_secret_version

  lifecycle {
    precondition {
      condition     = var.key_vault_id != null
      error_message = "write_connection_string_secret is true, so key_vault_id must be set."
    }

    precondition {
      condition     = length(local.secret_tags) <= 15
      error_message = "A Key Vault secret allows at most 15 tags: shorten the allowlist in local.secret_tags."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }

  depends_on = [azurerm_communication_service.communication_service]
}
