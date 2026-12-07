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
  description = "Environment the firewall belongs to."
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
  description = "Name of the existing resource group to create the firewall in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Network ----------

variable "firewall_subnet_id" {
  description = "Id of the subnet named exactly AzureFirewallSubnet (Azure requires that name; /26 or larger). Made by the foundation, never by this module."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/AzureFirewallSubnet$", var.firewall_subnet_id))
    error_message = "firewall_subnet_id must be the full id of a subnet named AzureFirewallSubnet."
  }
}

variable "management_subnet_id" {
  description = "Id of the subnet named exactly AzureFirewallManagementSubnet (/26 or larger). Required for the Basic SKU, optional for Standard and Premium (forced tunnelling). Leave null when not used."
  type        = string
  default     = null

  validation {
    condition     = var.management_subnet_id == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/AzureFirewallManagementSubnet$", var.management_subnet_id))
    error_message = "management_subnet_id must be the full id of a subnet named AzureFirewallManagementSubnet, or null."
  }
}

variable "zones" {
  description = "Availability zones for the firewall and its public IPs, e.g. [\"1\", \"2\", \"3\"]. Empty (default) means no zone is set."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for z in var.zones : contains(["1", "2", "3"], z)])
    error_message = "zones may only contain \"1\", \"2\" and \"3\"."
  }
}

# ---------- Firewall ----------

variable "sku_tier" {
  description = "Basic (cheapest, default), Standard or Premium. The policy gets the same tier."
  type        = string
  default     = "Basic"

  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku_tier)
    error_message = "sku_tier must be Basic, Standard or Premium."
  }
}

variable "threat_intelligence_mode" {
  description = "What the firewall does with traffic to or from known bad addresses: Alert (log only, default), Deny (block) or Off. Basic supports Alert only (a precondition)."
  type        = string
  default     = "Alert"

  validation {
    condition     = contains(["Alert", "Deny", "Off"], var.threat_intelligence_mode)
    error_message = "threat_intelligence_mode must be Alert, Deny or Off."
  }
}

variable "dns_proxy_enabled" {
  description = "true: the firewall answers DNS queries for the VNet. Not available on Basic (a precondition)."
  type        = bool
  default     = false
}

# ---------- Rules ----------

variable "rule_collection_groups" {
  description = <<-EOT
    Firewall rules, keyed by a short name (lowercase letters and digits). Empty means the firewall denies everything (its default).
    Each group has a priority (100 to 65000; lower is checked first) and collections:
    network_rule_collections: keyed by name; priority, action (Allow or Deny) and rules keyed by name, each with
      protocols (TCP, UDP, ICMP, Any), source_addresses, destination_addresses, destination_ports.
    application_rule_collections: keyed by name; priority, action and rules keyed by name, each with
      protocols (list of { type = Http, Https or Mssql, port }), source_addresses and destination_fqdns.
  EOT
  type = map(object({
    priority = number
    network_rule_collections = optional(map(object({
      priority = number
      action   = string
      rules = map(object({
        protocols             = list(string)
        source_addresses      = list(string)
        destination_addresses = list(string)
        destination_ports     = list(string)
      }))
    })), {})
    application_rule_collections = optional(map(object({
      priority = number
      action   = string
      rules = map(object({
        protocols = list(object({
          type = string
          port = number
        }))
        source_addresses  = list(string)
        destination_fqdns = list(string)
      }))
    })), {})
  }))
  default = {}

  validation {
    condition     = alltrue([for key in keys(var.rule_collection_groups) : can(regex("^[a-z0-9]{1,12}$", key))])
    error_message = "Rule collection group keys must be 1 to 12 lowercase letters or digits."
  }

  validation {
    condition     = alltrue([for group in values(var.rule_collection_groups) : group.priority >= 100 && group.priority <= 65000])
    error_message = "A rule collection group priority must be between 100 and 65000."
  }

  validation {
    condition     = length(distinct([for group in values(var.rule_collection_groups) : group.priority])) == length(var.rule_collection_groups)
    error_message = "Each rule collection group needs a different priority."
  }

  validation {
    condition = alltrue(flatten([
      for group in values(var.rule_collection_groups) : concat(
        [for c in values(group.network_rule_collections) : contains(["Allow", "Deny"], c.action)],
        [for c in values(group.application_rule_collections) : contains(["Allow", "Deny"], c.action)]
      )
    ]))
    error_message = "A rule collection action must be Allow or Deny."
  }

  validation {
    condition = alltrue(flatten([
      for group in values(var.rule_collection_groups) : concat(
        [for c in values(group.network_rule_collections) : c.priority >= 100 && c.priority <= 65000],
        [for c in values(group.application_rule_collections) : c.priority >= 100 && c.priority <= 65000]
      )
    ]))
    error_message = "A rule collection priority must be between 100 and 65000."
  }

  validation {
    condition = alltrue(flatten([
      for group in values(var.rule_collection_groups) : [
        for c in values(group.network_rule_collections) : [
          for r in values(c.rules) : alltrue([for p in r.protocols : contains(["TCP", "UDP", "ICMP", "Any"], p)])
        ]
      ]
    ]))
    error_message = "A network rule protocol must be TCP, UDP, ICMP or Any."
  }

  validation {
    condition = alltrue(flatten([
      for group in values(var.rule_collection_groups) : [
        for c in values(group.application_rule_collections) : [
          for r in values(c.rules) : alltrue([for p in r.protocols : contains(["Http", "Https", "Mssql"], p.type) && p.port >= 1 && p.port <= 65535])
        ]
      ]
    ]))
    error_message = "An application rule protocol needs type Http, Https or Mssql and a port from 1 to 65535."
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
