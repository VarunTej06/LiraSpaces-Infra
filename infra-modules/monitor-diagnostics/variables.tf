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
  description = "Environment the diagnostic settings belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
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

# ---------- What to send where ----------

variable "log_analytics_workspace_id" {
  description = "Resource id of the Log Analytics workspace that receives the data (log-analytics module, output id)."
  type        = string

  validation {
    condition     = can(regex("(?i)^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.OperationalInsights/workspaces/[^/]+$", var.log_analytics_workspace_id))
    error_message = "log_analytics_workspace_id must be a full Log Analytics workspace resource id."
  }
}

variable "targets" {
  description = <<-EOT
    Resources to collect from, keyed by a short word (kv, psql, acr ...). The setting is named diag-lira-<key>-<env>-<region>.
    target_resource_id  : id of the resource (for blobs: <storage account id>/blobServices/default).
    log_categories      : single log categories, e.g. ["AuditEvent"].
    log_category_groups : category groups, e.g. ["allLogs"].
    metric_categories   : metric categories, e.g. ["AllMetrics"].
    Each target needs at least one entry in one of the three lists. Category names differ per service.
  EOT
  type = map(object({
    target_resource_id  = string
    log_categories      = optional(set(string), [])
    log_category_groups = optional(set(string), [])
    metric_categories   = optional(set(string), [])
  }))

  validation {
    condition     = alltrue([for k in keys(var.targets) : can(regex("^[a-z0-9]{1,12}$", k))])
    error_message = "Target keys must be 1 to 12 lowercase letters or digits (no hyphens)."
  }

  validation {
    condition     = alltrue([for t in values(var.targets) : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/.+", t.target_resource_id))])
    error_message = "Each target_resource_id must be a full Azure resource id."
  }

  validation {
    condition     = alltrue([for t in values(var.targets) : length(t.log_categories) + length(t.log_category_groups) + length(t.metric_categories) > 0])
    error_message = "Each target needs at least one log category, log category group or metric category."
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
