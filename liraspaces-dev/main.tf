# The dev environment: calls the service modules, using what data.tf read from the foundation.
# Includes the attachment malware-scan pipeline (ADR-0016). More modules are added here later (Key Vault, registry, PostgreSQL, Container Apps ...).

# saliraattachdevcin: private blob storage for ticket attachments.
module "attachments_storage" {
  source          = "../infra-modules/storage-account"
  subscription_id = var.subscription_id

  environment         = var.environment
  role                = "attach"
  resource_group_name = data.azurerm_resource_group.resource_group.name
  # attachments: uploads (scanned on upload). quarantine: where the Function moves malicious blobs.
  # No lifecycle or retention rule is added: nothing here deletes blobs.
  containers = local.attachments_containers

  # CORS only for the site address(es) given; empty means no rule.
  cors_allowed_origins = var.cors_allowed_origins

  # Secure defaults stay: no shared keys, TLS 1.2, firewall Deny.
  public_network_access = var.attachments_public_network_access
  allowed_ip_addresses  = var.allowed_ip_addresses

  tags = merge(local.common_tags, { DataClassification = "Confidential" })

  # Explicit order (owner's rule). Terraform forbids depends_on on a module call while the module has its own
  # provider block: uncomment this when those provider blocks are deleted.
  # depends_on = [data.azurerm_resource_group.resource_group]
}

# ---------------------------------------------------------------------------
# Attachment malware-scan pipeline (ADR-0016), for the attachments account only:
# upload -> Defender for Storage scan -> Event Grid topic -> queue scan-results -> Function -> quarantine.
# ---------------------------------------------------------------------------

# salirafuncdevcin: the Function's own private storage (queues, dead-letter container, runtime and
# deployment containers). No containers are made here: the event-grid and function-app modules make theirs.
module "function_storage" {
  source          = "../infra-modules/storage-account"
  subscription_id = var.subscription_id

  environment         = var.environment
  role                = "func"
  resource_group_name = data.azurerm_resource_group.resource_group.name
  containers          = []

  # Secure defaults stay: private, no shared keys (shared_access_key_enabled = false), TLS 1.2, firewall Deny.
  public_network_access = "Disabled"

  tags = local.common_tags

  # depends_on = [data.azurerm_resource_group.resource_group]
}

# The Event Grid custom topic Defender publishes to, plus the queues and the dead-letter container.
module "event_grid" {
  source          = "../infra-modules/event-grid"
  subscription_id = var.subscription_id

  environment         = var.environment
  role                = "scan"
  resource_group_name = data.azurerm_resource_group.resource_group.name

  # Queues and dead-letter live in the Function's account, not the attachments account.
  queue_storage_account_id       = module.function_storage.id
  queue_name                     = local.scan_queue_name
  poison_queue_name              = local.scan_poison_queue_name
  dead_letter_storage_account_id = module.function_storage.id

  # False on the first apply: the topic identity needs its roles before the subscription exists.
  create_event_subscription = var.create_scan_subscription

  tags = local.common_tags

  # depends_on = [module.function_storage]
}

# Defender for Storage malware scanning: ONLY the attachments account, never the whole subscription.
module "defender_storage" {
  source          = "../infra-modules/defender-storage"
  subscription_id = var.subscription_id

  environment        = var.environment
  storage_account_id = module.attachments_storage.id

  malware_scanning_cap_gb_per_month = var.malware_scanning_cap_gb_per_month
  scan_results_event_grid_topic_id  = module.event_grid.topic_id

  # depends_on = [module.attachments_storage, module.event_grid]
}

# Log Analytics workspace (log-lira-dev-cin): the minimal dev setup, a 1 GB a day cap.
module "log_analytics" {
  source          = "../infra-modules/log-analytics"
  subscription_id = var.subscription_id

  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  retention_in_days   = 30
  daily_quota_gb      = 1

  tags = local.common_tags

  # depends_on = [data.azurerm_resource_group.resource_group]
}

