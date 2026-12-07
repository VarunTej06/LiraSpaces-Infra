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
  description = "Environment the gateway belongs to."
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
  description = "Name of the existing resource group to create the gateway in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Network ----------

variable "subnet_id" {
  description = "Id of a subnet used only by this gateway (Azure allows no other resources in it; /24 is advised). Made by the foundation, never by this module."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.subnet_id))
    error_message = "subnet_id must be a full subnet resource id."
  }
}

variable "zones" {
  description = "Availability zones for the gateway and its public IP, e.g. [\"1\", \"2\", \"3\"]. Empty (default) means no zone is set."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for z in var.zones : contains(["1", "2", "3"], z)])
    error_message = "zones may only contain \"1\", \"2\" and \"3\"."
  }
}

# ---------- Gateway ----------

variable "min_capacity" {
  description = "Fewest instances the gateway keeps running. 0 is the cheapest but the first requests after quiet times are slower."
  type        = number
  default     = 0

  validation {
    condition     = var.min_capacity >= 0 && var.min_capacity <= 125 && floor(var.min_capacity) == var.min_capacity
    error_message = "min_capacity must be a whole number from 0 to 125."
  }
}

variable "max_capacity" {
  description = "Most instances the gateway may scale out to."
  type        = number
  default     = 2

  validation {
    condition     = var.max_capacity >= 1 && var.max_capacity <= 125 && floor(var.max_capacity) == var.max_capacity
    error_message = "max_capacity must be a whole number from 1 to 125."
  }
}

variable "ssl_policy_name" {
  description = "Predefined TLS policy for the listeners. The default, AppGwSslPolicy20220101, allows TLS 1.2 and newer only."
  type        = string
  default     = "AppGwSslPolicy20220101"

  validation {
    condition     = contains(["AppGwSslPolicy20220101", "AppGwSslPolicy20220101S"], var.ssl_policy_name)
    error_message = "ssl_policy_name must be AppGwSslPolicy20220101 or AppGwSslPolicy20220101S (both TLS 1.2 or newer)."
  }
}

variable "identity_ids" {
  description = "Ids of user-assigned managed identities the gateway may use to read certificates from Key Vault (made by the identity module, with the Key Vault Secrets User role). Empty if no listener uses a Key Vault certificate."
  type        = list(string)
  default     = []
}

# ---------- WAF ----------

variable "waf_mode" {
  description = "Prevention blocks bad requests. Detection only logs them (use it to test new rules)."
  type        = string
  default     = "Prevention"

  validation {
    condition     = contains(["Prevention", "Detection"], var.waf_mode)
    error_message = "waf_mode must be Prevention or Detection."
  }
}

variable "managed_rule_sets" {
  description = "Microsoft's ready-made rule sets, keyed by type with the version as value. Default: OWASP 3.2."
  type        = map(string)
  default     = { OWASP = "3.2" }

  validation {
    condition     = length(var.managed_rule_sets) >= 1
    error_message = "managed_rule_sets needs at least one rule set."
  }

  validation {
    condition     = alltrue([for t in keys(var.managed_rule_sets) : contains(["OWASP", "Microsoft_DefaultRuleSet", "Microsoft_BotManagerRuleSet"], t)])
    error_message = "managed_rule_sets keys must be OWASP, Microsoft_DefaultRuleSet or Microsoft_BotManagerRuleSet."
  }
}

