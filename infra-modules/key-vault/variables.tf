# ---------- Naming inputs ----------

variable "environment" {
  description = "Environment the vault belongs to."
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
  description = "Name of the existing resource group to create the vault in (passed in by the caller)."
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

# ---------- Vault settings ----------

variable "tenant_id" {
  description = "Microsoft Entra tenant id (a GUID, not a secret). A root passes data.azurerm_client_config.current.tenant_id."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.tenant_id))
    error_message = "tenant_id must be a GUID such as 00000000-0000-0000-0000-000000000000."
  }
}

variable "sku_name" {
  description = "'standard' (default) or 'premium' (adds hardware-protected keys)."
  type        = string
  default     = "standard"

  validation {
    condition     = contains(["standard", "premium"], var.sku_name)
    error_message = "sku_name must be 'standard' or 'premium'."
  }
}

variable "purge_protection_enabled" {
  description = "Block permanent deletion until the soft delete period ends. On by default and required in prod. Cannot be turned off once on."
  type        = bool
  default     = true
}

variable "soft_delete_retention_days" {
  description = "Days a deleted vault or secret stays recoverable (7 to 90). Cannot be changed after the vault is created."
  type        = number
  default     = 90

  validation {
    condition     = var.soft_delete_retention_days >= 7 && var.soft_delete_retention_days <= 90 && floor(var.soft_delete_retention_days) == var.soft_delete_retention_days
    error_message = "soft_delete_retention_days must be a whole number from 7 to 90."
  }
}

# ---------- Network and access ----------

variable "public_network_access_enabled" {
  description = "Reach the vault over the internet (through the firewall). Off by default; turn on only for testing or until private endpoints exist."
  type        = bool
  default     = false
}

variable "network_default_action" {
  description = "Firewall default action while public access is on: \"Deny\" (default: only allowed_ip_addresses and trusted Azure services) or \"Allow\" (any address; every request still needs an Entra token and a role). \"Allow\" is used as recorded in DESIGN.md section 10 and needs public_network_access_enabled = true."
  type        = string
  default     = "Deny"

  validation {
    condition     = contains(["Deny", "Allow"], var.network_default_action)
    error_message = "network_default_action must be Deny or Allow."
  }
}

variable "allowed_ip_addresses" {
  description = "Public IPv4 addresses or CIDR ranges allowed through the firewall while public access is on. Personal values: NOT in tfvars, set TF_VAR_allowed_ip_addresses."
  type        = list(string)
  default     = []
  sensitive   = true

  validation {
    condition     = alltrue([for ip in var.allowed_ip_addresses : can(cidrhost(strcontains(ip, "/") ? ip : "${ip}/32", 0))])
    error_message = "Each entry must be a valid IPv4 address or CIDR block."
  }
}

variable "role_assignments" {
  description = "Roles on this vault. The map key is any fixed label; principal_id is the object id of a user, group or identity; principal_type is optional (User, Group, ServicePrincipal)."
  type = map(object({
    principal_id         = string
    role_definition_name = string
    principal_type       = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for a in values(var.role_assignments) : can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", a.principal_id))])
    error_message = "Each principal_id must be an object id (GUID), not a name or email."
  }

  validation {
    condition     = alltrue([for a in values(var.role_assignments) : startswith(a.role_definition_name, "Key Vault ")])
    error_message = "Each role_definition_name must be a Key Vault role, e.g. \"Key Vault Secrets User\"."
  }

  validation {
    condition     = alltrue([for a in values(var.role_assignments) : a.principal_type == null ? true : contains(["User", "Group", "ServicePrincipal"], a.principal_type)])
    error_message = "principal_type, when given, must be User, Group or ServicePrincipal."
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
