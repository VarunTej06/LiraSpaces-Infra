# One network security group per entry of var.network_security_groups (for_each, no repeated blocks).
# Rules are separate resources (below), not inline blocks, so a rule can be added or changed on its own.
# With no rules, Azure's default rules apply: VNet traffic allowed, Internet inbound denied.
resource "azurerm_network_security_group" "network_security_group" {
  for_each = var.network_security_groups

  name                = local.nsg_names[each.key]
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags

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

# One rule per entry of local.rules. A rule belongs to the NSG named by its key prefix.
# azurerm_network_security_rule has no tags argument in Azure.
resource "azurerm_network_security_rule" "network_security_rule" {
  for_each = local.rules

  name                        = each.value.rule_name
  resource_group_name         = var.resource_group_name
  network_security_group_name = azurerm_network_security_group.network_security_group[each.value.nsg_key].name
  description                 = each.value.description
  priority                    = each.value.priority
  direction                   = each.value.direction
  access                      = each.value.access
  protocol                    = each.value.protocol

  # Azure wants the singular argument for one value and the plural for several (never both),
  # so a one-element list goes to the singular argument and a longer list to the plural one.
  source_port_range            = length(each.value.source_port_ranges) == 1 ? each.value.source_port_ranges[0] : null
  source_port_ranges           = length(each.value.source_port_ranges) > 1 ? each.value.source_port_ranges : null
  destination_port_range       = length(each.value.destination_port_ranges) == 1 ? each.value.destination_port_ranges[0] : null
  destination_port_ranges      = length(each.value.destination_port_ranges) > 1 ? each.value.destination_port_ranges : null
  source_address_prefix        = length(each.value.source_address_prefixes) == 1 ? each.value.source_address_prefixes[0] : null
  source_address_prefixes      = length(each.value.source_address_prefixes) > 1 ? each.value.source_address_prefixes : null
  destination_address_prefix   = length(each.value.destination_address_prefixes) == 1 ? each.value.destination_address_prefixes[0] : null
  destination_address_prefixes = length(each.value.destination_address_prefixes) > 1 ? each.value.destination_address_prefixes : null

  # Explicit order: the NSG first, even though network_security_group_name already references it.
  depends_on = [azurerm_network_security_group.network_security_group]
}
