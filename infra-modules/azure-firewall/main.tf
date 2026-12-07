# Public IP the firewall uses for traffic. Standard SKU and static, as Azure Firewall requires.
resource "azurerm_public_ip" "firewall_public_ip" {
  name                = local.pip_name
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = var.zones
  tags                = local.tags

  lifecycle {
    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# Public IP for Azure's management traffic. The Basic SKU always needs it; the other SKUs only for forced tunnelling.
resource "azurerm_public_ip" "management_public_ip" {
  count = local.has_mgmt_subnet ? 1 : 0

  name                = local.mgmt_pip_name
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = var.zones
  tags                = local.tags

  lifecycle {
    ignore_changes = [tags["CreatedDate"]]
  }
}

# The firewall policy holds the settings and the rules; the firewall below uses it.
resource "azurerm_firewall_policy" "firewall_policy" {
  name                     = local.policy_name
  location                 = var.location
  resource_group_name      = var.resource_group_name
  sku                      = var.sku_tier # must be the same tier as the firewall
  threat_intelligence_mode = var.threat_intelligence_mode
  tags                     = local.tags

  # DNS proxy is switched on only when asked for (not available on Basic).
  dynamic "dns" {
    for_each = var.dns_proxy_enabled ? [1] : []

    content {
      proxy_enabled = true
    }
  }

  lifecycle {
    precondition {
      condition     = var.sku_tier != "Basic" || var.threat_intelligence_mode == "Alert"
      error_message = "The Basic SKU supports threat_intelligence_mode = Alert only."
    }

    precondition {
      condition     = var.sku_tier != "Basic" || !var.dns_proxy_enabled
      error_message = "DNS proxy is not available on the Basic SKU."
    }

    # The Environment tag must agree with the environment in the name, so a wrong tag is caught at plan.
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    ignore_changes = [tags["CreatedDate"]]
  }
}

# One rule collection group per entry of var.rule_collection_groups.
resource "azurerm_firewall_policy_rule_collection_group" "rule_collection_group" {
  for_each = var.rule_collection_groups

  name               = "rcg-lira-${each.key}-${local.suffix}"
  firewall_policy_id = azurerm_firewall_policy.firewall_policy.id
  priority           = each.value.priority

  # Network rules: by address and port.
  dynamic "network_rule_collection" {
    for_each = each.value.network_rule_collections

    content {
      name     = network_rule_collection.key
      priority = network_rule_collection.value.priority
      action   = network_rule_collection.value.action

      dynamic "rule" {
        for_each = network_rule_collection.value.rules

        content {
          name                  = rule.key
          protocols             = rule.value.protocols
          source_addresses      = rule.value.source_addresses
          destination_addresses = rule.value.destination_addresses
          destination_ports     = rule.value.destination_ports
        }
      }
    }
  }

  # Application rules: by web address (FQDN) and protocol.
  dynamic "application_rule_collection" {
    for_each = each.value.application_rule_collections

    content {
      name     = application_rule_collection.key
      priority = application_rule_collection.value.priority
      action   = application_rule_collection.value.action

      dynamic "rule" {
        for_each = application_rule_collection.value.rules

        content {
          name              = rule.key
          source_addresses  = rule.value.source_addresses
          destination_fqdns = rule.value.destination_fqdns

          dynamic "protocols" {
            for_each = rule.value.protocols

            content {
              type = protocols.value.type
              port = protocols.value.port
            }
          }
        }
      }
    }
  }
}

# The firewall itself, inside the AzureFirewallSubnet, using the policy above.
resource "azurerm_firewall" "firewall" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku_name            = "AZFW_VNet" # the firewall sits in a VNet (not a virtual hub)
  sku_tier            = var.sku_tier
  firewall_policy_id  = azurerm_firewall_policy.firewall_policy.id
  zones               = var.zones
  tags                = local.tags

  # The traffic side: the firewall subnet and its public IP.
  ip_configuration {
    name                 = local.ipconfig_name
    subnet_id            = var.firewall_subnet_id
    public_ip_address_id = azurerm_public_ip.firewall_public_ip.id
  }

  # The management side: its own subnet and public IP (needed by Basic).
  dynamic "management_ip_configuration" {
    for_each = local.has_mgmt_subnet ? [1] : []

    content {
      name                 = local.mgmt_ipconfig
      subnet_id            = var.management_subnet_id
      public_ip_address_id = one(azurerm_public_ip.management_public_ip[*].id)
    }
  }

  depends_on = [azurerm_firewall_policy.firewall_policy]

  lifecycle {
    precondition {
      condition     = var.sku_tier != "Basic" || local.has_mgmt_subnet
      error_message = "The Basic SKU needs management_subnet_id (the AzureFirewallManagementSubnet)."
    }

    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    ignore_changes = [tags["CreatedDate"]]
  }
}
