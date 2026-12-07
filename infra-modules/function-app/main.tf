# The hosting plan. Not created when the caller passes service_plan_id.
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

# The function app (Linux).
resource "azurerm_linux_function_app" "function_app" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  service_plan_id     = local.service_plan_id
  tags                = local.tags

  # Storage: the app's own identity by default; a key only when the caller passes one.
  storage_account_name          = var.storage_account_name
  storage_account_access_key    = var.storage_account_access_key
  storage_uses_managed_identity = var.storage_account_access_key == null ? true : null

  functions_extension_version   = var.functions_extension_version
  https_only                    = true  # HTTP is redirected to HTTPS
  public_network_access_enabled = false # private only: reach the app through a private endpoint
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
    always_on                              = var.always_on # not supported on Elastic Premium plans
    ftps_state                             = "Disabled"
    http2_enabled                          = true
    minimum_tls_version                    = "1.2"
    scm_minimum_tls_version                = "1.2"
    health_check_path                      = var.health_check_path
    vnet_route_all_enabled                 = true # all outbound traffic goes through the VNet
    application_insights_connection_string = var.application_insights_connection_string

    application_stack {
      node_version                = var.application_stack.node_version
      python_version              = var.application_stack.python_version
      dotnet_version              = var.application_stack.dotnet_version
      use_dotnet_isolated_runtime = var.application_stack.use_dotnet_isolated_runtime
    }
  }

  lifecycle {
    precondition {
      condition     = var.service_plan_id != null || length(azurerm_service_plan.service_plan) == 1
      error_message = "The app needs a plan: pass service_plan_id or let the module create one."
    }

    precondition {
      condition     = var.service_plan_id != null || startswith(var.sku_name, "EP") != var.always_on
      error_message = "always_on is not supported on Elastic Premium plans (EP1-EP3) and should be true on Premium v3 plans."
    }

    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    ignore_changes = [tags["CreatedDate"]]
  }
}
