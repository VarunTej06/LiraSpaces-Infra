# ---------- Naming inputs ----------

variable "environment" {
  description = "Environment the Automation account belongs to."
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
  description = "Name of the existing resource group for the Automation account (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

variable "role" {
  description = "Role word in the account name: aa-lira-<role>-<env>-cin."
  type        = string
  default     = "ops"

  validation {
    condition     = can(regex("^[a-z0-9]{1,12}$", var.role))
    error_message = "role must be 1 to 12 lowercase letters or digits (no hyphens)."
  }
}

# ---------- Network ----------

variable "public_network_access_enabled" {
  description = "false (default): the account is reachable only through a private endpoint, so webhooks and the portal's job views from the internet are refused; schedules and jobs still run. true: for module testing only, never in prod (DESIGN.md rule 27)."
  type        = bool
  default     = false
}

# ---------- Runbooks, schedules, job schedules, roles ----------

variable "runbooks" {
  description = <<-EOT
    Runbooks keyed by a short word; the name becomes rb-lira-<key>-<env>-cin.
    content      : the script text (the caller reads it from a file with file()).
    runbook_type : default PowerShell72 (PowerShell 7.2).
    description  : optional.
  EOT
  type = map(object({
    content      = string
    runbook_type = optional(string, "PowerShell72")
    description  = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.runbooks) : can(regex("^[a-z0-9]{1,20}$", k))])
    error_message = "Runbook keys must be 1 to 20 lowercase letters or digits (no hyphens)."
  }

  validation {
    condition     = alltrue([for r in values(var.runbooks) : contains(["PowerShell72", "PowerShell", "Python3"], r.runbook_type)])
    error_message = "runbook_type must be PowerShell72, PowerShell or Python3."
  }
}

variable "schedules" {
  description = <<-EOT
    Schedules keyed by a short word; the name becomes sch-lira-<key>-<env>-cin.
    frequency   : "Day" or "Week".
    interval    : every N days or weeks, default 1.
    time        : time of day, "HH:MM" (24 hours), in the schedule's time zone.
    week_days   : required for "Week" (Monday to Sunday), not allowed for "Day".
    timezone    : "Asia/Kolkata" (default) or "UTC".
    description : optional.
    The first run is two days after the plan; later plans keep the start time Azure holds.
  EOT
  type = map(object({
    frequency   = string
    time        = string
    interval    = optional(number, 1)
    week_days   = optional(set(string), [])
    timezone    = optional(string, "Asia/Kolkata")
    description = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.schedules) : can(regex("^[a-z0-9]{1,20}$", k))])
    error_message = "Schedule keys must be 1 to 20 lowercase letters or digits (no hyphens)."
  }

  validation {
    condition     = alltrue([for s in values(var.schedules) : contains(["Day", "Week"], s.frequency)])
    error_message = "A schedule frequency must be Day or Week."
  }

  validation {
    condition     = alltrue([for s in values(var.schedules) : can(regex("^([01][0-9]|2[0-3]):[0-5][0-9]$", s.time))])
    error_message = "A schedule time must be HH:MM in 24-hour form, for example 09:00 or 21:30."
  }

  validation {
    condition     = alltrue([for s in values(var.schedules) : s.interval >= 1 && s.interval <= 99 && floor(s.interval) == s.interval])
    error_message = "A schedule interval must be a whole number from 1 to 99."
  }

  validation {
    condition     = alltrue([for s in values(var.schedules) : contains(["Asia/Kolkata", "UTC"], s.timezone)])
    error_message = "A schedule timezone must be Asia/Kolkata or UTC (neither has daylight saving time)."
  }

  validation {
    condition     = alltrue([for s in values(var.schedules) : alltrue([for d in s.week_days : contains(["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"], d)])])
    error_message = "week_days may hold only Monday, Tuesday, Wednesday, Thursday, Friday, Saturday and Sunday."
  }

  validation {
    condition     = alltrue([for s in values(var.schedules) : s.frequency == "Week" ? length(s.week_days) > 0 : length(s.week_days) == 0])
    error_message = "A Week schedule needs week_days; a Day schedule must not have them."
  }
}

variable "job_schedules" {
  description = <<-EOT
    Links a runbook to a schedule, keyed by a short word.
    runbook    : a key of var.runbooks.
    schedule   : a key of var.schedules.
    parameters : the runbook's parameters, name => value; the names must be lowercase (an Azure rule).
  EOT
  type = map(object({
    runbook    = string
    schedule   = string
    parameters = optional(map(string), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.job_schedules) : can(regex("^[a-z0-9]{1,20}$", k))])
    error_message = "Job schedule keys must be 1 to 20 lowercase letters or digits (no hyphens)."
  }

  validation {
    condition     = alltrue([for j in values(var.job_schedules) : alltrue([for p in keys(j.parameters) : p == lower(p)])])
    error_message = "Runbook parameter names must be lowercase."
  }

  validation {
    condition     = alltrue([for j in values(var.job_schedules) : contains(keys(var.runbooks), j.runbook) && contains(keys(var.schedules), j.schedule)])
    error_message = "Every job schedule must name a runbook key from var.runbooks and a schedule key from var.schedules."
  }
}

variable "role_assignments" {
  description = <<-EOT
    Roles for the account's identity, keyed by a short word.
    scope                : the resource the identity may act on (give the narrowest scope).
    role_definition_id   : the full id of a role (a custom role's role_definition_resource_id); or
    role_definition_name : the name of a built-in role. Give exactly one of the two.
  EOT
  type = map(object({
    scope                = string
    role_definition_id   = optional(string)
    role_definition_name = optional(string)
  }))
  default = {}

  validation {
    condition     = alltrue([for r in values(var.role_assignments) : (r.role_definition_id == null) != (r.role_definition_name == null)])
    error_message = "Each role assignment needs exactly one of role_definition_id and role_definition_name."
  }

  validation {
    condition     = alltrue([for r in values(var.role_assignments) : can(regex("^/subscriptions/[^/]+/", r.scope))])
    error_message = "Each role assignment scope must be a full Azure resource id."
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
