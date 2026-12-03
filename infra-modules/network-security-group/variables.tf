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
  description = "Environment the NSGs belong to."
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
  description = "Name of the existing resource group to create the NSGs in (passed in by the caller; the module never looks it up)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Network security groups ----------

variable "network_security_groups" {
  description = <<-EOT
    NSGs to create, keyed by a short role that matches the subnet key (pe, cae, vm, agents).
    The NSG name becomes nsg-lira-<key>-<env>-<region>.
    rules: optional map keyed by the rule name. Leave it empty to keep only Azure's default rules
    (VNet traffic allowed, load balancer allowed, Internet inbound denied, outbound allowed).
    Each rule: priority (100 to 4096, unique per direction), direction (Inbound or Outbound),
    access (Allow or Deny), protocol (Tcp, Udp, Icmp, Esp, Ah or *), ports and address prefixes
    Ports and address prefixes are always lists, so one rule can name several: source_port_ranges (default ["*"]),
    destination_port_ranges (e.g. ["80", "443", "8000-8100"]), source_address_prefixes and destination_address_prefixes
    (each a CIDR, "*", or a service tag such as VirtualNetwork or Internet). Each list needs at least one entry.
  EOT
  type = map(object({
    rules = optional(map(object({
      priority                     = number
      direction                    = string
      access                       = string
      protocol                     = string
      source_port_ranges           = optional(list(string), ["*"])
      destination_port_ranges      = list(string)
      source_address_prefixes      = list(string)
      destination_address_prefixes = list(string)
      description                  = optional(string)
    })), {})
  }))

  validation {
    condition     = alltrue([for k in keys(var.network_security_groups) : can(regex("^[a-z0-9]{1,12}$", k))])
    error_message = "NSG keys must be 1 to 12 lowercase letters or digits (no hyphens), e.g. pe, cae, vm, agents."
  }

  validation {
    condition = alltrue(flatten([
      for g in values(var.network_security_groups) : [for rule_name in keys(g.rules) : can(regex("^[A-Za-z0-9][A-Za-z0-9_.-]{0,79}$", rule_name))]
    ]))
    error_message = "Rule names must start with a letter or digit and use only letters, digits, '_', '.' and '-' (up to 80 characters)."
  }

  validation {
    condition = alltrue(flatten([
      for g in values(var.network_security_groups) : [for r in values(g.rules) : r.priority >= 100 && r.priority <= 4096]
    ]))
    error_message = "A rule priority must be between 100 and 4096."
  }

  validation {
    condition = alltrue(flatten([
      for g in values(var.network_security_groups) : [for r in values(g.rules) : contains(["Inbound", "Outbound"], r.direction)]
    ]))
    error_message = "A rule direction must be 'Inbound' or 'Outbound'."
  }

  validation {
    condition = alltrue(flatten([
      for g in values(var.network_security_groups) : [for r in values(g.rules) : contains(["Allow", "Deny"], r.access)]
    ]))
    error_message = "A rule access must be 'Allow' or 'Deny'."
  }

  validation {
    condition = alltrue(flatten([
      for g in values(var.network_security_groups) : [for r in values(g.rules) : contains(["Tcp", "Udp", "Icmp", "Esp", "Ah", "*"], r.protocol)]
    ]))
    error_message = "A rule protocol must be Tcp, Udp, Icmp, Esp, Ah or *."
  }

  validation {
    condition = alltrue(flatten([
      for g in values(var.network_security_groups) : [
        for r in values(g.rules) :
        length(r.source_port_ranges) > 0 && length(r.destination_port_ranges) > 0 && length(r.source_address_prefixes) > 0 && length(r.destination_address_prefixes) > 0
      ]
    ]))
    error_message = "Each rule needs at least one entry in source_port_ranges, destination_port_ranges, source_address_prefixes and destination_address_prefixes."
  }

  validation {
    # Two rules of one NSG and one direction may not share a priority (Azure rejects it).
    condition = alltrue(flatten([
      for g in values(var.network_security_groups) : [
        for d in ["Inbound", "Outbound"] :
        length(distinct([for r in values(g.rules) : r.priority if r.direction == d])) == length([for r in values(g.rules) : r.priority if r.direction == d])
      ]
    ]))
    error_message = "Within one NSG, two rules in the same direction cannot have the same priority."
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
