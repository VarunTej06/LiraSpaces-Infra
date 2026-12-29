# The prod environment (same SKUs as dev; public for now except PostgreSQL, DESIGN.md 30 Dec 2026): calls the service modules, using what data.tf read from the foundation.
# Every module here has no provider block, so every call has an active depends_on as its first
# attribute, above source (DESIGN.md section 3). Groups, in order:
#   1. storage and the attachment malware-scan pipeline (ADR-0016)
#   2. monitoring (Log Analytics, Application Insights)
#   3. identity, Key Vault, registry, PostgreSQL
#   4. private DNS zones and private endpoints (everything private, owner's decision 9 Dec 2026)
#   5. diagnostic settings, Container Apps, the deployment VM, alerts

# ---------------------------------------------------------------------------
# 1. Storage and the attachment malware-scan pipeline (ADR-0016), for the attachments account only:
# upload -> Defender for Storage scan -> Event Grid topic -> queue scan-results -> Function -> quarantine.
# ---------------------------------------------------------------------------

# saliraattachprodcin: private blob storage for ticket attachments.
module "attachments_storage" {
  # Explicit order (owner's rule), even though the inputs already reference the resource group.
  depends_on = [data.azurerm_resource_group.resource_group]

  source = "../infra-modules/storage-account"

  environment         = var.environment
  role                = "attach"
  resource_group_name = data.azurerm_resource_group.resource_group.name
  # attachments: uploads (scanned on upload). quarantine: where the Function moves malicious blobs.
  # No lifecycle or retention rule is added: nothing here deletes blobs.
  containers = local.attachments_containers

  # Browsers upload and download straight to this account with short-lived links the API signs (DESIGN.md, 15 Dec 2026).
  # CORS: only the web origin, only the methods and headers a blob upload needs, no wildcard origin.
  cors_allowed_origins = compact([local.cors_web_origin])
  cors_allowed_methods = ["GET", "HEAD", "PUT"]
  cors_allowed_headers = ["content-type", "x-ms-*"]

  # So the account takes public traffic from any address: public access Enabled and firewall default Allow. Shared keys
  # stay off, TLS 1.2, no anonymous blobs, and the private endpoint stays; every request needs an Entra token or a signed
  # link. Prod too for now (DESIGN.md, 30 Dec 2026).
  public_network_access  = "Enabled"
  network_default_action = "Allow"

  tags = merge(local.common_tags, { DataClassification = "Confidential" })
}

# salirafuncprodcin: the Function's own private storage (queues, dead-letter container, runtime and
# deployment containers). No containers are made here: the event-grid and function-app modules make theirs.
module "function_storage" {
  count = var.create_scan_pipeline ? 1 : 0

  # Explicit order (owner's rule), even though the inputs already reference the resource group.
  depends_on = [data.azurerm_resource_group.resource_group]

  source = "../infra-modules/storage-account"

  environment         = var.environment
  role                = "func"
  resource_group_name = data.azurerm_resource_group.resource_group.name
  containers          = []

  # Secure defaults stay: no shared keys (shared_access_key_enabled = false), TLS 1.2, no anonymous blobs.
  # With both private endpoints (funcblob, funcqueue) the firewall is Deny and access is Enabled only on the bootstrap apply
  # (the event-grid module makes a queue and a container here). Without them (DESIGN.md, 30 Dec 2026) it is public with the
  # firewall open, like the attachments account: every request still needs an Entra token.
  public_network_access  = local.function_storage_open ? "Enabled" : local.bootstrap_network_access
  network_default_action = local.function_storage_open ? "Allow" : "Deny"
  allowed_ip_addresses   = var.allowed_ip_addresses

  tags = local.common_tags
}

# The Event Grid custom topic Defender publishes to, plus the queues and the dead-letter container.
module "event_grid" {
  count = var.create_scan_pipeline ? 1 : 0

  depends_on = [module.function_storage]

  source = "../infra-modules/event-grid"

  environment         = var.environment
  role                = "scan"
  resource_group_name = data.azurerm_resource_group.resource_group.name

