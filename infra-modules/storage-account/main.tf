# The storage account, with secure defaults: no shared keys, TLS 1.2, HTTPS only,
# no public blobs, firewall default Deny, versioning and soft delete on.
resource "azurerm_storage_account" "storage_account" {
  name                = local.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = local.tags

  # Premium accounts must be BlockBlobStorage (blob only: no queues or tables); Standard is general purpose v2.
  account_kind             = var.account_tier == "Premium" ? "BlockBlobStorage" : "StorageV2"
  account_tier             = var.account_tier
  account_replication_type = var.replication_type

  # --- security ---
  min_tls_version                  = "TLS1_2"
  https_traffic_only_enabled       = true
  allow_nested_items_to_be_public  = false # no anonymous blob access, ever
  shared_access_key_enabled        = var.shared_access_key_enabled
  default_to_oauth_authentication  = true # portal and CLI use the signed-in Entra identity
  cross_tenant_replication_enabled = false
  public_network_access            = var.public_network_access

  # Firewall: deny everything except the listed addresses and subnets.
  # AzureServices is allowed so trusted Microsoft services (e.g. backup, logging) keep working.
  network_rules {
    default_action             = var.network_default_action # Deny (default) or Allow, see the variable
    bypass                     = ["AzureServices"]
    ip_rules                   = var.allowed_ip_addresses
    virtual_network_subnet_ids = var.allowed_subnet_ids
  }

  blob_properties {
    versioning_enabled = var.versioning_enabled

    # Deleted blobs and containers stay recoverable for soft_delete_days.
    delete_retention_policy {
      days = var.soft_delete_days
    }
    container_delete_retention_policy {
      days = var.soft_delete_days
    }

    # One CORS rule only when origins are given (e.g. the site address for browser uploads).
    dynamic "cors_rule" {
      for_each = length(var.cors_allowed_origins) > 0 ? [1] : []
      content {
        allowed_origins    = var.cors_allowed_origins
        allowed_methods    = var.cors_allowed_methods
        allowed_headers    = var.cors_allowed_headers
        exposed_headers    = ["ETag", "x-ms-request-id"]
        max_age_in_seconds = 3600
      }
    }
  }

  lifecycle {
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # Azure storage account names are 3 to 24 characters.
    precondition {
      condition     = length(local.name) >= 3 && length(local.name) <= 24
      error_message = "The generated name '${local.name}' is ${length(local.name)} characters; it must be 3 to 24. Use a shorter role."
    }

    # Public network access with an empty firewall list would be unusable, so say so early.
    precondition {
      condition     = var.public_network_access == "Disabled" || var.network_default_action == "Allow" || length(var.allowed_ip_addresses) + length(var.allowed_subnet_ids) > 0
      error_message = "public_network_access is Enabled but no allowed IP or subnet is given: nobody could reach the account."
    }

    # A firewall that allows any address means nothing without public access.
    precondition {
      condition     = var.network_default_action == "Deny" || var.public_network_access == "Enabled"
      error_message = "network_default_action = \"Allow\" needs public_network_access = \"Enabled\"."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    # private_link_access: Defender for Storage adds a resource access rule for its data scanner by itself when malware
    # scanning is on; Terraform must not remove it (that would stop the scanning).
    ignore_changes = [tags["CreatedDate"], network_rules[0].private_link_access]
  }
}

# One private container per name (for_each over a set).
resource "azurerm_storage_container" "storage_container" {
  for_each = var.containers

  name                  = each.value
  storage_account_id    = azurerm_storage_account.storage_account.id
  container_access_type = "private"

  # Explicit order: the account first, even though storage_account_id already references it.
  depends_on = [azurerm_storage_account.storage_account]
}
