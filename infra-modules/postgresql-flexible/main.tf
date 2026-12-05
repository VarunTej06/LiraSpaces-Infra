# The administrator password. "ephemeral" means it exists only while Terraform runs:
# it is never written to the plan file or the state. A new value is made on every run,
# but it is only used when var.password_version changes (see below).
ephemeral "random_password" "administrator_password" {
  length      = 32
  special     = false # letters and digits only, so it needs no escaping in a connection string
  min_lower   = 1     # Azure wants at least three kinds of character
  min_upper   = 1
  min_numeric = 1
}

# The PostgreSQL Flexible Server. TLS is required by the service by default.
resource "azurerm_postgresql_flexible_server" "postgresql_flexible_server" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  version             = var.postgresql_version
  sku_name            = var.sku_name
  storage_mb          = var.storage_mb # can grow, never shrink (shrinking replaces the server)
  tags                = local.tags

  backup_retention_days         = var.backup_retention_days
  public_network_access_enabled = var.public_network_access_enabled

  # "_wo" arguments are write-only: sent to Azure, never stored in state. Terraform cannot
  # compare them, so it sends the password again only when the version number changes.
  administrator_login               = var.administrator_login
  administrator_password_wo         = ephemeral.random_password.administrator_password.result
  administrator_password_wo_version = var.password_version

  lifecycle {
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # Firewall rules do nothing while public access is off, so say so early.
    precondition {
      condition     = var.public_network_access_enabled || length(var.firewall_rules) == 0
      error_message = "firewall_rules need public_network_access_enabled = true."
    }

    # Azure picks an availability zone when none is given; ignoring it avoids a false change
    # on the next plan. CreatedDate comes from timestamp(); same reason.
    ignore_changes = [zone, tags["CreatedDate"]]
  }
}

# The application database. Prod roots should protect it from deletion (see the README).
# Databases have no tags in Azure.
resource "azurerm_postgresql_flexible_server_database" "database" {
  name      = local.database_name
  server_id = azurerm_postgresql_flexible_server.postgresql_flexible_server.id
  charset   = "UTF8"
  collation = "en_US.utf8"

  depends_on = [azurerm_postgresql_flexible_server.postgresql_flexible_server]
}

# One firewall rule per entry of var.firewall_rules (only with public access on).
# The map is sensitive (it holds IP addresses); only its keys, the rule names, are shown.
resource "azurerm_postgresql_flexible_server_firewall_rule" "firewall_rule" {
  for_each = toset(nonsensitive(keys(var.firewall_rules)))

  name             = each.key
  server_id        = azurerm_postgresql_flexible_server.postgresql_flexible_server.id
  start_ip_address = var.firewall_rules[each.key].start_ip_address
  end_ip_address   = var.firewall_rules[each.key].end_ip_address

  depends_on = [azurerm_postgresql_flexible_server.postgresql_flexible_server]
}

# The same password, saved in Key Vault for the app to read with its identity.
# Written with the same run and the same version number as the server, so they match.
resource "azurerm_key_vault_secret" "administrator_password" {
  name         = local.password_secret_name
  key_vault_id = var.key_vault_id
  content_type = "PostgreSQL administrator password"
  tags         = local.secret_tags

  value_wo         = ephemeral.random_password.administrator_password.result
  value_wo_version = var.password_version

  lifecycle {
    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }

  # Written only after the server accepted the password.
  depends_on = [azurerm_postgresql_flexible_server.postgresql_flexible_server]
}