  # Queues and dead-letter live in the Function's account, not the attachments account.
  queue_storage_account_id       = module.function_storage[0].id
  queue_name                     = local.scan_queue_name
  poison_queue_name              = local.scan_poison_queue_name
  dead_letter_storage_account_id = module.function_storage[0].id

  # False on the first apply: the topic identity needs its roles before the subscription exists.
  create_event_subscription = var.create_scan_subscription

  # Public: Defender for Storage publishes from Microsoft's side and a private topic refused it
  # (ClientIPRejected, first scan test 15 Dec 2026). Local auth stays off. Prod: open decision (DESIGN.md).
  public_network_access_enabled = true

  tags = local.common_tags
}

# Defender for Storage malware scanning: ONLY the attachments account, never the whole subscription.
module "defender_storage" {
  count = var.create_scan_pipeline && var.defender_storage_enabled ? 1 : 0

  depends_on = [module.attachments_storage, module.event_grid]

  source = "../infra-modules/defender-storage"

  environment        = var.environment
  storage_account_id = module.attachments_storage.id

  malware_scanning_cap_gb_per_month = var.malware_scanning_cap_gb_per_month
  scan_results_event_grid_topic_id  = module.event_grid[0].topic_id
}

# ---------------------------------------------------------------------------
# 2. Monitoring
# ---------------------------------------------------------------------------

# Log Analytics workspace (log-lira-prod-cin): the minimal setup, a 1 GB a day cap.
module "log_analytics" {
  depends_on = [data.azurerm_resource_group.resource_group]

  source = "../infra-modules/log-analytics"

  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  retention_in_days   = 30
  daily_quota_gb      = 1

  tags = local.common_tags
}

# Application Insights (appi-lira-prod-cin), workspace-based. The connection string is stored in Key Vault
# (never an output); the apps read it with their identity. Public ingestion is ON (as in dev)
# 9 Dec 2026) until a private link scope exists (future scope), and local authentication is ON so the
# connection string alone can send telemetry.
module "app_insights" {
  depends_on = [module.log_analytics, module.key_vault]

  source = "../infra-modules/app-insights"

  environment                = var.environment
  resource_group_name        = data.azurerm_resource_group.resource_group.name
  log_analytics_workspace_id = module.log_analytics.id

  public_network_access_enabled = true
  local_authentication_enabled  = true

  write_connection_string_secret = true
  key_vault_id                   = module.key_vault.id

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# 3. Identity, Key Vault, registry, PostgreSQL
# ---------------------------------------------------------------------------

# id-lira-api-prod-cin: the identity of the apps. It pulls images (AcrPull, given by the registry module),
# reads secrets and writes blobs. The web app uses it too, because one registry identity serves the environment.
module "identity" {
  depends_on = [data.azurerm_resource_group.resource_group, module.attachments_storage, module.key_vault]

  source = "../infra-modules/identity"

  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  identities          = ["api"]

  role_assignments = {
    api-kv-secrets = {
      identity_key         = "api"
      scope                = module.key_vault.id
      role_definition_name = "Key Vault Secrets User"
    }
    api-attachments-blob = {
      identity_key         = "api"
      scope                = module.attachments_storage.id
      role_definition_name = "Storage Blob Data Contributor"
    }
  }

  tags = local.common_tags
}

# kv-lira-prod-cin: public for now (Entra only). Purge protection is on: a deleted vault cannot be purged early.
module "key_vault" {
  depends_on = [data.azurerm_resource_group.resource_group]

  source = "../infra-modules/key-vault"

  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  tenant_id           = data.azurerm_client_config.current.tenant_id

  purge_protection_enabled   = true # required in prod; cannot be turned off again
  soft_delete_retention_days = 90

  # Private. Enabled (and limited to the allowed IPs) only while the owner applies from a laptop,
  # because Terraform writes secrets over the data plane.
  public_network_access_enabled = var.bootstrap_public_access || local.key_vault_open
  allowed_ip_addresses          = var.allowed_ip_addresses
  # Without its private endpoint (DESIGN.md, 17 Dec 2026) the vault takes traffic from any address; every request still needs an Entra token and a role.
  network_default_action = local.key_vault_open ? "Allow" : "Deny"

