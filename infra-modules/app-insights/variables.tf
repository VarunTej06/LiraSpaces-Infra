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
  description = "Environment Application Insights belongs to."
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
  description = "Name of the existing resource group for Application Insights (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Application Insights settings ----------

variable "log_analytics_workspace_id" {
  description = "Resource id of the Log Analytics workspace that stores the data (log-analytics module, output id)."
  type        = string

  validation {
    condition     = can(regex("(?i)^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.OperationalInsights/workspaces/[^/]+$", var.log_analytics_workspace_id))
    error_message = "log_analytics_workspace_id must be a full Log Analytics workspace resource id."
  }
}

variable "local_authentication_enabled" {
  description = "Allow sending data with the connection string (instrumentation key) alone. Off by default: the app must then sign in with Microsoft Entra ID."
  type        = bool
  default     = false
}

variable "public_network_access_enabled" {
  description = "Allow sending and querying data over the public internet. Off by default; turn on while there is no Azure Monitor Private Link Scope."
  type        = bool
  default     = false
}

# ---------- Key Vault (optional) ----------

variable "write_connection_string_secret" {
  description = "Write the connection string to Key Vault as the secret appinsights-connection-string. Needs key_vault_id."
  type        = bool
  default     = false
}

variable "key_vault_id" {
  description = "Resource id of the Key Vault for the secret. Used only when write_connection_string_secret is true."
  type        = string
  default     = null

  validation {
    condition     = var.key_vault_id == null ? true : can(regex("(?i)^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.KeyVault/vaults/[^/]+$", var.key_vault_id))
    error_message = "key_vault_id must be a full Key Vault resource id."
  }
}

variable "connection_string_secret_version" {
  description = "Raise this number to write the connection string to Key Vault again (write-only values are not compared)."
  type        = number
  default     = 1

  validation {
    condition     = var.connection_string_secret_version >= 1 && floor(var.connection_string_secret_version) == var.connection_string_secret_version
    error_message = "connection_string_secret_version must be a whole number, 1 or higher."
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
