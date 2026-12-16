# The hosting plan: Elastic Premium, Premium v3 or Flex Consumption (FC1), chosen by sku_name.
# Not created when the caller passes service_plan_id.
resource "azurerm_service_plan" "service_plan" {
  count = local.create_plan ? 1 : 0

  name                = local.plan_name
  location            = var.location
  resource_group_name = var.resource_group_name
  os_type             = "Linux"
  sku_name            = var.sku_name
  tags                = local.tags

  lifecycle {
    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# The function app on Elastic Premium or Premium v3 (Linux). Not created when sku_name is FC1.
resource "azurerm_linux_function_app" "function_app" {
  count = local.is_flex ? 0 : 1

  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  service_plan_id     = local.service_plan_id
  tags                = local.tags

  # Storage: the app's own identity by default; a key only when the caller passes one.
  storage_account_name          = local.storage_account_name
  storage_account_access_key    = var.storage_account_access_key
  storage_uses_managed_identity = var.storage_account_access_key == null ? true : null

  functions_extension_version   = local.functions_extension_version
  https_only                    = true                              # HTTP is redirected to HTTPS
  public_network_access_enabled = var.public_network_access_enabled # false (default): reach the app through a private endpoint
  virtual_network_subnet_id     = var.virtual_network_subnet_id
  app_settings                  = var.app_settings

  # Publishing passwords are switched off: deploy with the pipeline's identity instead.
  ftp_publish_basic_authentication_enabled       = false
  webdeploy_publish_basic_authentication_enabled = false

  # The system-assigned identity reads and writes the storage account; user-assigned ones are optional extras.
  identity {
    type         = length(var.identity_ids) > 0 ? "SystemAssigned, UserAssigned" : "SystemAssigned"
    identity_ids = length(var.identity_ids) > 0 ? var.identity_ids : null
  }

  site_config {
    always_on                              = local.always_on # not supported on Elastic Premium plans
    ftps_state                             = "Disabled"
    http2_enabled                          = true
    minimum_tls_version                    = "1.2"
    scm_minimum_tls_version                = "1.2"
    health_check_path                      = var.health_check_path
    vnet_route_all_enabled                 = var.virtual_network_subnet_id != null # outbound traffic goes through the VNet when integrated
    application_insights_connection_string = var.application_insights_connection_string

    application_stack {
      node_version                = local.application_stack.node_version
      python_version              = local.application_stack.python_version
      dotnet_version              = local.application_stack.dotnet_version
      use_dotnet_isolated_runtime = local.application_stack.use_dotnet_isolated_runtime
    }
  }

  lifecycle {
    precondition {
      condition     = var.public_network_access_enabled || var.virtual_network_subnet_id != null
      error_message = "A private app needs virtual_network_subnet_id."
    }

    precondition {
      condition     = var.service_plan_id != null || length(azurerm_service_plan.service_plan) == 1
      error_message = "The app needs a plan: pass service_plan_id or let the module create one."
    }

    precondition {
      condition     = var.service_plan_id != null || startswith(var.sku_name, "EP") != local.always_on
      error_message = "always_on is not supported on Elastic Premium plans (EP1-EP3) and should be true on Premium v3 plans."
    }

    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    ignore_changes = [tags["CreatedDate"]]
  }
}

# Private container that holds the deployed code package (reached by the app's identity, no key). Flex only.
resource "azurerm_storage_container" "deployment_container" {
  count = local.is_flex ? 1 : 0

  name                  = local.deployment_container_name
  storage_account_id    = var.storage_account_id
  container_access_type = "private"
}

# The function app on Flex Consumption (Linux, FC1), private by default. Created only when sku_name is FC1.
resource "azurerm_function_app_flex_consumption" "function_app" {
  count = local.is_flex ? 1 : 0

  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  service_plan_id     = local.service_plan_id
  tags                = local.tags

  # Runtime and scale.
  runtime_name           = local.runtime_name
  runtime_version        = local.runtime_version
  maximum_instance_count = local.maximum_instance_count
  instance_memory_in_mb  = local.instance_memory_in_mb

  # Deployment package storage: the app's own identity, no access key.
  storage_container_type      = "blobContainer"
  storage_container_endpoint  = local.storage_container_endpoint
  storage_authentication_type = "SystemAssignedIdentity"

  https_only                    = true                              # HTTP is redirected to HTTPS
  public_network_access_enabled = var.public_network_access_enabled # false (default): reach the app through a private endpoint
  virtual_network_subnet_id     = var.virtual_network_subnet_id     # outbound VNet integration

  # Publishing password is switched off: deploy with the pipeline's identity instead.
  webdeploy_publish_basic_authentication_enabled = false

  # Module-owned settings first, caller settings on top.
  app_settings = merge(local.flex_module_app_settings, var.app_settings)

  # The system-assigned identity reads and writes storage; user-assigned ones are optional extras.
  identity {
    type         = length(var.identity_ids) > 0 ? "SystemAssigned, UserAssigned" : "SystemAssigned"
    identity_ids = length(var.identity_ids) > 0 ? var.identity_ids : null
  }

  site_config {
    http2_enabled           = true
    minimum_tls_version     = "1.2"
    scm_minimum_tls_version = "1.2"
    vnet_route_all_enabled  = var.virtual_network_subnet_id != null # outbound traffic goes through the VNet when integrated

    application_insights_connection_string = var.application_insights_connection_string # null: no telemetry
  }

  # The container must exist before the app starts reading its package.
  depends_on = [azurerm_storage_container.deployment_container]

  lifecycle {
    precondition {
      condition     = var.public_network_access_enabled || var.virtual_network_subnet_id != null
      error_message = "A private app needs virtual_network_subnet_id."
    }

    precondition {
      condition     = var.service_plan_id != null || length(azurerm_service_plan.service_plan) == 1
      error_message = "The app needs a plan: pass service_plan_id or let the module create one."
    }

    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}
