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
  description = "Environment the server belongs to."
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
  description = "Name of the existing resource group to create the server in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

variable "unique_suffix" {
  description = "Optional two digits such as '01', placed before the region when the name is already taken in Azure."
  type        = string
  default     = ""

  validation {
    condition     = can(regex("^([0-9]{2})?$", var.unique_suffix))
    error_message = "unique_suffix must be empty or exactly two digits, e.g. 01."
  }
}

# ---------- Server settings ----------

# Not called "version": Terraform reserves that word as a variable name.
variable "postgresql_version" {
  description = "PostgreSQL major version. Liraspaces uses 16."
  type        = string
  default     = "16"

  validation {
    condition     = contains(["11", "12", "13", "14", "15", "16", "17", "18"], var.postgresql_version)
    error_message = "postgresql_version must be a major version from 11 to 18."
  }
}

variable "sku_name" {
  description = "Compute size as <tier>_<VM size>: B_ (burstable, cheap), GP_ (general purpose) or MO_ (memory optimised)."
  type        = string
  default     = "B_Standard_B1ms"

  validation {
    condition     = can(regex("^(B|GP|MO)_Standard_[A-Za-z0-9_]+$", var.sku_name))
    error_message = "sku_name must look like B_Standard_B1ms or GP_Standard_D2s_v3."
  }
}

variable "storage_mb" {
  description = "Storage in MB. Can be increased later but never decreased."
  type        = number
  default     = 32768

  validation {
    condition     = contains([32768, 65536, 131072, 262144, 524288, 1048576, 2097152, 4193280, 4194304, 8388608, 16777216, 33553408], var.storage_mb)
    error_message = "storage_mb must be one of: 32768, 65536, 131072, 262144, 524288, 1048576, 2097152, 4193280, 4194304, 8388608, 16777216, 33553408."
  }
}

variable "backup_retention_days" {
  description = "Days automatic backups are kept (7 to 35)."
  type        = number
  default     = 7

  validation {
    condition     = var.backup_retention_days >= 7 && var.backup_retention_days <= 35 && floor(var.backup_retention_days) == var.backup_retention_days
    error_message = "backup_retention_days must be a whole number from 7 to 35."
  }
}

# ---------- Administrator and secret ----------

variable "administrator_login" {
  description = "Name of the PostgreSQL administrator (not a secret). Changing it replaces the server."
  type        = string
  default     = "liraadmin"

  validation {
    condition = (
      can(regex("^[a-z][a-z0-9_]{0,62}$", var.administrator_login)) &&
      !startswith(var.administrator_login, "pg_") &&
      !contains(["azure_superuser", "azure_pg_admin", "admin", "administrator", "root", "guest", "public"], var.administrator_login)
    )
    error_message = "administrator_login must start with a letter, use lowercase letters, digits or _, not start with pg_, and not be a reserved name such as admin or root."
  }
}

variable "password_version" {
  description = "Raise by 1 to set a new password on the server and in Key Vault together (rotation, or after a half-finished apply)."
  type        = number
  default     = 1

  validation {
    condition     = var.password_version >= 1 && floor(var.password_version) == var.password_version
    error_message = "password_version must be a whole number, 1 or higher."
  }
}

variable "key_vault_id" {
  description = "Id of the Key Vault that receives the administrator password. The person or pipeline applying needs 'Key Vault Secrets Officer' on it."
  type        = string

  validation {
    condition     = can(regex("(?i)^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.KeyVault/vaults/[^/]+$", var.key_vault_id))
    error_message = "key_vault_id must be a full Key Vault resource id."
  }
}

# ---------- Network ----------

variable "public_network_access_enabled" {
  description = "Reach the server over the internet (through firewall rules). Off by default: use a private endpoint."
  type        = bool
  default     = false
}

variable "firewall_rules" {
  description = "Allowed address ranges while public access is on: map of rule name to start and end IPv4 address. Personal values: NOT in tfvars, set TF_VAR_firewall_rules."
  type = map(object({
    start_ip_address = string
    end_ip_address   = string
  }))
  default   = {}
  sensitive = true

  validation {
    condition     = alltrue([for name in keys(var.firewall_rules) : can(regex("^[A-Za-z0-9_-]{1,80}$", name))])
    error_message = "Firewall rule names may use letters, digits, _ and - (up to 80 characters)."
  }

  validation {
    condition = alltrue([
      for r in values(var.firewall_rules) :
      can(cidrhost("${r.start_ip_address}/32", 0)) && can(cidrhost("${r.end_ip_address}/32", 0))
    ])
    error_message = "start_ip_address and end_ip_address must be single IPv4 addresses (no /prefix)."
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
