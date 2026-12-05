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
  description = "Environment the Front Door belongs to."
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
  description = "Name of the existing resource group to create the Front Door in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Front Door ----------

variable "sku_name" {
  description = "Standard_AzureFrontDoor (cheaper) or Premium_AzureFrontDoor (needed for WAF managed rule sets). Changing it replaces the profile."
  type        = string
  default     = "Standard_AzureFrontDoor"

  validation {
    condition     = contains(["Standard_AzureFrontDoor", "Premium_AzureFrontDoor"], var.sku_name)
    error_message = "sku_name must be Standard_AzureFrontDoor or Premium_AzureFrontDoor."
  }
}

# ---------- Origins (where Front Door sends the requests) ----------

variable "origins" {
  description = <<-EOT
    Back ends that serve the site, keyed by a short role (e.g. web). At least one.
    host_name: public DNS name or IP of the back end, without https:// or a path.
    origin_host_header: Host header sent to the back end; defaults to host_name (what Container Apps needs).
    priority: 1 to 5, lower is used first. weight: 1 to 1000, share of traffic among equal priorities.
  EOT
  type = map(object({
    host_name          = string
    origin_host_header = optional(string)
    priority           = optional(number, 1)
    weight             = optional(number, 500)
    enabled            = optional(bool, true)
  }))

  validation {
    condition     = length(var.origins) > 0
    error_message = "Give at least one origin."
  }

  validation {
    condition     = alltrue([for k in keys(var.origins) : can(regex("^[a-z0-9]{1,12}$", k))])
    error_message = "Origin keys must be 1 to 12 lowercase letters or digits (no hyphens), e.g. web."
  }

  validation {
    condition     = alltrue([for o in values(var.origins) : can(regex("^[A-Za-z0-9.-]+$", o.host_name))])
    error_message = "host_name must be a host name or IPv4 address only: no https://, port or path."
  }

  validation {
    condition     = alltrue([for o in values(var.origins) : o.priority >= 1 && o.priority <= 5 && o.weight >= 1 && o.weight <= 1000])
    error_message = "priority must be 1 to 5 and weight 1 to 1000."
  }
}

variable "health_probe" {
  description = "How Front Door checks that an origin is alive (always over HTTPS): path to request, HEAD or GET, and seconds between checks."
  type = object({
    path                = optional(string, "/")
    request_type        = optional(string, "HEAD")
    interval_in_seconds = optional(number, 100)
  })
  default = {}

  validation {
    condition     = startswith(var.health_probe.path, "/")
    error_message = "health_probe.path must start with '/'."
  }

  validation {
    condition     = contains(["HEAD", "GET"], var.health_probe.request_type)
    error_message = "health_probe.request_type must be HEAD or GET."
  }

  validation {
    condition     = var.health_probe.interval_in_seconds >= 1 && var.health_probe.interval_in_seconds <= 255
    error_message = "health_probe.interval_in_seconds must be 1 to 255."
  }
}

# ---------- Web Application Firewall ----------

variable "enable_waf" {
  description = "true attaches the WAF policy in waf_policy_id to the endpoint. A separate bool because the policy id may be unknown until apply."
  type        = bool
  default     = false
}

variable "waf_policy_id" {
  description = "Id of the Front Door WAF policy (waf-policy module output id). Needed when enable_waf is true; its sku_name must match."
  type        = string
  default     = null

  validation {
    condition     = var.waf_policy_id == null || can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/frontDoorWebApplicationFirewallPolicies/[^/]+$", var.waf_policy_id))
    error_message = "waf_policy_id must be a full Front Door WAF policy resource id."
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