  # The person or identity running Terraform writes the secrets (database password, Application Insights).
  role_assignments = {
    deployer-secrets = {
      principal_id         = data.azurerm_client_config.current.object_id
      role_definition_name = "Key Vault Secrets Officer"
    }
  }

  tags = merge(local.common_tags, { DataClassification = "Confidential" })
}

# acrliraprodcin: Premium, private (a private registry needs Premium). The app identity may pull from it.
module "container_registry" {
  depends_on = [data.azurerm_resource_group.resource_group, module.identity]

  source = "../infra-modules/container-registry"

  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name

  # Standard and public, as in dev (DESIGN.md, 30 Dec 2026). Access is by Entra login and role (AcrPull for
  # the apps, Owner or AcrPush to push). No IP rules and no private endpoint.
  sku                           = "Standard"
  public_network_access_enabled = true
  pull_principal_ids            = module.identity.principal_ids

  tags = local.common_tags
}

# psql-lira-prod-cin: General Purpose D2ds_v4 (Burstable B1ms is refused on this subscription), 32 GB, 7 days of backup, private. Stop the server when dev is idle. The administrator
# password is generated by the module and stored in Key Vault.
module "postgresql" {
  depends_on = [module.key_vault]

  source = "../infra-modules/postgresql-flexible"

  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  key_vault_id        = module.key_vault.id

  sku_name              = "GP_Standard_D2ds_v4"
  storage_mb            = 32768
  backup_retention_days = 7
  # Private (private endpoint). While bootstrap_public_access is on, the laptop's IPs may also connect, to run the migration.
  public_network_access_enabled = var.bootstrap_public_access
  firewall_rules                = local.postgresql_firewall_rules

  tags = merge(local.common_tags, { DataClassification = "Confidential" })
}

# ---------------------------------------------------------------------------
# 3a. Database stop schedule (DESIGN.md, 17 Dec 2026; start schedule removed 28 Dec 2026)
# ---------------------------------------------------------------------------

# A custom role that can read, start and stop one PostgreSQL server and do nothing else (not Contributor).
# Defined on the resource group, assigned on the server below.
resource "azurerm_role_definition" "psql_start_stop_role" {
  count = var.create_db_schedule ? 1 : 0

  name        = "role-lira-psqlstartstop-${var.environment}-${var.location_short}"
  scope       = data.azurerm_resource_group.resource_group.id
  description = "Read, start and stop a PostgreSQL Flexible Server. Used by the Automation account's schedule."

  permissions {
    actions = [
      "Microsoft.DBforPostgreSQL/flexibleServers/read",
      "Microsoft.DBforPostgreSQL/flexibleServers/start/action",
      "Microsoft.DBforPostgreSQL/flexibleServers/stop/action",
    ]
  }

  assignable_scopes = [data.azurerm_resource_group.resource_group.id]
}

# aa-lira-ops-prod-cin: stops the database every evening (IST); the owner starts it by hand. PostgreSQL Flexible Server
# has no scale to zero, so a stopped server is the only way to stop the compute charge. The runbook acts only when the
# server is in the state the action expects, so the daily stop also catches Azure's automatic restart after 7 days.
module "automation_account" {
  count = var.create_db_schedule ? 1 : 0

  depends_on = [module.postgresql, azurerm_role_definition.psql_start_stop_role]

  source = "../infra-modules/automation-account"

  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name

  runbooks = {
    dbstate = {
      description = "Starts a Stopped PostgreSQL Flexible Server or stops a Ready one."
      content     = file("${path.module}/runbooks/set-postgresql-state.ps1")
    }
  }

  schedules = {
    dbstop = {
      description = "Evening stop of the prod database."
      frequency   = "Week"
      time        = var.db_stop_time
      week_days   = var.db_stop_days
    }
  }

