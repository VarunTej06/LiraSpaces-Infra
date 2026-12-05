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
  description = "Environment the WAF policy belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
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
  description = "Name of the existing resource group to create the WAF policy in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- WAF policy ----------

variable "sku_name" {
  description = "Standard_AzureFrontDoor (custom rules only) or Premium_AzureFrontDoor (also managed rule sets). Must match the sku_name of the Front Door that uses the policy."
  type        = string
  default     = "Standard_AzureFrontDoor"

  validation {
    condition     = contains(["Standard_AzureFrontDoor", "Premium_AzureFrontDoor"], var.sku_name)
    error_message = "sku_name must be Standard_AzureFrontDoor or Premium_AzureFrontDoor."
  }
}

variable "mode" {
  description = "Prevention applies the rule actions (blocks requests). Detection only logs what would have matched."
  type        = string
  default     = "Prevention"

  validation {
    condition     = contains(["Prevention", "Detection"], var.mode)
    error_message = "mode must be Prevention or Detection."
  }
}

variable "custom_rules" {
  description = <<-EOT
    Your own rules, keyed by the rule name (letters and digits only). Empty means no custom rules.
    priority: lower numbers are checked first; each rule needs its own number.
    type: MatchRule (act on every matching request) or RateLimitRule (act only above the threshold).
    action: Allow, Block or Log.
    rate_limit_threshold / rate_limit_duration_in_minutes: used by RateLimitRule only. The threshold is the
    number of requests one client IP may send in the duration (1 or 5 minutes).
    match_conditions: 1 to 10; a request must match all of them. match_values are the values compared
    with match_variable using operator. selector names the header, cookie, query or post argument.
  EOT
  type = map(object({
    priority                       = number
    type                           = string
    action                         = string
    enabled                        = optional(bool, true)
    rate_limit_threshold           = optional(number, 100)
    rate_limit_duration_in_minutes = optional(number, 1)
    match_conditions = list(object({
      match_variable     = string
      operator           = string
      match_values       = list(string)
      selector           = optional(string)
      negation_condition = optional(bool, false)
      transforms         = optional(list(string), [])
    }))
  }))
  default = {}

  validation {
    condition     = alltrue([for name in keys(var.custom_rules) : can(regex("^[A-Za-z][A-Za-z0-9]{0,127}$", name))])
    error_message = "Custom rule names must start with a letter and contain only letters and digits (up to 128 characters)."
  }

  validation {
    condition     = length(distinct([for rule in values(var.custom_rules) : rule.priority])) == length(var.custom_rules)
    error_message = "Each custom rule needs a different priority."
  }

  validation {
    condition     = alltrue([for rule in values(var.custom_rules) : rule.priority >= 1 && floor(rule.priority) == rule.priority])
    error_message = "A custom rule priority must be a whole number, 1 or higher."
  }

  validation {
    condition     = alltrue([for rule in values(var.custom_rules) : contains(["MatchRule", "RateLimitRule"], rule.type)])
    error_message = "A custom rule type must be MatchRule or RateLimitRule."
  }

  validation {
    condition     = alltrue([for rule in values(var.custom_rules) : contains(["Allow", "Block", "Log"], rule.action)])
    error_message = "A custom rule action must be Allow, Block or Log."
  }

  validation {
    condition     = alltrue([for rule in values(var.custom_rules) : rule.rate_limit_threshold >= 1 && contains([1, 5], rule.rate_limit_duration_in_minutes)])
    error_message = "rate_limit_threshold must be 1 or higher and rate_limit_duration_in_minutes must be 1 or 5."
  }

  validation {
    condition     = alltrue([for rule in values(var.custom_rules) : length(rule.match_conditions) >= 1 && length(rule.match_conditions) <= 10])
    error_message = "Each custom rule needs 1 to 10 match_conditions."
  }

  validation {
    condition = alltrue(flatten([
      for rule in values(var.custom_rules) : [
        for c in rule.match_conditions :
        contains(["Cookies", "PostArgs", "QueryString", "RemoteAddr", "RequestBody", "RequestHeader", "RequestMethod", "RequestUri", "SocketAddr"], c.match_variable)
      ]
    ]))
    error_message = "match_variable must be Cookies, PostArgs, QueryString, RemoteAddr, RequestBody, RequestHeader, RequestMethod, RequestUri or SocketAddr."
  }

  validation {
    condition = alltrue(flatten([
      for rule in values(var.custom_rules) : [
        for c in rule.match_conditions :
        contains(["Any", "BeginsWith", "Contains", "EndsWith", "Equal", "GeoMatch", "GreaterThan", "GreaterThanOrEqual", "IPMatch", "LessThan", "LessThanOrEqual", "RegEx"], c.operator)
      ]
    ]))
    error_message = "operator must be Any, BeginsWith, Contains, EndsWith, Equal, GeoMatch, GreaterThan, GreaterThanOrEqual, IPMatch, LessThan, LessThanOrEqual or RegEx."
  }

  validation {
    condition = alltrue(flatten([
      for rule in values(var.custom_rules) : [
        for c in rule.match_conditions :
        length(c.transforms) <= 5 && alltrue([for t in c.transforms : contains(["Lowercase", "RemoveNulls", "Trim", "Uppercase", "URLDecode", "URLEncode"], t)])
      ]
    ]))
    error_message = "transforms: at most 5, each one of Lowercase, RemoveNulls, Trim, Uppercase, URLDecode or URLEncode."
  }
}

variable "managed_rules" {
  description = "Microsoft's ready-made rule sets, keyed by the rule set type, e.g. { Microsoft_DefaultRuleSet = { version = \"2.1\" } }. Premium_AzureFrontDoor only (a precondition)."
  type = map(object({
    version = string
    action  = optional(string, "Block")
  }))
  default = {}

  validation {
    condition     = alltrue([for t in keys(var.managed_rules) : contains(["DefaultRuleSet", "Microsoft_DefaultRuleSet", "BotProtection", "Microsoft_BotManagerRuleSet"], t)])
    error_message = "managed_rules keys must be DefaultRuleSet, Microsoft_DefaultRuleSet, BotProtection or Microsoft_BotManagerRuleSet."
  }

  validation {
    condition     = alltrue([for rule_set in values(var.managed_rules) : contains(["Allow", "Block", "Log"], rule_set.action)])
    error_message = "A managed rule set action must be Allow, Block or Log."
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
