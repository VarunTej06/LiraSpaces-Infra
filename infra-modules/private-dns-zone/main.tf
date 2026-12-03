# One private DNS zone per entry of var.zones. The zone name is fixed by Azure for each service.
resource "azurerm_private_dns_zone" "private_dns_zone" {
  for_each = var.zones

  name                = each.key
  resource_group_name = var.resource_group_name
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

# Link each zone to its VNets so machines in the VNet resolve the private endpoint names.
resource "azurerm_private_dns_zone_virtual_network_link" "vnet_link" {
  for_each = local.links

  name                 = each.value.name
  private_dns_zone_id  = azurerm_private_dns_zone.private_dns_zone[each.value.zone_name].id # v5 takes the zone id, not its name
  virtual_network_id   = each.value.vnet_id
  registration_enabled = false # auto-registration of VM names is for custom zones, not privatelink zones
  tags                 = local.tags

  # Explicit order: the zone first, even though private_dns_zone_id already references it.
  depends_on = [azurerm_private_dns_zone.private_dns_zone]

  lifecycle {
    ignore_changes = [tags["CreatedDate"]]
  }
}