  # Parameter names must be lowercase here (an Azure rule); PowerShell matches them to the script's parameters regardless of case.
  job_schedules = {
    dbstop = {
      runbook    = "dbstate"
      schedule   = "dbstop"
      parameters = { serverresourceid = module.postgresql.id, action = "Stop" }
    }
  }

  # The identity may act on the one database server only.
  role_assignments = {
    postgresql = {
      scope              = module.postgresql.id
      role_definition_id = azurerm_role_definition.psql_start_stop_role[0].role_definition_resource_id
    }
  }

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# 4. Private DNS zones and private endpoints
# ---------------------------------------------------------------------------

# The privatelink zones, each linked to the prod VNet.
module "private_dns_zone" {
  depends_on = [data.azurerm_resource_group.resource_group]

  source = "../infra-modules/private-dns-zone"

  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  zones = {
    for zone, role in local.used_private_dns_zones : zone => {
      role     = role
      vnet_ids = [data.azurerm_virtual_network.virtual_network.id]
    }
  }

  tags = local.common_tags
}

# One private endpoint per key in var.private_endpoint_keys (prod keeps PostgreSQL only for now), in the pe subnet.
module "private_endpoint" {
  for_each = local.private_endpoints

  depends_on = [module.private_dns_zone, module.key_vault, module.container_registry, module.postgresql, module.attachments_storage, module.function_storage]

  source = "../infra-modules/private-endpoint"

  environment          = var.environment
  role                 = each.key
  resource_group_name  = data.azurerm_resource_group.resource_group.name
  subnet_id            = data.azurerm_subnet.pe_subnet.id
  target_resource_id   = each.value.target_resource_id
  subresource_names    = each.value.subresource_names
  private_dns_zone_ids = [module.private_dns_zone.zone_ids[each.value.zone]]

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# 5. Diagnostics, apps, the deployment VM, alerts
# ---------------------------------------------------------------------------

# Resource logs and metrics of Key Vault, PostgreSQL, the registry and the Container Apps environment, sent to Log Analytics.
module "monitor_diagnostics" {
  depends_on = [module.log_analytics, module.key_vault, module.postgresql, module.container_registry, module.container_apps]

  source = "../infra-modules/monitor-diagnostics"

  environment                = var.environment
  log_analytics_workspace_id = module.log_analytics.id

  targets = {
    kv = {
      target_resource_id  = module.key_vault.id
      log_category_groups = ["allLogs"]
      metric_categories   = ["AllMetrics"]
    }
    psql = {
      target_resource_id  = module.postgresql.id
      log_category_groups = ["allLogs"]
      metric_categories   = ["AllMetrics"]
    }
    acr = {
      target_resource_id  = module.container_registry.id
      log_category_groups = ["allLogs"]
      metric_categories   = ["AllMetrics"]
    }
    # Console and system logs of the apps (what the containers print) go to Log Analytics.
    cae = {
      target_resource_id  = module.container_apps.environment_id
      log_category_groups = ["allLogs"]
      metric_categories   = ["AllMetrics"]
    }
  }

  tags = local.common_tags
}

# cae-lira-prod-cin (external) and, once the images are pushed and database-url exists, ca-lira-web and ca-lira-api.
# With create_container_apps = false only the environment is made, so the registry exists to push to.
module "container_apps" {
  depends_on = [module.container_registry, module.identity, module.key_vault, module.postgresql, module.app_insights, module.private_endpoint]

  source = "../infra-modules/container-apps"

  environment              = var.environment
  resource_group_name      = data.azurerm_resource_group.resource_group.name
  infrastructure_subnet_id = data.azurerm_subnet.cae_subnet.id

  # External: only ca-lira-web has external ingress, on its default *.azurecontainerapps.io address (DESIGN.md, 15 Dec 2026:
  # public web tier, Front Door later). ca-lira-api stays internal. Switching this later replaces the environment.
  public_network_access_enabled = true

  registry_server      = module.container_registry.login_server
  registry_identity_id = module.identity.identity_ids["api"]

  apps = local.container_apps

