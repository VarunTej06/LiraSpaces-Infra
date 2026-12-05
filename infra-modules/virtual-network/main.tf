# The virtual network. Subnets are separate resources (below), not inline blocks,
# so each one can be added or changed on its own.
resource "azurerm_virtual_network" "virtual_network" {
  name                = local.vnet_name
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = var.address_space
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

# One subnet per entry of var.subnets (for_each, no repeated blocks).
# Note: azurerm_subnet has no tags argument in Azure.
resource "azurerm_subnet" "subnet" {
  for_each = var.subnets

  name                 = local.subnet_names[each.key]
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.virtual_network.name
  address_prefixes     = [each.value.address_prefix]

  # Whether NSG rules and route tables apply to private endpoints in this subnet ("Disabled" = they do not).
  private_endpoint_network_policies = each.value.private_endpoint_network_policies

  # false = private subnet: no implicit public outbound IP (needs a NAT gateway or firewall for internet access).
  default_outbound_access_enabled = each.value.default_outbound_access_enabled

  # Service endpoints, e.g. Microsoft.Storage so the build agent subnet can reach the state account.
  dynamic "service_endpoint" {
    for_each = toset(each.value.service_endpoints)
    content {
      service = service_endpoint.value
    }
  }

  # Delegation, e.g. Microsoft.App/environments for the Container Apps subnet.
  dynamic "delegation" {
    for_each = each.value.delegation == null ? [] : [each.value.delegation]
    content {
      name = "delegation-${each.key}"
      service_delegation {
        name    = delegation.value.service_name
        actions = delegation.value.actions
      }
    }
  }

  # Explicit order: the VNet first, even though virtual_network_name already references it.
  depends_on = [azurerm_virtual_network.virtual_network]

  lifecycle {
    # Every subnet must sit inside the VNet's address space.
    precondition {
      # Terraform has no "cidr contains" function, so: the subnet's first address, masked with the
      # VNet range's prefix length, must equal the VNet range's network address (and be no bigger than it).
      condition = anytrue([
        for space in var.address_space :
        tonumber(split("/", each.value.address_prefix)[1]) >= tonumber(split("/", space)[1]) &&
        cidrhost("${cidrhost(each.value.address_prefix, 0)}/${split("/", space)[1]}", 0) == cidrhost(space, 0)
      ])
      error_message = "Subnet '${each.key}' (${each.value.address_prefix}) is not inside the VNet address space ${jsonencode(var.address_space)}."
    }
  }
}

# Attach an NSG to each subnet that has an entry in network_security_group_ids.
# for_each uses the map's keys (known at plan), so the NSG ids may still be unknown until apply.
resource "azurerm_subnet_network_security_group_association" "network_security_group_association" {
  for_each = var.network_security_group_ids

  subnet_id                 = azurerm_subnet.subnet[each.key].id
  network_security_group_id = each.value

  # Explicit order: the subnet first, even though subnet_id already references it.
  depends_on = [azurerm_subnet.subnet]
}
