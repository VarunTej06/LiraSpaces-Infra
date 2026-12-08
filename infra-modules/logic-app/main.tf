# The hosting plan (Workflow Standard). Not created when the caller passes service_plan_id.
resource "azurerm_service_plan" "service_plan" {
  count = local.create_plan ? 1 : 0

  name                = local.plan_name
  location            = var.location
  resource_group_name = var.resource_group_name
  os_type             = "Windows" # Logic App Standard runs on Windows plans
  sku_name            = var.sku_name
  tags                = local.tags

  lifecycle {
    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# A Logic App Standard: a workflow host with VNet integration and private endpoints, billed by the plan.
resource "azurerm_logic_app_standard" "logic_app_standard" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  app_service_plan_id = local.service_plan_id
  enabled             = var.enabled
  tags                = local.tags

  storage_account_name        = var.storage_account_name
  storage_account_access_key  = var.storage_account_access_key
  storage_key_vault_secret_id = var.storage_key_vault_secret_id
  storage_account_share_name  = var.storage_account_share_name

  https_only                = true                                                       # HTTP is refused
  public_network_access     = var.public_network_access_enabled ? "Enabled" : "Disabled" # Disabled (default): reach the app through a private endpoint
  virtual_network_subnet_id = var.virtual_network_subnet_id
  client_affinity_enabled   = false
  app_settings              = var.app_settings

  # Publishing passwords are switched off: deploy with the pipeline's identity instead.
  ftp_publish_basic_authentication_enabled = false
  scm_publish_basic_authentication_enabled = false

  # Managed identity: system-assigned, user-assigned, both, or none.
  dynamic "identity" {
    for_each = local.identity_type == null ? [] : [1]

    content {
      type         = local.identity_type
      identity_ids = length(var.identity_ids) > 0 ? var.identity_ids : null
    }
  }

  site_config {
    ftps_state             = "Disabled"
    http2_enabled          = true
    min_tls_version        = "1.2"
    scm_min_tls_version    = "1.2"
    vnet_route_all_enabled = var.virtual_network_subnet_id != null # outbound traffic goes through the VNet when integrated
  }

  lifecycle {
    precondition {
      condition     = var.public_network_access_enabled || var.virtual_network_subnet_id != null
      error_message = "A private app needs virtual_network_subnet_id."
    }

    precondition {
      condition     = var.service_plan_id != null || length(azurerm_service_plan.service_plan) == 1
      error_message = "The logic app needs a plan: pass service_plan_id or let the module create one."
    }

    precondition {
      condition     = var.storage_account_access_key != null || var.storage_key_vault_secret_id != null
      error_message = "Give the storage key as storage_key_vault_secret_id (preferred) or storage_account_access_key."
    }

    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}
