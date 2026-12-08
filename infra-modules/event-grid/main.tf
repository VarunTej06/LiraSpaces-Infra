# The custom topic Defender for Storage publishes malware scan results to.
# Its system-assigned identity is used later to deliver to the queue and dead-letter blob.
resource "azurerm_eventgrid_topic" "eventgrid_topic" {
  name                = local.topic_name
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags

  minimum_tls_version           = "1.2"
  local_auth_enabled            = var.local_auth_enabled
  public_network_access_enabled = var.public_network_access_enabled

  # System-assigned identity: no keys for delivery. The roles are given by the calling root.
  identity {
    type = "SystemAssigned"
  }

  lifecycle {
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# The delivery queue and the poison queue (for_each over a set of two names).
resource "azurerm_storage_queue" "storage_queue" {
  for_each = local.queue_names

  name               = each.value
  storage_account_id = var.queue_storage_account_id
}

# Private container that holds events Event Grid could not deliver.
resource "azurerm_storage_container" "dead_letter_container" {
  name                  = var.dead_letter_container_name
  storage_account_id    = var.dead_letter_storage_account_id
  container_access_type = "private"
}

# Sends only malware scan results from the topic to the queue, with the topic's identity.
# In practice the calling root must create the two role assignments (see README) before this
# subscription, otherwise creation can fail on the dead-letter or delivery check.
resource "azurerm_eventgrid_event_subscription" "event_subscription" {
  count = var.create_event_subscription ? 1 : 0 # false on the first apply, so the roles can be made first

  name  = local.event_subscription_name
  scope = azurerm_eventgrid_topic.eventgrid_topic.id

  included_event_types = ["Microsoft.Security.MalwareScanningResult"]

  # Deliver to the scan-results queue.
  storage_queue_endpoint {
    storage_account_id = var.queue_storage_account_id
    queue_name         = azurerm_storage_queue.storage_queue[var.queue_name].name
  }

  # Deliver and dead-letter as the topic's system-assigned identity (no keys).
  delivery_identity {
    type = "SystemAssigned"
  }

  dead_letter_identity {
    type = "SystemAssigned"
  }

  storage_blob_dead_letter_destination {
    storage_account_id          = var.dead_letter_storage_account_id
    storage_blob_container_name = azurerm_storage_container.dead_letter_container.name
  }

  retry_policy {
    max_delivery_attempts = var.max_delivery_attempts
    event_time_to_live    = var.event_time_to_live
  }
}
