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
  description = "Environment the network belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "role" {
  description = "Optional role word before the environment in the VNet name. Leave empty for vnet-lira-<env>-<region>."
  type        = string
  default     = ""

  validation {
    condition     = can(regex("^[a-z0-9]{0,12}$", var.role))
    error_message = "role must be empty or up to 12 lowercase letters and digits (no hyphens)."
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
  description = "Name of the existing resource group to create the VNet in (passed in by the caller; the module never looks it up)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Network ----------

variable "address_space" {
  description = "Address space of the VNet, a list of CIDR blocks. Dev 10.10.0.0/16, prod 10.30.0.0/16 (10.0.0.0/16 is reserved for a hub)."
  type        = list(string)

  validation {
    condition     = length(var.address_space) > 0 && alltrue([for c in var.address_space : can(cidrhost(c, 0))])
    error_message = "address_space must be a non-empty list of valid CIDR blocks, e.g. [\"10.10.0.0/16\"]."
  }
}

variable "subnets" {
  description = <<-EOT
    Subnets to create, keyed by a short role such as "pe", "cae", "vm", "agents".
    The subnet name becomes snet-lira-<key>-<env>-<region>.
    - address_prefix: CIDR inside address_space (Azure minimum size is /29).
    - delegation: optional; service_name e.g. "Microsoft.App/environments" with its actions.
    - service_endpoints: optional list, e.g. ["Microsoft.Storage"].
    - default_outbound_access_enabled: true (default) lets the subnet use Azure's implicit public outbound IP; false makes it a private subnet (it then needs a NAT gateway or firewall for internet access).
    - private_endpoint_network_policies: whether NSG rules and route tables apply to private endpoints in the subnet: "Disabled" (default), "Enabled", "NetworkSecurityGroupEnabled" or "RouteTableEnabled".
  EOT
  type = map(object({
    address_prefix = string
    delegation = optional(object({
      service_name = string
      actions      = optional(list(string), [])
    }))
    service_endpoints                 = optional(list(string), [])
    private_endpoint_network_policies = optional(string, "Disabled")
    default_outbound_access_enabled   = optional(bool, true)
  }))

  validation {
    condition     = alltrue([for k in keys(var.subnets) : can(regex("^[a-z0-9]{1,12}$", k))])
    error_message = "Subnet keys must be 1 to 12 lowercase letters or digits (no hyphens), e.g. pe, cae, vm, agents."
  }

  validation {
    condition     = alltrue([for s in values(var.subnets) : can(cidrhost(s.address_prefix, 0))])
    error_message = "Every subnet address_prefix must be a valid CIDR block."
  }

  validation {
    condition     = alltrue([for s in values(var.subnets) : tonumber(split("/", s.address_prefix)[1]) <= 29])
    error_message = "A subnet must be /29 or larger: Azure does not allow smaller subnets."
  }

  validation {
    condition     = alltrue([for s in values(var.subnets) : contains(["Disabled", "Enabled", "NetworkSecurityGroupEnabled", "RouteTableEnabled"], s.private_endpoint_network_policies)])
    error_message = "private_endpoint_network_policies must be Disabled, Enabled, NetworkSecurityGroupEnabled or RouteTableEnabled."
  }
}

variable "network_security_group_ids" {
  description = "NSG ids to attach, keyed by SUBNET key (pe, cae, vm, agents ...), usually the output of the network-security-group module. A subnet with no entry gets no NSG. Keys must be subnet keys."
  type        = map(string)
  default     = {}

  validation {
    condition     = alltrue([for k in keys(var.network_security_group_ids) : contains(keys(var.subnets), k)])
    error_message = "Every key of network_security_group_ids must be a subnet key defined in subnets."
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
