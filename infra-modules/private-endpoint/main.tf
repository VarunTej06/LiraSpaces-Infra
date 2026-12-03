# A private endpoint: gives the target service a private IP inside our VNet.
resource "azurerm_private_endpoint" "private_endpoint" {
  name                          = local.name
  location                      = var.location
  resource_group_name           = var.resource_group_name
  subnet_id                     = var.subnet_id
  custom_network_interface_name = local.nic_name
  tags                          = local.tags

  # The connection to the target service. is_manual_connection = false means no approval step
  # is needed because the endpoint and the target are in the same tenant.
  private_service_connection {
    name                           = local.psc_name
    private_connection_resource_id = var.target_resource_id
    subresource_names              = var.subresource_names
    is_manual_connection           = false
  }

  # Registers the endpoint's private IP in the DNS zones, so the service's normal name
  # (e.g. kv-lira-dev-cin.vault.azure.net) resolves to the private address inside the VNet.
  private_dns_zone_group {
    name                 = local.zg_name
    private_dns_zone_ids = var.private_dns_zone_ids
  }

  lifecycle {
    # An endpoint without a DNS zone would connect but nothing would resolve to it.
    precondition {
      condition     = length(var.private_dns_zone_ids) > 0
      error_message = "Give at least one private DNS zone id, otherwise the service name will not resolve to the private IP."
    }

    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}