  tags = local.common_tags
}

# vm-lira-agent-prod-cin: the deployment agent inside the VNet. It has no public address and no SSH rule:
# reach it with `az vm run-command` or the serial console. It pushes the images to the private registry.
module "virtual_machine" {
  count = var.create_deployment_vm ? 1 : 0

  depends_on = [data.azurerm_resource_group.resource_group]

  source = "../infra-modules/virtual-machine"

  environment          = var.environment
  role                 = "agent"
  resource_group_name  = data.azurerm_resource_group.resource_group.name
  subnet_id            = data.azurerm_subnet.vm_subnet.id
  size                 = var.vm_size
  admin_ssh_public_key = var.vm_admin_ssh_public_key
  create_public_ip     = false

  # First-boot setup: Docker, Node 22 and the Azure CLI. No secrets in it (it is kept in state).
  custom_data = file("${path.module}/cloud-init-agent.yaml")

  tags = local.common_tags
}

# The VM's identity writes the secret database-url (and reads the database administrator password for the migration).
resource "azurerm_role_assignment" "vm_key_vault_role_assignment" {
  count = var.create_deployment_vm ? 1 : 0

  scope                = module.key_vault.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = module.virtual_machine[0].principal_id
  principal_type       = "ServicePrincipal"

  depends_on = [module.virtual_machine, module.key_vault]
}

# The VM's identity may push images (az acr login --identity, then docker push).
resource "azurerm_role_assignment" "vm_acr_push_role_assignment" {
  count = var.create_deployment_vm ? 1 : 0

  scope                = module.container_registry.id
  role_definition_name = "AcrPush"
  principal_id         = module.virtual_machine[0].principal_id
  principal_type       = "ServicePrincipal"

  depends_on = [module.virtual_machine, module.container_registry]
}

# The scan Function (func-lira-scan-prod-cin): Flex Consumption, Node 22, private, VNet-integrated.
module "function_app" {
  count = var.create_scan_pipeline ? 1 : 0

  # No module.container_apps here: the API reads this app's identity (SCAN_FUNCTION_PRINCIPAL_ID), so the order is the other way round.
  depends_on = [module.function_storage, module.attachments_storage, module.private_endpoint]

  source = "../infra-modules/function-app"

  environment               = var.environment
  role                      = "scan"
  sku_name                  = "FC1" # Flex Consumption (agreed exception to rule 27)
  resource_group_name       = data.azurerm_resource_group.resource_group.name
  virtual_network_subnet_id = data.azurerm_subnet.func_subnet.id
  storage_account_id        = module.function_storage[0].id

  # Public for now (DESIGN.md, 30 Dec 2026): the owner deploys the code from a laptop. It has no HTTP
  # functions and a deploy needs an Entra login. VNet integration stays, to reach its private storage. Prod is private.
  public_network_access_enabled = true

  # A Key Vault reference, not the string itself, so the secret never lands in state. The Function identity
  # has Key Vault Secrets User (function_roles) and reaches the private vault through its VNet integration.
  application_insights_connection_string = "@Microsoft.KeyVault(SecretUri=${module.app_insights.connection_string_secret_id})"

  app_settings = {
    ATTACHMENTS_ACCOUNT_URL    = "https://${module.attachments_storage.name}.blob.core.windows.net"
    API_BASE_URL               = local.web_origin # the web app forwards only POST /internal/attachments/scan-result
    SCAN_API_AUDIENCE          = var.scan_api_audience
    ScanQueue__queueServiceUri = "https://${module.function_storage[0].name}.queue.core.windows.net"
  }

  tags = local.common_tags
}

# Roles of the Function's identity. Queue roles are on the single queue (queue scope is valid for
# Azure RBAC), blob roles on single containers where the Function does not need the whole account.
resource "azurerm_role_assignment" "function_role_assignment" {
  for_each = local.function_roles

  scope                = each.value.scope
  role_definition_name = each.value.role
  principal_id         = module.function_app[0].principal_id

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
  principal_id         = module.event_grid[0].principal_id
  principal_type       = "ServicePrincipal"

  # The queue and the container are made inside the event-grid module.
  depends_on = [module.event_grid]
}

# Alerts (action group ag-lira-prod-cin and the alerts below).
module "alerts" {
  depends_on = [module.event_grid, module.app_insights, module.function_app, module.postgresql, module.container_apps]

