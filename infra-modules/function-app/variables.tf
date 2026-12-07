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
  description = "Environment the function app belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "role" {
  description = "Short word for what the function app does, e.g. 'web' or 'jobs'. Gives the <role> part of every name."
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
  description = "Name of the existing resource group to create the function app in (passed in by the caller)."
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
  description = "Size of the plan this module creates (ignored when service_plan_id is set): Elastic Premium (EP1 to EP3, scales out, pre-warmed instances) or Premium v3 (P1v3 to P3v3, P1mv3 to P5mv3). All support VNet integration and private endpoints. Consumption, Basic and Standard plans are not offered."
  type        = string
  default     = "EP1"

  validation {
    condition     = can(regex("^(EP[1-3]|P[1-3]v3|P[1-5]mv3)$", var.sku_name))
    error_message = "sku_name must be EP1-EP3, P1v3-P3v3 or P1mv3-P5mv3 (the enterprise plans with VNet integration and private endpoints)."
  }
}

# ---------- Network and access ----------

variable "virtual_network_subnet_id" {
  description = "Subnet for outbound VNet integration (snet-lira-app-<env>-cin), delegated to Microsoft.Web/serverFarms. Required: the app is private only."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.virtual_network_subnet_id))
    error_message = "virtual_network_subnet_id must be a full subnet resource id."
  }
}

variable "always_on" {
  description = "Keep the app loaded. false (default) matches the default Elastic Premium plan (EP1-EP3), which does not support it; set true on a Premium v3 plan (a precondition checks a plan the module creates)."
  type        = bool
  default     = false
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

# ---------- Storage ----------

variable "storage_account_name" {
  description = "Name of the existing storage account the function runtime uses (made by the storage-account module; a separate account from the ticket attachments is advised)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "storage_account_name must be 3 to 24 lowercase letters or digits."
  }
}

variable "storage_account_access_key" {
  description = "Key of the storage account. Null (default) makes the app use its managed identity instead, which needs shared keys off and three roles (see the README). Set only with TF_VAR_storage_account_access_key."
  type        = string
  default     = null
  sensitive   = true
}

# ---------- Runtime ----------

variable "application_stack" {
  description = "What the functions run: one of node_version (\"20\"), python_version (\"3.12\") or dotnet_version (\"8.0\", with use_dotnet_isolated_runtime = true)."
  type = object({
    node_version                = optional(string)
    python_version              = optional(string)
    dotnet_version              = optional(string)
    use_dotnet_isolated_runtime = optional(bool)
  })
  default = { node_version = "20" }

  validation {
    condition     = length([for v in [var.application_stack.node_version, var.application_stack.python_version, var.application_stack.dotnet_version] : v if v != null]) == 1
    error_message = "application_stack needs exactly one of node_version, python_version or dotnet_version."
  }
}

variable "functions_extension_version" {
  description = "Functions runtime major version."
  type        = string
  default     = "~4"

  validation {
    condition     = can(regex("^~[0-9]+$", var.functions_extension_version))
    error_message = "functions_extension_version must look like ~4."
  }
}

variable "application_insights_connection_string" {
  description = "Connection string of the Application Insights resource. It is a secret by the repository rules: set only with TF_VAR_application_insights_connection_string. Null means no Application Insights."
  type        = string
  default     = null
  sensitive   = true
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
