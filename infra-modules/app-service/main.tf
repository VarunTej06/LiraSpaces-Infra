# The hosting plan (the servers the app runs on). Not created when the caller passes service_plan_id.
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

# The web app (Linux).
resource "azurerm_linux_web_app" "web_app" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  service_plan_id     = local.service_plan_id
  tags                = local.tags

  https_only                    = true                              # HTTP is redirected to HTTPS
  public_network_access_enabled = var.public_network_access_enabled # false (default): reach the app through a private endpoint
  virtual_network_subnet_id     = var.virtual_network_subnet_id
  client_affinity_enabled       = false
  app_settings                  = var.app_settings

  # Publishing passwords are switched off: deploy with the pipeline's identity instead.
  ftp_publish_basic_authentication_enabled       = false
  webdeploy_publish_basic_authentication_enabled = false

  # A user-assigned identity, only when one is given.
  dynamic "identity" {
    for_each = length(var.identity_ids) > 0 ? [1] : []

    content {
      type         = "UserAssigned"
      identity_ids = var.identity_ids
    }
  }

  site_config {
    always_on                                     = true # Premium plans keep the app loaded
    ftps_state                                    = "Disabled"
    http2_enabled                                 = true
    minimum_tls_version                           = "1.2"
    scm_minimum_tls_version                       = "1.2"
    health_check_path                             = var.health_check_path
    vnet_route_all_enabled                        = var.virtual_network_subnet_id != null # outbound traffic goes through the VNet when integrated
    container_registry_use_managed_identity       = var.container_registry_identity_client_id != null
    container_registry_managed_identity_client_id = var.container_registry_identity_client_id

    application_stack {
      docker_image_name   = var.application_stack.docker_image_name
      docker_registry_url = var.application_stack.docker_registry_url
      node_version        = var.application_stack.node_version
      python_version      = var.application_stack.python_version
      dotnet_version      = var.application_stack.dotnet_version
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
      condition     = var.container_registry_identity_client_id == null || length(var.identity_ids) > 0
      error_message = "container_registry_identity_client_id needs the identity in identity_ids."
    }

    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    ignore_changes = [tags["CreatedDate"]]
  }
}
