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
  description = "Environment the logic app belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "role" {
  description = "Short word for what the logic app does, e.g. 'web' or 'jobs'. Gives the <role> part of every name."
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
  description = "Name of the existing resource group to create the logic app in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Hosting plan ----------

variable "service_plan_id" {
  description = "Id of an existing Workflow Standard plan (WS1 to WS3) to host the logic app. Null (default) creates a plan for this app."
  type        = string
  default     = null

  validation {
    condition     = var.service_plan_id == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Web/serverfarms/[^/]+$", var.service_plan_id))
    error_message = "service_plan_id must be a full App Service plan resource id."
  }
}

variable "sku_name" {
  description = "Size of the plan this module creates (ignored when service_plan_id is set): WS1, WS2 or WS3 (Workflow Standard). It supports VNet integration and private endpoints; the Consumption logic app does not, so it is not offered."
  type        = string
  default     = "WS1"

  validation {
    condition     = contains(["WS1", "WS2", "WS3"], var.sku_name)
    error_message = "sku_name must be WS1, WS2 or WS3."
  }
}

# ---------- Network and access ----------

variable "public_network_access_enabled" {
  description = "TEST ONLY. When true the logic app is reachable from the internet. Keep false (the default, private) everywhere except a module test; never true in prod. Until the later rework this lets friends test from a laptop without the foundation subnets."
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

# ---------- Storage ----------

variable "storage_account_name" {
  description = "Name of the existing storage account that holds the workflow state (made by the storage-account module; a separate account from the ticket attachments is advised). Logic App Standard cannot use an identity for it, so it needs shared keys on this account."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.storage_account_name))
    error_message = "storage_account_name must be 3 to 24 lowercase letters or digits."
  }
}

variable "storage_key_vault_secret_id" {
  description = "Id of the Key Vault secret that holds the storage account key (preferred). The logic app's identity reads it, so key_vault_reference_identity_id or the system identity needs the Key Vault Secrets User role."
  type        = string
  default     = null
}

variable "storage_account_access_key" {
  description = "Key of the storage account, when no Key Vault secret is given. Set only with TF_VAR_storage_account_access_key; never commit it."
  type        = string
  default     = null
  sensitive   = true
}

variable "storage_account_share_name" {
  description = "Name of the file share for the workflow files. Null (default) lets Azure create one."
  type        = string
  default     = null
}

# ---------- Workflow ----------

variable "enabled" {
  description = "false creates the logic app switched off."
  type        = bool
  default     = true
}

variable "app_settings" {
  description = "Plain app settings. No secrets here: use a Key Vault reference (@Microsoft.KeyVault(...))."
  type        = map(string)
  default     = {}
}

# ---------- Identity ----------

variable "system_assigned_identity" {
  description = "true (default): the logic app gets its own managed identity, to call Azure services without a password."
  type        = bool
  default     = true
}

variable "identity_ids" {
  description = "Ids of user-assigned managed identities for the logic app (made by the identity module)."
  type        = list(string)
  default     = []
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
