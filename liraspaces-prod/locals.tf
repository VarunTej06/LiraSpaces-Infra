locals {
  # The resource group liraspaces-foundation made for this environment.
  resource_group_name  = "rg-lira-${var.environment}-${var.location_short}"
  virtual_network_name = "vnet-lira-${var.environment}-${var.location_short}"

  # Public access on Key Vault, the registry and the storage accounts only while the owner applies
  # from a laptop (bootstrap_public_access), and then only for the allowed IPs.
  # PostgreSQL firewall rules for the laptop migration: one rule per allowed IP (a bare IP or a CIDR range), only while
  # bootstrap_public_access is true. The private endpoint stays either way.
  postgresql_firewall_rules = var.bootstrap_public_access ? {
    for index, ip in var.allowed_ip_addresses : "laptop-${index}" => {
      start_ip_address = cidrhost(strcontains(ip, "/") ? ip : "${ip}/32", 0)
      end_ip_address   = cidrhost(strcontains(ip, "/") ? ip : "${ip}/32", -1)
    }
  } : {}

  bootstrap_network_access = var.bootstrap_public_access ? "Enabled" : "Disabled"

  # Tags every module call needs: the base tags plus the two this root decides.
  common_tags = merge(var.tags, {
    Environment   = var.environment
    TerraformRoot = "liraspaces-prod"
  })

  # ---------------------------------------------------------------------------
  # The two container apps (names are built here, so the web app can name the API without a dependency cycle)
  # ---------------------------------------------------------------------------

  api_app_name = "ca-lira-api-${var.environment}-${var.location_short}"
  web_app_name = "ca-lira-web-${var.environment}-${var.location_short}"

  # Both Dockerfiles in the Lira repo listen on 8080 and the images are named liraspaces-api and liraspaces-web.
  app_port = 8080

  # The public address of the web app: <app name>.<default domain of the environment>. The environment is external
  # (only the web app has external ingress), so this is the one address people use. It is known once the environment
  # exists. Front Door replaces it later.
  # The storage CORS origin: always the custom domain name. It cannot use web_origin, which reads the Container Apps
  # default domain and would make a dependency loop (the apps need the storage account, the storage CORS would need the apps).
  cors_web_origin = var.enable_web_custom_domain ? "https://${var.web_custom_domain}" : var.web_default_origin

  # With the custom domain on, people (and the API's CORS check) use that name instead.
  web_origin = "https://${var.enable_web_custom_domain ? var.web_custom_domain : "${local.web_app_name}.${module.container_apps.default_domain}"}"

  # The versionless address of the secret database-url. The VM writes it after the migration (never Terraform),
  # so only the address is built here and Terraform never reads the value.
  database_url_secret_id = "${trimsuffix(module.key_vault.vault_uri, "/")}/secrets/database-url"

  # The versionless addresses of the Google secrets, created by hand in Key Vault. Only the addresses are built here:
  # Terraform never reads or stores the values.
  google_client_secret_secret_id = "${trimsuffix(module.key_vault.vault_uri, "/")}/secrets/google-client-secret"
  token_encryption_key_secret_id = "${trimsuffix(module.key_vault.vault_uri, "/")}/secrets/token-encryption-key"

  # What the API reads (api/src/config.ts in the Lira repo). DATABASE_SSL stays at its default (require).
  # ALLOWED_ORIGINS is the web app's public origin (scheme and host only). No STORAGE_* or SCAN_* yet (stage 5).
  google_enabled = var.google_client_id != null

  api_env = merge({
    PORT            = tostring(local.app_port)
    ALLOWED_ORIGINS = local.web_origin
    COOKIE_SECURE   = "true"
    # Proxies in front of the API: platform edge, nginx in the web app, platform edge. Found by the first smoke test
    # (with 1 the API saw only the internal address). Add one when Front Door is put in front.
    TRUST_PROXY_HOPS = "3"
    # Google: all four settings must be set together (the other two are the secrets below). This redirect address is the
    # connected-account callback; the sign-in callback is built by the API as <first ALLOWED_ORIGINS>/api/auth/google/callback.
    # Attachments: the API signs short-lived links with its managed identity (a user delegation key), so there is no
    # STORAGE_KEY. AZURE_CLIENT_ID picks the user-assigned identity (Container Apps sets IDENTITY_ENDPOINT and IDENTITY_HEADER).
    STORAGE_ACCOUNT   = module.attachments_storage.name
    STORAGE_CONTAINER = "attachments"
    AZURE_CLIENT_ID   = module.identity.client_ids["api"]
    },
    # Google: all four settings or none (the other two are secrets below).
    local.google_enabled ? {
      GOOGLE_CLIENT_ID    = var.google_client_id
      GOOGLE_REDIRECT_URI = "${local.web_origin}/api/google/callback"
    } : {},
    # Scan results route: all three settings together, or the API answers 404 on it.
    var.create_scan_pipeline ? {
      SCAN_ENTRA_TENANT_ID       = data.azurerm_client_config.current.tenant_id
      SCAN_FUNCTION_PRINCIPAL_ID = module.function_app[0].principal_id
      SCAN_API_AUDIENCE          = var.scan_api_audience
    } : {}
  )

  # The web app (nginx) proxies to the API by its app name inside the environment. STORAGE_ORIGIN is the attachments
  # account's address (https only, no wildcard): the web app puts it in the content security policy connect-src, so the
  # browser may upload and download there.
  web_env = {
    API_UPSTREAM   = local.api_app_name
    STORAGE_ORIGIN = "https://${module.attachments_storage.name}.blob.core.windows.net"
  }

  all_container_apps = {
    web = {
      image            = "${module.container_registry.login_server}/liraspaces-web:${var.web_image_tag}"
      target_port      = local.app_port
      external_ingress = true # the only public app
      identity_ids     = [module.identity.identity_ids["api"]]
      env              = local.web_env
    }
    api = {
      image            = "${module.container_registry.login_server}/liraspaces-api:${var.api_image_tag}"
      target_port      = local.app_port
      external_ingress = false # reached by the web app only
      min_replicas     = 1     # no scale to zero: a cold start outlasted the web proxy's 60 s timeout (504 on sign-up)
      identity_ids     = [module.identity.identity_ids["api"]]
      env              = local.api_env
      secrets = merge({
        database-url = {
          env_name            = "DATABASE_URL"
          key_vault_secret_id = local.database_url_secret_id
          identity_id         = module.identity.identity_ids["api"]
        }
        appinsights-connection-string = {
          env_name            = "APPLICATIONINSIGHTS_CONNECTION_STRING"
          key_vault_secret_id = module.app_insights.connection_string_secret_id
          identity_id         = module.identity.identity_ids["api"]
        }
        },
        local.google_enabled ? {
          google-client-secret = {
            env_name            = "GOOGLE_CLIENT_SECRET"
            key_vault_secret_id = local.google_client_secret_secret_id
            identity_id         = module.identity.identity_ids["api"]
          }
          token-encryption-key = {
            env_name            = "TOKEN_ENCRYPTION_KEY"
            key_vault_secret_id = local.token_encryption_key_secret_id
            identity_id         = module.identity.identity_ids["api"]
          }
      } : {})
    }
  }

  # Nothing is made until create_container_apps is true (the images and the database-url secret must exist first).
  container_apps = { for key, app in local.all_container_apps : key => app if var.create_container_apps }

  # ---------------------------------------------------------------------------
  # Private DNS zones and private endpoints
  # ---------------------------------------------------------------------------

  # Private DNS zones (name fixed by Azure) => the short word used in the VNet link name.
  # The Container Apps default domain needs no zone: the environment is external.
  private_dns_zones = {
    "privatelink.vaultcore.azure.net"         = "vault"
    "privatelink.postgres.database.azure.com" = "psql"
    "privatelink.blob.core.windows.net"       = "blob"
    "privatelink.queue.core.windows.net"      = "queue"
  }

  # Private endpoints, keyed by the role word in the name (pep-lira-<key>-prod-cin).
  # The Function's storage endpoints exist only with the scan pipeline.
  all_private_endpoints = merge(
    {
      kv = {
        target_resource_id = module.key_vault.id
        subresource_names  = ["vault"]
        zone               = "privatelink.vaultcore.azure.net"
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
    },
    var.create_scan_pipeline ? {
      funcblob = {
        target_resource_id = module.function_storage[0].id
        subresource_names  = ["blob"]
        zone               = "privatelink.blob.core.windows.net"
      }
      funcqueue = {
        target_resource_id = module.function_storage[0].id
        subresource_names  = ["queue"]
        zone               = "privatelink.queue.core.windows.net"
      }
    } : {}
  )

  # Only the endpoints named in var.private_endpoint_keys (psql only for now; DESIGN.md, 30 Dec 2026).
  private_endpoints = { for key, endpoint in local.all_private_endpoints : key => endpoint if contains(var.private_endpoint_keys, key) }

  # The privatelink zones that the endpoints in use need (no zone, no monthly charge for an unused one).
  used_private_dns_zones = { for zone, role in local.private_dns_zones : zone => role if contains([for endpoint in values(local.private_endpoints) : endpoint.zone], zone) }

  # A service with no endpoint must be reachable another way: public access on and the firewall open (Entra only).
  # Key Vault: also on while bootstrap_public_access is true (the laptop writes secrets), but then only for the allowed IPs.
  key_vault_open = !contains(var.private_endpoint_keys, "kv")
  # Function storage: public when either of its two endpoints is missing, because it needs both blob and queue.
  function_storage_open = !(contains(var.private_endpoint_keys, "funcblob") && contains(var.private_endpoint_keys, "funcqueue"))

  # ---------------------------------------------------------------------------
  # Attachment malware-scan pipeline (ADR-0016): only with create_scan_pipeline = true
  # ---------------------------------------------------------------------------

  # Queue names, passed to the event-grid module and used in role scopes and the Function settings.
  scan_queue_name        = "scan-results"
  scan_poison_queue_name = "scan-results-poison"

  # Container names on the attachments account (also made by the storage-account call).
  attachments_containers = ["attachments", "quarantine"]

  # Queue-level and container-level scopes (ids built from the account ids; no data blocks).
  scan_queue_scope        = var.create_scan_pipeline ? "${module.function_storage[0].id}/queueServices/default/queues/${local.scan_queue_name}" : null
  scan_poison_queue_scope = var.create_scan_pipeline ? "${module.function_storage[0].id}/queueServices/default/queues/${local.scan_poison_queue_name}" : null

  # The Function identity's roles: descriptive key => scope and role.
  function_roles = var.create_scan_pipeline ? merge(
    {
      function_storage_blob_owner = { scope = module.function_storage[0].id, role = "Storage Blob Data Owner" }
      scan_queue_reader           = { scope = local.scan_queue_scope, role = "Storage Queue Data Reader" }
      scan_queue_processor        = { scope = local.scan_queue_scope, role = "Storage Queue Data Message Processor" }
      poison_queue_sender         = { scope = local.scan_poison_queue_scope, role = "Storage Queue Data Message Sender" }
      key_vault_secrets_user      = { scope = module.key_vault.id, role = "Key Vault Secrets User" } # reads the Application Insights connection string reference
    },
    {
      for c in local.attachments_containers : "attachments_${c}_blob_contributor" => {
        scope = "${module.attachments_storage.id}/blobServices/default/containers/${c}"
        role  = "Storage Blob Data Contributor"
      }
    }
  ) : {}

  # The Event Grid topic identity's roles. Account scope on purpose: Event Grid's delivery check
  # failed ("Managed Identity Authorization Error") with the same roles at queue and container scope.
  event_grid_roles = var.create_scan_pipeline ? {
    scan_queue_sender       = { scope = module.function_storage[0].id, role = "Storage Queue Data Message Sender" }
    dead_letter_contributor = { scope = module.function_storage[0].id, role = "Storage Blob Data Contributor" }
  } : {}
}
