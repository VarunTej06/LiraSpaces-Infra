# ---------- Naming inputs ----------

variable "environment" {
  description = "Environment the registry belongs to."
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
  description = "Name of the existing resource group to create the registry in (passed in by the caller)."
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

# ---------- Registry settings ----------

variable "sku" {
  description = "Basic, Standard or Premium (default). Only Premium supports private endpoints and switching public access off."
  type        = string
  default     = "Premium"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku)
    error_message = "sku must be one of: Basic, Standard, Premium."
  }
}

variable "public_network_access_enabled" {
  description = "Reach the registry over the internet (sign-in is still required). Off by default, which needs Premium."
  type        = bool
  default     = false
}

variable "pull_principal_ids" {
  description = "Identities that may pull images: map of fixed label (e.g. \"api\") to principal id of a managed identity or service principal. Needs the right to assign roles."
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for id in values(var.pull_principal_ids) : can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", id))])
    error_message = "Each value must be a principal (object) id GUID."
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

variable "allowed_ip_addresses" {
  description = "Public IPv4 addresses or CIDR ranges allowed to reach the registry while public access is on (Premium only). Empty (the default) sets no rule. With entries, everything else is denied. Personal values: NOT in tfvars, set TF_VAR_allowed_ip_addresses. Rules are ignored after creation, so addresses added by hand in the portal stay."
  type        = list(string)
  default     = []
  sensitive   = true

  validation {
    condition     = alltrue([for ip in var.allowed_ip_addresses : can(cidrhost(strcontains(ip, "/") ? ip : "${ip}/32", 0))])
    error_message = "Each entry must be a valid IPv4 address or CIDR block."
  }
}