# Application Insights (appi-lira-dev-cin), workspace-based; the Function failure alert reads it.
module "app_insights" {
  source          = "../infra-modules/app-insights"
  subscription_id = var.subscription_id

  environment                = var.environment
  resource_group_name        = data.azurerm_resource_group.resource_group.name
  log_analytics_workspace_id = module.log_analytics.id

  tags = local.common_tags

  # depends_on = [module.log_analytics]
}

# The scan Function (func-lira-scan-dev-cin): Flex Consumption, Node 22, private, VNet-integrated.
module "function_app" {
  source          = "../infra-modules/function-app"
  subscription_id = var.subscription_id

  environment               = var.environment
  role                      = "scan"
  sku_name                  = "FC1" # Flex Consumption (agreed exception to rule 27)
  resource_group_name       = data.azurerm_resource_group.resource_group.name
  virtual_network_subnet_id = data.azurerm_subnet.func_subnet.id
  storage_account_id        = module.function_storage.id

  # No connection string: app-insights outputs none (it is stored in Key Vault when needed) and its
  # ingestion is private with no private link yet, so the Function sends no telemetry for now.
  application_insights_connection_string = null

  app_settings = {
    ATTACHMENTS_ACCOUNT_URL    = "https://${module.attachments_storage.name}.blob.core.windows.net"
    API_BASE_URL               = var.api_base_url
    SCAN_API_AUDIENCE          = var.scan_api_audience
    ScanQueue__queueServiceUri = "https://${module.function_storage.name}.queue.core.windows.net"
  }

  tags = local.common_tags

  # depends_on = [module.function_storage, module.attachments_storage]
}

# Roles of the Function's identity. Queue roles are on the single queue (queue scope is valid for
# Azure RBAC), blob roles on single containers where the Function does not need the whole account.
resource "azurerm_role_assignment" "function_role_assignment" {
  for_each = local.function_roles

  scope                = each.value.scope
  role_definition_name = each.value.role
  principal_id         = module.function_app.principal_id

  # The identity is a service principal created just before; skip the directory lookup race.
  principal_type = "ServicePrincipal"

  # Queues and containers are made inside modules: wait for the whole module so the scope exists.
  depends_on = [module.function_app, module.event_grid, module.attachments_storage]
}

# Roles of the Event Grid topic's identity: deliver to the queue and write dead-lettered events.
# These must exist before the event subscription (create_scan_subscription = true on the second apply).
resource "azurerm_role_assignment" "event_grid_role_assignment" {
  for_each = local.event_grid_roles

  scope                = each.value.scope
  role_definition_name = each.value.role
  principal_id         = module.event_grid.principal_id
  principal_type       = "ServicePrincipal"

  # The queue and the container are made inside the event-grid module.
  depends_on = [module.event_grid]
}

# Alerts (action group ag-lira-dev-cin and the two alerts below).
module "alerts" {
  source          = "../infra-modules/alerts"
  subscription_id = var.subscription_id

  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  email_receivers     = var.alert_email_receivers

  # Events that Event Grid could not deliver and dead-lettered.
  metric_alerts = {
    deadletter = {
      scope_resource_id = module.event_grid.topic_id
      metric_namespace  = "Microsoft.EventGrid/topics"
      metric_name       = "DeadLetteredCount"
      aggregation       = "Total"
      operator          = "GreaterThan"
      threshold         = 0
      description       = "Scan result events were dead-lettered: the queue could not be reached."
      severity          = 1
    }
  }

  # Failed Function runs and exceptions (needs telemetry: see application_insights_connection_string above).
  log_alerts = {
    funcfail = {
      scope_resource_id = module.app_insights.id
      query             = "union requests, exceptions | where cloud_RoleName =~ '${module.function_app.name}' | where (itemType == 'request' and success == false) or itemType == 'exception'"
      operator          = "GreaterThan"
      threshold         = 0
      description       = "The scan Function failed or threw an exception."
      severity          = 1
    }
  }

  tags = local.common_tags

  # depends_on = [module.event_grid, module.app_insights, module.function_app]
}
