locals {
  # The resource group liraspaces-foundation made for this environment.
  resource_group_name  = "rg-lira-${var.environment}-${var.location_short}"
  virtual_network_name = "vnet-lira-${var.environment}-${var.location_short}"

  # Public access on the storage accounts only while the owner applies from a laptop (bootstrap_public_access).
  bootstrap_network_access = var.bootstrap_public_access ? "Enabled" : "Disabled"

  # Tags every module call needs: the base tags plus the two this root decides.
  common_tags = merge(var.tags, {
    Environment   = var.environment
    TerraformRoot = "liraspaces-dev"
  })

  # Queue names, passed to the event-grid module and used in role scopes and the Function settings.
  scan_queue_name        = "scan-results"
  scan_poison_queue_name = "scan-results-poison"

  # Container names on the attachments account (also made by the storage-account call).
  attachments_containers = ["attachments", "quarantine"]

  # Queue-level and container-level scopes (ids built from the account ids; no data blocks).
  scan_queue_scope        = "${module.function_storage.id}/queueServices/default/queues/${local.scan_queue_name}"
  scan_poison_queue_scope = "${module.function_storage.id}/queueServices/default/queues/${local.scan_poison_queue_name}"
  dead_letter_scope       = "${module.function_storage.id}/blobServices/default/containers/${module.event_grid.dead_letter_container_name}"

  # The Function identity's roles: descriptive key => scope and role.
  function_roles = merge(
    {
      function_storage_blob_owner = { scope = module.function_storage.id, role = "Storage Blob Data Owner" }
      scan_queue_reader           = { scope = local.scan_queue_scope, role = "Storage Queue Data Reader" }
      scan_queue_processor        = { scope = local.scan_queue_scope, role = "Storage Queue Data Message Processor" }
      poison_queue_sender         = { scope = local.scan_poison_queue_scope, role = "Storage Queue Data Message Sender" }
    },
    {
      for c in local.attachments_containers : "attachments_${c}_blob_contributor" => {
        scope = "${module.attachments_storage.id}/blobServices/default/containers/${c}"
        role  = "Storage Blob Data Contributor"
      }
    }
  )

  # The Event Grid topic identity's roles.
  event_grid_roles = {
    scan_queue_sender       = { scope = local.scan_queue_scope, role = "Storage Queue Data Message Sender" }
    dead_letter_contributor = { scope = local.dead_letter_scope, role = "Storage Blob Data Contributor" }
  }

  # Private DNS zones (name fixed by Azure) => the short word used in the VNet link name.
  private_dns_zones = {
    "privatelink.vaultcore.azure.net"         = "vault"
    "privatelink.azurecr.io"                  = "acr"
    "privatelink.postgres.database.azure.com" = "psql"
    "privatelink.blob.core.windows.net"       = "blob"
    "privatelink.queue.core.windows.net"      = "queue"
  }

  # Private endpoints, keyed by the role word in the name (pep-lira-<key>-dev-cin).
  private_endpoints = {
    kv = {
      target_resource_id = module.key_vault.id
      subresource_names  = ["vault"]
      zone               = "privatelink.vaultcore.azure.net"
    }
    acr = {
      target_resource_id = module.container_registry.id
      subresource_names  = ["registry"]
      zone               = "privatelink.azurecr.io"
    }
    psql = {
      target_resource_id = module.postgresql.id
      subresource_names  = ["postgresqlServer"]
      zone               = "privatelink.postgres.database.azure.com"
    }
    attblob = {
      target_resource_id = module.attachments_storage.id
      subresource_names  = ["blob"]
      zone               = "privatelink.blob.core.windows.net"
    }
    funcblob = {
      target_resource_id = module.function_storage.id
      subresource_names  = ["blob"]
      zone               = "privatelink.blob.core.windows.net"
    }
    funcqueue = {
      target_resource_id = module.function_storage.id
      subresource_names  = ["queue"]
      zone               = "privatelink.queue.core.windows.net"
    }
  }

  # The container apps. Empty until the images are pushed (create_container_apps). The ports are the ones
  # the images listen on: change them here if an image uses another port.
  registry_login_server = module.container_registry.login_server
  api_env = {
    DB_HOST                    = module.postgresql.fqdn
    DB_NAME                    = module.postgresql.database_name
    DB_USER                    = "liraadmin" # the postgresql-flexible module's default administrator_login
    ATTACHMENTS_ACCOUNT_URL    = "https://${module.attachments_storage.name}.blob.core.windows.net"
    AZURE_CLIENT_ID            = module.identity.client_ids["api"] # tells the Azure SDK which identity to use
    SCAN_FUNCTION_PRINCIPAL_ID = module.function_app.principal_id
    SCAN_ENTRA_TENANT_ID       = data.azurerm_client_config.current.tenant_id
    SCAN_API_AUDIENCE          = var.scan_api_audience
  }

  all_container_apps = {
    web = {
      image            = "${local.registry_login_server}/lira-web:${var.web_image_tag}"
      target_port      = 3000
      external_ingress = true # reachable from the VNet only: the environment is internal
      identity_ids     = [module.identity.identity_ids["api"]]
    }
    api = {
      image            = "${local.registry_login_server}/lira-api:${var.api_image_tag}"
      target_port      = 3000
      external_ingress = false
      identity_ids     = [module.identity.identity_ids["api"]]
      env              = local.api_env
      secrets = {
        db-password = {
          env_name            = "DB_PASSWORD"
          key_vault_secret_id = module.postgresql.password_secret_id
          identity_id         = module.identity.identity_ids["api"]
        }
        appinsights-connection-string = {
          env_name            = "APPLICATIONINSIGHTS_CONNECTION_STRING"
          key_vault_secret_id = module.app_insights.connection_string_secret_id
          identity_id         = module.identity.identity_ids["api"]
        }
      }
    }
  }

  # Nothing is made until create_container_apps is true (the images must exist first).
  container_apps = { for key, app in local.all_container_apps : key => app if var.create_container_apps }
}