  source = "../infra-modules/alerts"

  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  email_receivers     = var.alert_email_receivers

  metric_alerts = merge(
    {
      # The database is running hot (sustained high CPU means the size is too small).
      psqlcpu = {
        scope_resource_id = module.postgresql.id
        metric_namespace  = "Microsoft.DBforPostgreSQL/flexibleServers"
        metric_name       = "cpu_percent"
        aggregation       = "Average"
        operator          = "GreaterThan"
        threshold         = 80
        description       = "PostgreSQL CPU is above 80 percent."
        severity          = 2
      }
    },
    # Events that Event Grid could not deliver and dead-lettered (scan pipeline only).
    var.create_scan_pipeline ? {
      deadletter = {
        scope_resource_id = module.event_grid[0].topic_id
        metric_namespace  = "Microsoft.EventGrid/topics"
        metric_name       = "DeadLetteredCount"
        aggregation       = "Total"
        operator          = "GreaterThan"
        threshold         = 0
        description       = "Scan result events were dead-lettered: the queue could not be reached."
        severity          = 1
      }
    } : {}
  )

  log_alerts = merge(
    # Failed Function runs and exceptions (needs telemetry: see application_insights_connection_string above).
    var.create_scan_pipeline ? {
      funcfail = {
        scope_resource_id = module.app_insights.id
        query             = "union requests, exceptions | where cloud_RoleName =~ '${module.function_app[0].name}' | where (itemType == 'request' and success == false) or itemType == 'exception'"
        operator          = "GreaterThan"
        threshold         = 0
        description       = "The scan Function failed or threw an exception."
        severity          = 1
      }
    } : {},
    # The API's 5xx answers, only once the API exists.
    var.create_container_apps ? {
      api5xx = {
        scope_resource_id = module.app_insights.id
        query             = "requests | where cloud_RoleName =~ '${local.api_app_name}' | where toint(resultCode) >= 500"
        operator          = "GreaterThan"
        threshold         = 0
        description       = "The API answered with a 5xx error."
        severity          = 2
      }
    } : {}
  )

  tags = local.common_tags
}

# ---------------------------------------------------------------------------
# Group 6: custom domain of the web app (step 3, after the apps exist and DNS is set)
# ---------------------------------------------------------------------------

# Adds the host name to ca-lira-web. Azure checks the CNAME and asuid TXT records first, so they must exist.
# The managed certificate can only be issued for a host name that is already on the app, and the provider cannot
# do both in one apply (a dependency loop), so the certificate and its SNI binding are made once afterwards with
# `az containerapp hostname bind` (once, see the dev README, pass 3). Azure renews that certificate itself.
resource "azurerm_container_app_custom_domain" "web_custom_domain" {
  count = var.enable_web_custom_domain && var.create_container_apps ? 1 : 0

  name             = var.web_custom_domain
  container_app_id = module.container_apps.app_ids["web"]

  lifecycle {
    # The certificate binding is set outside Terraform (az containerapp hostname bind); do not undo it.
    ignore_changes = [certificate_binding_type, container_app_environment_certificate_id]
  }
}

# www.<domain>, the second name of the web app. Its DNS records are a CNAME to the app's default address and TXT asuid.www.
# The certificate is bound with `az containerapp hostname bind`, like the apex.
resource "azurerm_container_app_custom_domain" "web_www_custom_domain" {
  count = var.enable_web_custom_domain && var.enable_web_www_domain && var.create_container_apps ? 1 : 0

  # One change at a time on the app's ingress.
  depends_on = [azurerm_container_app_custom_domain.web_custom_domain]

  name             = "www.${var.web_custom_domain}"
  container_app_id = module.container_apps.app_ids["web"]

  lifecycle {
    ignore_changes = [certificate_binding_type, container_app_environment_certificate_id]
  }
}
