# The container registry: stores the web and API images.
# No admin user and no anonymous pull: everyone signs in with Microsoft Entra ID.
resource "azurerm_container_registry" "container_registry" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = var.sku
  tags                = local.tags

  # --- security ---
  admin_enabled                 = false # the admin user is a shared password
  anonymous_pull_enabled        = false
  public_network_access_enabled = var.public_network_access_enabled

  # IP allowlist (Premium only), set only while public access is on: the default action is Deny and only these
  # addresses get in (private endpoints are not affected). Without entries, or with public access off, no rule
  # is set. A /32 is added to a single address.
  network_rule_set = (length(var.allowed_ip_addresses) == 0 || !var.public_network_access_enabled) ? null : [{
    default_action = "Deny"
    ip_rule = [for ip in var.allowed_ip_addresses : {
      action   = "Allow"
      ip_range = strcontains(ip, "/") ? ip : "${ip}/32"
    }]
  }]

  lifecycle {
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # Only Premium can switch public access off (it is the SKU with private endpoints).
    precondition {
      condition     = var.public_network_access_enabled || var.sku == "Premium"
      error_message = "public_network_access_enabled = false needs sku = \"Premium\". For a cheap test use Basic with public_network_access_enabled = true."
    }

    # An IP rule needs Premium (the rule is used only while public access is on).
    precondition {
      condition     = length(var.allowed_ip_addresses) == 0 || var.sku == "Premium"
      error_message = "allowed_ip_addresses needs sku = \"Premium\"."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    # network_rule_set is ignored too (owner, 15 Dec 2026): IP addresses added by hand in the portal are not reverted.
    ignore_changes = [tags["CreatedDate"], network_rule_set]
  }
}

# Lets each listed identity pull images (AcrPull on this registry only).
# azurerm_role_assignment has no tags argument in Azure.
resource "azurerm_role_assignment" "acr_pull" {
  for_each = var.pull_principal_ids

  scope                = azurerm_container_registry.container_registry.id
  role_definition_name = "AcrPull"
  principal_id         = each.value

  # The principals are app identities. Saying so stops Azure failing with
  # "PrincipalNotFound" while a brand new identity is still spreading.
  principal_type = "ServicePrincipal"

  depends_on = [azurerm_container_registry.container_registry]
}