variable "custom_rules" {
  description = <<-EOT
    Your own WAF rules, keyed by the rule name (letters and digits only). Empty means none.
    priority: lower numbers are checked first; each rule needs its own number (1 to 100).
    rule_type: MatchRule, or RateLimitRule (needs rate_limit_duration and rate_limit_threshold).
    action: Allow, Block, Log or JSChallenge.
    rate_limit_duration: OneMin or FiveMins. rate_limit_threshold: requests per client address in that time.
    match_conditions: a request must match all of them. variable_name is one of RemoteAddr, RequestMethod,
    QueryString, PostArgs, RequestUri, RequestHeaders, RequestBody, RequestCookies; selector names a header,
    cookie or argument where needed.
  EOT
  type = map(object({
    priority             = number
    rule_type            = string
    action               = string
    enabled              = optional(bool, true)
    rate_limit_duration  = optional(string)
    rate_limit_threshold = optional(number)
    match_conditions = list(object({
      variable_name      = string
      selector           = optional(string)
      operator           = string
      match_values       = list(string)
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
    condition     = alltrue([for rule in values(var.custom_rules) : rule.priority >= 1 && rule.priority <= 100 && floor(rule.priority) == rule.priority])
    error_message = "A custom rule priority must be a whole number from 1 to 100."
  }

  validation {
    condition     = alltrue([for rule in values(var.custom_rules) : contains(["MatchRule", "RateLimitRule"], rule.rule_type)])
    error_message = "A custom rule rule_type must be MatchRule or RateLimitRule."
  }

  validation {
    condition     = alltrue([for rule in values(var.custom_rules) : contains(["Allow", "Block", "Log", "JSChallenge"], rule.action)])
    error_message = "A custom rule action must be Allow, Block, Log or JSChallenge."
  }

  validation {
    condition = alltrue([
      for rule in values(var.custom_rules) :
      rule.rule_type != "RateLimitRule" || (rule.rate_limit_duration != null && rule.rate_limit_threshold != null)
    ])
    error_message = "A RateLimitRule needs rate_limit_duration and rate_limit_threshold."
  }

  validation {
    condition     = alltrue([for rule in values(var.custom_rules) : rule.rate_limit_duration == null || contains(["OneMin", "FiveMins"], rule.rate_limit_duration)])
    error_message = "rate_limit_duration must be OneMin or FiveMins."
  }

  validation {
    condition = alltrue(flatten([
      for rule in values(var.custom_rules) : [
        for c in rule.match_conditions :
        contains(["RemoteAddr", "RequestMethod", "QueryString", "PostArgs", "RequestUri", "RequestHeaders", "RequestBody", "RequestCookies"], c.variable_name)
      ]
    ]))
    error_message = "variable_name must be RemoteAddr, RequestMethod, QueryString, PostArgs, RequestUri, RequestHeaders, RequestBody or RequestCookies."
  }

  validation {
    condition = alltrue(flatten([
      for rule in values(var.custom_rules) : [
        for c in rule.match_conditions :
        contains(["Any", "IPMatch", "GeoMatch", "Equal", "Contains", "LessThan", "GreaterThan", "LessThanOrEqual", "GreaterThanOrEqual", "BeginsWith", "EndsWith", "Regex"], c.operator)
      ]
    ]))
    error_message = "operator must be Any, IPMatch, GeoMatch, Equal, Contains, LessThan, GreaterThan, LessThanOrEqual, GreaterThanOrEqual, BeginsWith, EndsWith or Regex."
  }
}

# ---------- Backends, listeners, rules ----------

variable "backend_pools" {
  description = "Servers that receive the traffic, keyed by a short name (1 to 12 lowercase letters or digits). Each pool lists fqdns, ip_addresses or both."
  type = map(object({
    fqdns        = optional(list(string), [])
    ip_addresses = optional(list(string), [])
  }))

  validation {
    condition     = length(var.backend_pools) >= 1
    error_message = "At least one backend pool is needed."
  }

  validation {
    condition     = alltrue([for key in keys(var.backend_pools) : can(regex("^[a-z0-9]{1,12}$", key))])
    error_message = "Backend pool keys must be 1 to 12 lowercase letters or digits."
  }
}

variable "probes" {
  description = "Health checks, keyed by a short name. protocol Http or Https; path starts with /; interval and timeout in seconds; status_codes are the answers that count as healthy."
  type = map(object({
    protocol            = string
    path                = string
    interval            = optional(number, 30)
    timeout             = optional(number, 30)
    unhealthy_threshold = optional(number, 3)
    status_codes        = optional(list(string), ["200-399"])
  }))
  default = {}

  validation {
    condition     = alltrue([for key in keys(var.probes) : can(regex("^[a-z0-9]{1,12}$", key))])
    error_message = "Probe keys must be 1 to 12 lowercase letters or digits."
  }

  validation {
    condition     = alltrue([for p in values(var.probes) : contains(["Http", "Https"], p.protocol) && startswith(p.path, "/")])
    error_message = "A probe protocol must be Http or Https and its path must start with /."
  }
}

variable "backend_http_settings" {
  description = "How the gateway talks to the backends, keyed by a short name: port, protocol (Http or Https), request_timeout (seconds), cookie_based_affinity (Enabled or Disabled), probe_key (a key of probes, optional)."
  type = map(object({
    port                  = number
    protocol              = string
    request_timeout       = optional(number, 30)
    cookie_based_affinity = optional(string, "Disabled")
    probe_key             = optional(string)
  }))

  validation {
    condition     = length(var.backend_http_settings) >= 1
    error_message = "At least one backend_http_settings entry is needed."
  }

  validation {
    condition     = alltrue([for key in keys(var.backend_http_settings) : can(regex("^[a-z0-9]{1,12}$", key))])
    error_message = "backend_http_settings keys must be 1 to 12 lowercase letters or digits."
  }

  validation {
    condition = alltrue([
      for s in values(var.backend_http_settings) :
      s.port >= 1 && s.port <= 65535 && contains(["Http", "Https"], s.protocol) && contains(["Enabled", "Disabled"], s.cookie_based_affinity)
    ])
    error_message = "Each backend_http_settings entry needs a port from 1 to 65535, protocol Http or Https, and cookie_based_affinity Enabled or Disabled."
  }
}

variable "ssl_certificates" {
  description = "Certificates for Https listeners, keyed by a short name. key_vault_secret_id is the versionless secret id (https://<vault>.vault.azure.net/secrets/<name>); the identity in identity_ids must be able to read it."
  type = map(object({
    key_vault_secret_id = string
  }))
  default = {}

  validation {
    condition     = alltrue([for key in keys(var.ssl_certificates) : can(regex("^[a-z0-9]{1,12}$", key))])
    error_message = "ssl_certificates keys must be 1 to 12 lowercase letters or digits."
  }

  validation {
    condition     = alltrue([for c in values(var.ssl_certificates) : startswith(c.key_vault_secret_id, "https://")])
    error_message = "key_vault_secret_id must start with https://."
  }
}

variable "listeners" {
  description = "What the gateway listens for, keyed by a short name: port, protocol (Http or Https), host_names (optional list), ssl_certificate_key (a key of ssl_certificates; required for Https)."
  type = map(object({
    port                = number
    protocol            = string
    host_names          = optional(list(string), [])
    ssl_certificate_key = optional(string)
  }))

  validation {
    condition     = length(var.listeners) >= 1
    error_message = "At least one listener is needed."
  }

  validation {
    condition     = alltrue([for key in keys(var.listeners) : can(regex("^[a-z0-9]{1,12}$", key))])
    error_message = "Listener keys must be 1 to 12 lowercase letters or digits."
  }

  validation {
    condition     = alltrue([for l in values(var.listeners) : l.port >= 1 && l.port <= 65535 && contains(["Http", "Https"], l.protocol)])
    error_message = "Each listener needs a port from 1 to 65535 and protocol Http or Https."
  }
}

variable "routing_rules" {
  description = "Which listener sends to which backend, keyed by a short name: priority (1 to 20000, each different), listener_key, backend_pool_key, backend_http_settings_key."
  type = map(object({
    priority                  = number
    listener_key              = string
    backend_pool_key          = string
    backend_http_settings_key = string
  }))

  validation {
    condition     = length(var.routing_rules) >= 1
    error_message = "At least one routing rule is needed."
  }

  validation {
    condition     = alltrue([for key in keys(var.routing_rules) : can(regex("^[a-z0-9]{1,12}$", key))])
    error_message = "Routing rule keys must be 1 to 12 lowercase letters or digits."
  }

  validation {
    condition     = length(distinct([for r in values(var.routing_rules) : r.priority])) == length(var.routing_rules)
    error_message = "Each routing rule needs a different priority."
  }

  validation {
    condition     = alltrue([for r in values(var.routing_rules) : r.priority >= 1 && r.priority <= 20000 && floor(r.priority) == r.priority])
    error_message = "A routing rule priority must be a whole number from 1 to 20000."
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
