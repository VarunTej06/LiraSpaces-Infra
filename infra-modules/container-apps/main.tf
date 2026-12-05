# The Container Apps environment: the shared network and logging boundary the apps run in.
# It is a "workload profiles" environment with only the pay-per-use Consumption profile.
resource "azurerm_container_app_environment" "container_app_environment" {
  name                = local.environment_name
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags

  # VNet integration: the environment lives in the delegated cae subnet.
  infrastructure_subnet_id           = var.infrastructure_subnet_id
  infrastructure_resource_group_name = local.infrastructure_resource_group_name

  # Private by default. These two settings must agree, so both follow one variable.
  internal_load_balancer_enabled = !var.public_network_access_enabled
  public_network_access          = var.public_network_access_enabled ? "Enabled" : "Disabled"

  # Hand the logs to Azure Monitor. A diagnostic setting on this environment (monitor-diagnostics
  # module, added by the root) sends them to Log Analytics, so no workspace shared key is needed.
  logs_destination = "azure-monitor"

  workload_profile {
    name                  = local.consumption_profile
    workload_profile_type = local.consumption_profile
  }

  lifecycle {
    # The Environment tag must agree with the environment in the name, so a wrong tag is caught at plan.
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# One container app per entry of var.apps (for_each, no repeated blocks).
resource "azurerm_container_app" "container_app" {
  for_each = var.apps

  name                         = local.app_names[each.key]
  resource_group_name          = var.resource_group_name
  container_app_environment_id = azurerm_container_app_environment.container_app_environment.id
  workload_profile_name        = local.consumption_profile
  revision_mode                = "Single" # a new deployment replaces the old one
  tags                         = local.tags

  # The app's user-assigned identities, used to pull images and read Key Vault secrets (no passwords).
  dynamic "identity" {
    for_each = length(each.value.identity_ids) > 0 ? [each.value.identity_ids] : []

    content {
      type         = "UserAssigned"
      identity_ids = identity.value
    }
  }

  # Private registry, signed in with a managed identity. Left out when registry_server is null.
  dynamic "registry" {
    for_each = var.registry_server == null ? [] : [var.registry_server]

    content {
      server   = registry.value
      identity = var.registry_identity_id
    }
  }

  # Key Vault references: the app reads the value itself, so it never enters Terraform state.
  dynamic "secret" {
    for_each = each.value.secrets

    content {
      name                = secret.key
      key_vault_secret_id = secret.value.key_vault_secret_id
      identity            = secret.value.identity_id
    }
  }

  # HTTPS entry point of the app.
  ingress {
    external_enabled           = each.value.external_ingress
    target_port                = each.value.target_port
    transport                  = "auto"
    allow_insecure_connections = false # plain HTTP is not served; it is redirected to HTTPS

    # All traffic goes to the newest revision.
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  template {
    min_replicas = each.value.min_replicas
    max_replicas = each.value.max_replicas

    container {
      name   = each.key
      image  = each.value.image
      cpu    = each.value.cpu
      memory = each.value.memory

      # Plain environment variables.
      dynamic "env" {
        for_each = each.value.env

        content {
          name  = env.key
          value = env.value
        }
      }

      # Environment variables whose value comes from a secret above.
      dynamic "env" {
        for_each = each.value.secrets

        content {
          name        = env.value.env_name
          secret_name = env.key
        }
      }
    }
  }

  # Explicit order: the environment first.
  depends_on = [azurerm_container_app_environment.container_app_environment]

  lifecycle {
    precondition {
      condition     = (var.registry_server == null) == (var.registry_identity_id == null)
      error_message = "Set registry_server and registry_identity_id together, or neither."
    }

    # Azure can only use an identity that is attached to the app.
    precondition {
      condition     = var.registry_identity_id == null ? true : contains(each.value.identity_ids, var.registry_identity_id)
      error_message = "registry_identity_id must also be listed in this app's identity_ids."
    }

    precondition {
      condition     = alltrue([for s in values(each.value.secrets) : contains(each.value.identity_ids, s.identity_id)])
      error_message = "Every secret's identity_id must also be listed in this app's identity_ids."
    }

    # A versionless id lets the app pick up a rotated secret without a Terraform change.
    precondition {
      condition     = alltrue([for s in values(each.value.secrets) : can(regex("^https://[^/]+\\.vault\\.azure\\.net/secrets/[^/]+$", s.key_vault_secret_id))])
      error_message = "Every key_vault_secret_id must be a versionless secret id: https://<vault>.vault.azure.net/secrets/<name>."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}
