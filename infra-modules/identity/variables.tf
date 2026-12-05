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
  description = "Environment the identities belongs to."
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
  description = "Name of the existing resource group to create the identities in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Identities and their roles ----------

variable "identities" {
  description = "Short keys of the identities to create, e.g. [\"web\", \"api\"]. Each gives id-lira-<key>-<env>-<region>."
  type        = set(string)

  validation {
    condition     = length(var.identities) > 0
    error_message = "Give at least one identity key."
  }

  validation {
    condition     = alltrue([for k in var.identities : can(regex("^[a-z0-9]{1,12}$", k))])
    error_message = "Each identity key must be 1 to 12 lowercase letters or digits (no hyphens)."
  }
}

variable "role_assignments" {
  description = "Roles to give the identities. The map key is any fixed label (e.g. \"api-blob\"); identity_key is one of var.identities; scope is a resource, resource group or subscription id. Needs the right to assign roles."
  type = map(object({
    identity_key         = string
    scope                = string
    role_definition_name = string
  }))
  default = {}

  # A cross-variable check (Terraform 1.9+): every entry must point at an identity this call creates.
  # It is a validation, not a precondition, because the resource's index lookup would fail first.
  validation {
    condition     = alltrue([for a in values(var.role_assignments) : contains(var.identities, a.identity_key)])
    error_message = "Each role_assignments identity_key must be one of var.identities. Wrong entries: ${join(", ", [for label, a in var.role_assignments : label if !contains(var.identities, a.identity_key)])}."
  }

  validation {
    condition     = alltrue([for a in values(var.role_assignments) : can(regex("^/subscriptions/[^/]+", a.scope))])
    error_message = "Each scope must be a full Azure id starting with /subscriptions/."
  }

  validation {
    condition     = alltrue([for a in values(var.role_assignments) : length(trimspace(a.role_definition_name)) > 0])
    error_message = "Each role_definition_name must be a role name such as \"Key Vault Secrets User\"."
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
