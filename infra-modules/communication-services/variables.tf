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
  description = "Environment the Communication Services belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "unique_suffix" {
  description = "Optional two digits added before the region when a name is already taken in Azure, e.g. \"01\" gives acs-lira-dev-01-cin. Empty adds nothing."
  type        = string
  default     = ""

  validation {
    condition     = can(regex("^([0-9]{2})?$", var.unique_suffix))
    error_message = "unique_suffix must be empty or exactly two digits, e.g. 01."
  }
}

variable "location_short" {
  description = "Short region code used in names. This Azure service is global, so there is no location variable."
  type        = string
  default     = "cin"

  validation {
    condition     = var.location_short == "cin"
    error_message = "location_short must be 'cin' (Central India)."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group to create the resources in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Communication Services ----------

variable "data_location" {
  description = "Geography where Azure stores the service data at rest. Changing it replaces the resources."
  type        = string
  default     = "India"

  validation {
    condition     = contains(["Africa", "Asia Pacific", "Australia", "Brazil", "Canada", "Europe", "France", "Germany", "India", "Japan", "Korea", "Norway", "Switzerland", "UAE", "UK", "United States"], var.data_location)
    error_message = "data_location must be one of the geographies Azure Communication Services accepts, e.g. India."
  }
}

# ---------- Connection string in Key Vault (optional) ----------

variable "write_connection_string_secret" {
  description = "true stores the connection string in the Key Vault key_vault_id. A separate bool because the vault id may be unknown until apply."
  type        = bool
  default     = false
}

variable "key_vault_id" {
  description = "Id of the Key Vault that receives the secret. Needed when write_connection_string_secret is true."
  type        = string
  default     = null

  validation {
    condition     = var.key_vault_id == null ? true : can(regex("(?i)^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.KeyVault/vaults/[^/]+$", var.key_vault_id))
    error_message = "key_vault_id must be a full Key Vault resource id."
  }
}

variable "connection_string_secret_version" {
  description = "Terraform cannot read back a write-only value. Raise this number to write the current connection string to Key Vault again (e.g. after regenerating the access key)."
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
