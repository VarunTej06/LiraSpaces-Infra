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

# ---------- Workflow ----------

variable "enabled" {
  description = "false creates the workflow switched off."
  type        = bool
  default     = true
}

variable "http_triggers" {
  description = <<-EOT
    HTTP request triggers (the web addresses that start the workflow), keyed by name (letters, digits, hyphens).
    schema: JSON text describing the request body, e.g. "{\"type\":\"object\",\"properties\":{}}".
    method: GET, POST, PUT, PATCH or DELETE (default POST). relative_path: optional path such as "orders/{id}".
    The callback address carries a secret key: this module never outputs it. Read it in the portal when needed.
  EOT
  type = map(object({
    schema        = string
    method        = optional(string, "POST")
    relative_path = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for name in keys(var.http_triggers) : can(regex("^[A-Za-z0-9-]{1,80}$", name))])
    error_message = "Trigger names must be 1 to 80 letters, digits or hyphens."
  }

  validation {
    condition     = alltrue([for t in values(var.http_triggers) : can(jsondecode(t.schema))])
    error_message = "Each trigger schema must be valid JSON text."
  }

  validation {
    condition     = alltrue([for t in values(var.http_triggers) : contains(["GET", "POST", "PUT", "PATCH", "DELETE"], t.method)])
    error_message = "A trigger method must be GET, POST, PUT, PATCH or DELETE."
  }
}

variable "allowed_caller_ip_address_ranges" {
  description = "Address ranges (CIDR) allowed to call the HTTP triggers. Empty (default) allows any caller that has the secret callback address; set it for anything real."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for r in var.allowed_caller_ip_address_ranges : can(cidrhost(r, 0))])
    error_message = "Every entry of allowed_caller_ip_address_ranges must be a CIDR range such as 10.10.0.0/24."
  }
}

# ---------- Identity ----------

variable "system_assigned_identity" {
  description = "true (default): the workflow gets its own managed identity, to call Azure services without a password."
  type        = bool
  default     = true
}

variable "identity_ids" {
  description = "Ids of user-assigned managed identities for the workflow (made by the identity module)."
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
