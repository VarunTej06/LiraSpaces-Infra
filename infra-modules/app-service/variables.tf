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
  description = "Environment the web app belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "role" {
  description = "Short word for what the web app does, e.g. 'web' or 'jobs'. Gives the <role> part of every name."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{1,12}$", var.role))
    error_message = "role must be 1 to 12 lowercase letters or digits (no hyphens)."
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
  description = "Name of the existing resource group to create the web app in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Hosting plan ----------

variable "service_plan_id" {
  description = "Id of an existing App Service plan to host the app. Null (default) creates a plan for this app."
  type        = string
  default     = null

  validation {
    condition     = var.service_plan_id == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Web/serverfarms/[^/]+$", var.service_plan_id))
    error_message = "service_plan_id must be a full App Service plan resource id."
  }
}

variable "sku_name" {
  description = "Size of the plan this module creates (ignored when service_plan_id is set): Premium v3 only (P1v3 to P3v3, P1mv3 to P5mv3). These plans support VNet integration, private endpoints and zone redundancy; Free, Basic and Standard plans are not offered."
  type        = string
  default     = "P1v3"

  validation {
    condition     = can(regex("^(P[1-3]v3|P[1-5]mv3)$", var.sku_name))
    error_message = "sku_name must be P1v3-P3v3 or P1mv3-P5mv3 (Premium v3: the enterprise plans with VNet integration and private endpoints)."
  }
}

# ---------- Network and access ----------

variable "public_network_access_enabled" {
  description = "TEST ONLY. When true the app is reachable from the internet. Keep false (the default, private) everywhere except a module test; never true in prod. Until the later rework this lets friends test from a laptop without the foundation subnets."
  type        = bool
  default     = false
}

variable "virtual_network_subnet_id" {
  description = "Subnet for outbound VNet integration (snet-lira-app-<env>-cin), delegated to Microsoft.Web/serverFarms. Required while public_network_access_enabled is false; null (default) means no integration, for a standalone test only."
  type        = string
  default     = null

  validation {
    condition     = var.virtual_network_subnet_id == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.virtual_network_subnet_id))
    error_message = "virtual_network_subnet_id must be a full subnet resource id."
  }
}

variable "identity_ids" {
  description = "Ids of user-assigned managed identities for the app (made by the identity module)."
  type        = list(string)
  default     = []
}

variable "app_settings" {
  description = "Plain app settings. No secrets here: use a Key Vault reference (@Microsoft.KeyVault(...)) and give the identity access to the vault."
  type        = map(string)
  default     = {}
}

variable "health_check_path" {
  description = "Path Azure calls to check the app is healthy, e.g. /ready. Null means no health check."
  type        = string
  default     = null

  validation {
    condition     = var.health_check_path == null ? true : startswith(var.health_check_path, "/")
    error_message = "health_check_path must start with /."
  }
}

# ---------- Runtime ----------

variable "application_stack" {
  description = <<-EOT
    What the app runs. Give a container (docker_image_name such as "web:1.0" and docker_registry_url such as
    "https://acrliradevcin.azurecr.io") or one language version (node_version "20-lts", python_version "3.12",
    dotnet_version "8.0").
  EOT
  type = object({
    docker_image_name   = optional(string)
    docker_registry_url = optional(string)
    node_version        = optional(string)
    python_version      = optional(string)
    dotnet_version      = optional(string)
  })
  default = { node_version = "20-lts" }

  validation {
    condition     = length([for v in values(var.application_stack) : v if v != null]) >= 1
    error_message = "application_stack needs a container image or a language version."
  }

  validation {
    condition     = (var.application_stack.docker_image_name == null) == (var.application_stack.docker_registry_url == null)
    error_message = "docker_image_name and docker_registry_url go together."
  }
}

variable "container_registry_identity_client_id" {
  description = "Client id of the user-assigned identity (in identity_ids) that pulls the image from the registry; it needs the AcrPull role. Null for a language runtime or a public image."
  type        = string
  default     = null

  validation {
    condition     = var.container_registry_identity_client_id == null ? true : can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.container_registry_identity_client_id))
    error_message = "container_registry_identity_client_id must be a GUID."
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
