# The Key Vault: holds secrets (database password, OAuth secret, connection strings).
# Access is by Azure roles (RBAC), not the older access policies.
resource "azurerm_key_vault" "key_vault" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  tenant_id           = var.tenant_id # the Microsoft Entra tenant that signs people and apps in
  sku_name            = var.sku_name
  tags                = local.tags

  # --- security ---
  rbac_authorization_enabled    = true
  public_network_access_enabled = var.public_network_access_enabled
  purge_protection_enabled      = var.purge_protection_enabled   # once true, Azure never lets it be turned off
  soft_delete_retention_days    = var.soft_delete_retention_days # cannot be changed after creation

  # Firewall: deny everything except the listed addresses (default). The list is only used
  # while public access is on. AzureServices lets trusted Microsoft services through.
  # "Allow" (dev only, DESIGN.md 17 Dec 2026) lets any address reach the vault; every request still needs an Entra token and a role.
  network_acls {
    default_action = var.network_default_action
    bypass         = "AzureServices"
    ip_rules       = var.public_network_access_enabled && var.network_default_action == "Deny" ? var.allowed_ip_addresses : []
  }

  lifecycle {
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # Prod secrets must not be permanently deletable, by mistake or on purpose.
    precondition {
      condition     = var.environment != "prod" || var.purge_protection_enabled
      error_message = "purge_protection_enabled must be true in prod."
    }

    # Public access with an empty firewall list would be unusable, so say so early.
    precondition {
      condition     = !var.public_network_access_enabled || var.network_default_action == "Allow" || length(var.allowed_ip_addresses) > 0
      error_message = "public_network_access_enabled is true but allowed_ip_addresses is empty: set TF_VAR_allowed_ip_addresses, otherwise nobody could read or write secrets."
    }

    # An open firewall is for dev only (DESIGN.md, 17 Dec 2026) and only makes sense with public access on.
    precondition {
      condition     = var.network_default_action == "Deny" || (var.environment != "prod" && var.public_network_access_enabled)
      error_message = "network_default_action = \"Allow\" needs public_network_access_enabled = true and is never allowed in prod."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# Who may use the vault: one role per entry of var.role_assignments, scoped to this vault only.
# azurerm_role_assignment has no tags argument in Azure.
resource "azurerm_role_assignment" "role_assignment" {
  for_each = var.role_assignments

  scope                = azurerm_key_vault.key_vault.id
  principal_id         = each.value.principal_id
  principal_type       = each.value.principal_type # set "ServicePrincipal" for a brand new managed identity
  role_definition_name = each.value.role_definition_name

  depends_on = [azurerm_key_vault.key_vault]
}
