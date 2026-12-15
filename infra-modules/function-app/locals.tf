locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "function-app"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by every name below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  # The hosting kind comes from sku_name only: FC1 is Flex Consumption, everything else is the classic app.
  is_flex = var.sku_name == "FC1"

  name            = "func-lira-${var.role}-${local.suffix}" # the function app
  plan_name       = "asp-lira-${var.role}-${local.suffix}"  # its plan
  create_plan     = var.service_plan_id == null
  service_plan_id = var.service_plan_id != null ? var.service_plan_id : one(azurerm_service_plan.service_plan[*].id)

  # The storage account name is the last segment of its resource id (no data block needed).
  storage_account_name = element(split("/", var.storage_account_id), length(split("/", var.storage_account_id)) - 1)

  # ---- Classic (Elastic Premium / Premium v3) values: the variables are null on FC1, so defaults live here ----
  application_stack           = coalesce(var.application_stack, { node_version = "20" })
  functions_extension_version = coalesce(var.functions_extension_version, "~4")
  always_on                   = coalesce(var.always_on, false)

  # ---- Flex Consumption values: the variables are null on other plans, so defaults live here ----
  runtime_name           = coalesce(var.runtime_name, "node")
  runtime_version        = coalesce(var.runtime_version, "22")
  maximum_instance_count = coalesce(var.maximum_instance_count, 40)
  instance_memory_in_mb  = coalesce(var.instance_memory_in_mb, 2048)

  # Deployment package container: the caller's name, or app-package-<function name>.
  deployment_container_name = coalesce(var.deployment_container_name, "app-package-${local.name}")

  # Blob endpoint of the deployment container (the app reads its package from here).
  storage_container_endpoint = "https://${local.storage_account_name}.blob.core.windows.net/${local.deployment_container_name}"

  # Flex takes Application Insights as an app setting (the classic app has a site_config argument).
  # AzureWebJobsStorage__accountName makes the Functions host use its own storage with the app's identity (no key):
  # without it the host got a connection string with an empty key and never started (first scan test, 15 Dec 2026).
  # Application Insights goes in site_config on Flex (the provider reads the app setting back into site_config,
  # so setting it as an app setting gave a permanent plan difference).
  flex_module_app_settings = {
    AzureWebJobsStorage__accountName = local.storage_account_name
  }

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
