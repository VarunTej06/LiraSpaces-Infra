variable "subscription_id" {
  description = "Azure subscription id (a GUID, not a secret) for the provider. Its value is set in the env tfvars file."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.subscription_id))
    error_message = "subscription_id must be a GUID such as 00000000-0000-0000-0000-000000000000."
  }
}

# ---------- Naming inputs ----------

variable "environment" {
  description = "Environment the Container Apps environment belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "location" {
  description = "Azure region. Liraspaces runs only in Central India."
  type        = string
  default     = "centralindia"

  validation {
    condition     = var.location == "centralindia"
    error_message = "location must be 'centralindia' (owner's rule 4)."
  }
}

variable "location_short" {
  description = "Short region code used in names."
  type        = string
  default     = "cin"

  validation {
    condition     = var.location_short == "cin"
    error_message = "location_short must be 'cin' (Central India)."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group to create the environment and apps in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Environment ----------

variable "infrastructure_subnet_id" {
  description = "Id of the 'cae' subnet (/27 or larger; the foundation makes a /26), delegated to Microsoft.App/environments and used by nothing else."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.infrastructure_subnet_id))
    error_message = "infrastructure_subnet_id must be a full subnet resource id."
  }
}

variable "public_network_access_enabled" {
  description = "false (default): the environment has only a private IP in the VNet. true: apps with external_ingress are reachable from the internet. Changing it REPLACES the environment and its apps."
  type        = bool
  default     = false
}

# ---------- Registry (optional) ----------

variable "registry_server" {
  description = "Login server of the container registry, e.g. acrliradevcin.azurecr.io. null when every image is public."
  type        = string
  default     = null

  validation {
    condition     = var.registry_server == null ? true : can(regex("^[a-z0-9]+\\.azurecr\\.io$", var.registry_server))
    error_message = "registry_server must look like <name>.azurecr.io (no https://, no path)."
  }
}

variable "registry_identity_id" {
  description = "Id of the user-assigned identity that pulls images (it needs AcrPull on the registry). Set together with registry_server."
  type        = string
  default     = null

  validation {
    condition     = var.registry_identity_id == null ? true : can(regex("/providers/Microsoft.ManagedIdentity/userAssignedIdentities/[^/]+$", var.registry_identity_id))
    error_message = "registry_identity_id must be a user-assigned identity resource id."
  }
}

# ---------- Apps ----------

variable "apps" {
  description = <<-EOT
    Container apps to create, keyed by a short role (web, api). The name becomes ca-lira-<key>-<env>-<region>.
    image: full image reference including the tag.
    cpu / memory: memory in Gi must be twice the vCPU, e.g. 0.25 and "0.5Gi", 1 and "2Gi".
    min_replicas / max_replicas: 0 as minimum lets the app scale to zero when idle.
    target_port: the port the container listens on.
    external_ingress: true = reachable from outside the environment; false = only by apps in the same environment.
    identity_ids: user-assigned identities of the app (must include the registry and secret identities used).
    env: plain environment variables, name => value. Never put a secret here.
    secrets: Key Vault references, keyed by the container app secret name. Each one becomes the environment
    variable env_name. key_vault_secret_id is the versionless secret id; identity_id reads it.
  EOT
  type = map(object({
    image            = string
    cpu              = optional(number, 0.25)
    memory           = optional(string, "0.5Gi")
    min_replicas     = optional(number, 0)
    max_replicas     = optional(number, 1)
    target_port      = number
    external_ingress = optional(bool, false)
    identity_ids     = optional(list(string), [])
    env              = optional(map(string), {})
    secrets = optional(map(object({
      env_name            = string
      key_vault_secret_id = string
      identity_id         = string
    })), {})
  }))

  validation {
    condition     = alltrue([for k in keys(var.apps) : can(regex("^[a-z0-9]{1,12}$", k))])
    error_message = "App keys must be 1 to 12 lowercase letters or digits (a container app name is limited to 32 characters)."
  }

  validation {
    condition     = alltrue([for a in values(var.apps) : a.cpu >= 0.25 && a.cpu <= 4 && floor(a.cpu * 4) == a.cpu * 4 && a.memory == "${a.cpu * 2}Gi"])
    error_message = "cpu must be 0.25 to 4 in steps of 0.25, and memory must be twice the cpu in Gi (e.g. cpu 0.5 with memory \"1Gi\")."
  }

  validation {
    condition     = alltrue([for a in values(var.apps) : a.min_replicas >= 0 && a.max_replicas >= 1 && a.max_replicas <= 1000 && a.min_replicas <= a.max_replicas])
    error_message = "Replicas must satisfy 0 <= min_replicas <= max_replicas, with max_replicas from 1 to 1000."
  }

  validation {
    condition     = alltrue([for a in values(var.apps) : a.target_port >= 1 && a.target_port <= 65535])
    error_message = "target_port must be between 1 and 65535."
  }

  validation {
    condition = alltrue(flatten([
      for a in values(var.apps) : [for name in keys(a.secrets) : can(regex("^[a-z0-9]([a-z0-9-]{0,251}[a-z0-9])?$", name))]
    ]))
    error_message = "Secret names (the keys of secrets) must be lowercase letters, digits and '-', starting and ending with a letter or digit."
  }
}

# ---------- Tags ----------

variable "tags" {
  description = "Caller tags: Application, Environment, Owner, CostCenter, CostCenterEnvironment, ManagedBy, Repository, TerraformRoot, Purpose, BusinessContact, SupportContact, Criticality (plus optional DataClassification). The module adds Module, ModuleAuthor and CreatedDate."
  type        = map(string)

  validation {
    condition = alltrue([
      for k in ["Application", "Environment", "Owner", "CostCenter", "CostCenterEnvironment", "ManagedBy", "Repository", "TerraformRoot", "Purpose", "BusinessContact", "SupportContact", "Criticality"] :
      contains(keys(var.tags), k)
    ])
    error_message = "tags must contain Application, Environment, Owner, CostCenter, CostCenterEnvironment, ManagedBy, Repository, TerraformRoot, Purpose, BusinessContact, SupportContact and Criticality."
  }

  validation {
    condition     = !anytrue([for v in values(var.tags) : strcontains(v, "@")])
    error_message = "Tag values must not contain '@': the repository is public, so no emails (first names or usernames only)."
  }
}
