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
  description = "Environment the alerts belongs to."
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
  description = "Name of the existing resource group for the alerts (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Who is told ----------

variable "email_receivers" {
  description = "Email receivers as name => address. Never put this in a tfvars file (the repository is public): set TF_VAR_email_receivers in the shell."
  type        = map(string)
  sensitive   = true

  validation {
    condition     = length(var.email_receivers) > 0
    error_message = "email_receivers needs at least one entry, otherwise nobody is told about an alert."
  }

  validation {
    condition     = alltrue([for address in values(var.email_receivers) : can(regex("^[^@ ]+@[^@ ]+\\.[^@ ]+$", address))])
    error_message = "Every value in email_receivers must be an email address."
  }

  validation {
    condition     = alltrue([for name in keys(var.email_receivers) : can(regex("^[A-Za-z0-9][A-Za-z0-9 _-]{0,63}$", name))])
    error_message = "Receiver names (the keys) are shown in plans: use 1 to 64 letters, digits, spaces, '_' or '-', not an email address."
  }
}

# ---------- Metric alerts ----------

variable "metric_alerts" {
  description = <<-EOT
    Metric alerts keyed by a short word; the name becomes alert-lira-<key>-<env>-<region>.
    scope_resource_id : the one resource to watch.
    metric_namespace, metric_name, aggregation, operator, threshold : the condition.
    severity    : 0 (worst) to 4, default 2.
    frequency   : how often to check, default PT5M.
    window_size : how far back to look, default PT15M; not shorter than frequency.
    dimensions  : optional filters, dimension name => accepted values.
  EOT
  type = map(object({
    scope_resource_id = string
    metric_namespace  = string
    metric_name       = string
    aggregation       = string
    operator          = string
    threshold         = number
    description       = optional(string)
    severity          = optional(number, 2)
    frequency         = optional(string, "PT5M")
    window_size       = optional(string, "PT15M")
    dimensions        = optional(map(list(string)), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.metric_alerts) : can(regex("^[a-z0-9]{1,20}$", k))])
    error_message = "Metric alert keys must be 1 to 20 lowercase letters or digits (no hyphens)."
  }

  validation {
    condition     = alltrue([for a in values(var.metric_alerts) : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/.+", a.scope_resource_id))])
    error_message = "Each metric alert scope_resource_id must be a full Azure resource id."
  }

  validation {
    condition     = alltrue([for a in values(var.metric_alerts) : contains(["Average", "Count", "Minimum", "Maximum", "Total"], a.aggregation)])
    error_message = "A metric alert aggregation must be Average, Count, Minimum, Maximum or Total."
  }

  validation {
    condition     = alltrue([for a in values(var.metric_alerts) : contains(["Equals", "GreaterThan", "GreaterThanOrEqual", "LessThan", "LessThanOrEqual"], a.operator)])
    error_message = "A metric alert operator must be Equals, GreaterThan, GreaterThanOrEqual, LessThan or LessThanOrEqual."
  }

  validation {
    condition     = alltrue([for a in values(var.metric_alerts) : contains([0, 1, 2, 3, 4], a.severity)])
    error_message = "A metric alert severity must be 0, 1, 2, 3 or 4."
  }

  validation {
    condition     = alltrue([for a in values(var.metric_alerts) : contains(["PT1M", "PT5M", "PT15M", "PT30M", "PT1H"], a.frequency)])
    error_message = "A metric alert frequency must be PT1M, PT5M, PT15M, PT30M or PT1H."
  }

  validation {
    condition     = alltrue([for a in values(var.metric_alerts) : contains(["PT1M", "PT5M", "PT15M", "PT30M", "PT1H", "PT6H", "PT12H", "P1D"], a.window_size)])
    error_message = "A metric alert window_size must be PT1M, PT5M, PT15M, PT30M, PT1H, PT6H, PT12H or P1D."
  }
}

# ---------- Log alerts (scheduled query rules) ----------

variable "log_alerts" {
  description = <<-EOT
    Log query alerts keyed by a short word; the name becomes alert-lira-<key>-<env>-<region>.
    scope_resource_id       : a Log Analytics workspace (tables such as AppRequests) or Application Insights (tables such as requests).
    query                   : the KQL query.
    operator, threshold     : the condition on the result.
    time_aggregation_method : "Count" (default) counts the returned rows; Average, Maximum, Minimum or Total need metric_measure_column.
    severity                : 0 (worst) to 4, default 2.
    evaluation_frequency    : how often the query runs, default PT5M.
    window_duration         : how far back each run looks, default PT15M.
    evaluation_periods, minimum_failing_periods : fire after N of the last M windows, default 1 of 1.
    skip_query_validation   : true lets Azure accept a query it cannot check yet.
  EOT
  type = map(object({
    scope_resource_id       = string
    query                   = string
    operator                = string
    threshold               = number
    description             = optional(string)
    severity                = optional(number, 2)
    time_aggregation_method = optional(string, "Count")
    metric_measure_column   = optional(string)
    evaluation_frequency    = optional(string, "PT5M")
    window_duration         = optional(string, "PT15M")
    evaluation_periods      = optional(number, 1)
    minimum_failing_periods = optional(number, 1)
    skip_query_validation   = optional(bool, false)
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.log_alerts) : can(regex("^[a-z0-9]{1,20}$", k))])
    error_message = "Log alert keys must be 1 to 20 lowercase letters or digits (no hyphens)."
  }

  validation {
    condition = alltrue([
      for a in values(var.log_alerts) :
      can(regex("(?i)^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/(Microsoft\\.OperationalInsights/workspaces|Microsoft\\.Insights/components)/[^/]+$", a.scope_resource_id))
    ])
    error_message = "Each log alert scope_resource_id must be a Log Analytics workspace or Application Insights resource id."
  }

  validation {
    condition     = alltrue([for a in values(var.log_alerts) : contains(["Equal", "GreaterThan", "GreaterThanOrEqual", "LessThan", "LessThanOrEqual"], a.operator)])
    error_message = "A log alert operator must be Equal, GreaterThan, GreaterThanOrEqual, LessThan or LessThanOrEqual."
  }

  validation {
    condition     = alltrue([for a in values(var.log_alerts) : contains(["Average", "Count", "Maximum", "Minimum", "Total"], a.time_aggregation_method)])
    error_message = "A log alert time_aggregation_method must be Average, Count, Maximum, Minimum or Total."
  }

  validation {
    condition     = alltrue([for a in values(var.log_alerts) : contains([0, 1, 2, 3, 4], a.severity)])
    error_message = "A log alert severity must be 0, 1, 2, 3 or 4."
  }

  validation {
    condition     = alltrue([for a in values(var.log_alerts) : contains(["PT1M", "PT5M", "PT10M", "PT15M", "PT30M", "PT45M", "PT1H"], a.evaluation_frequency)])
    error_message = "A log alert evaluation_frequency must be PT1M, PT5M, PT10M, PT15M, PT30M, PT45M or PT1H."
  }

  validation {
    condition     = alltrue([for a in values(var.log_alerts) : contains(["PT5M", "PT10M", "PT15M", "PT30M", "PT45M", "PT1H", "PT2H", "PT3H", "PT6H", "P1D"], a.window_duration)])
    error_message = "A log alert window_duration must be PT5M, PT10M, PT15M, PT30M, PT45M, PT1H, PT2H, PT3H, PT6H or P1D."
  }

  validation {
    condition = alltrue([
      for a in values(var.log_alerts) :
      contains([1, 2, 3, 4, 5, 6], a.evaluation_periods) && contains([1, 2, 3, 4, 5, 6], a.minimum_failing_periods) && a.minimum_failing_periods <= a.evaluation_periods
    ])
    error_message = "evaluation_periods and minimum_failing_periods must be 1 to 6, and minimum_failing_periods cannot exceed evaluation_periods."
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
