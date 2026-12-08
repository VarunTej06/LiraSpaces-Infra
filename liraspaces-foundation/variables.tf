variable "subscription_id" {
  description = "Azure subscription id (a GUID, not a secret) for the provider. Its value is set in the env tfvars file."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.subscription_id))
    error_message = "subscription_id must be a GUID such as 00000000-0000-0000-0000-000000000000."
  }
}

variable "environment" {
  description = "Environment this run builds: dev or prod. Must match the -var-file and the backend container."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be one of: dev, prod."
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

variable "address_space" {
  description = "VNet address space: dev 10.10.0.0/16, prod 10.30.0.0/16 (10.0.0.0/16 is reserved for a hub)."
  type        = list(string)

  validation {
    condition     = length(var.address_space) > 0 && alltrue([for c in var.address_space : can(cidrhost(c, 0))])
    error_message = "address_space must be a non-empty list of valid CIDR blocks."
  }
}

variable "subnets" {
  description = "Subnets keyed by role (pe, cae, vm, agents, agw, aci, app, func, aks). Same shape as the virtual-network module's subnets variable."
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
}

variable "special_subnets" {
  description = <<-EOT
    Subnets whose NAME Azure fixes, keyed by that exact name (the subnets variable builds names as snet-lira-<key>-<env>-cin, so these cannot go there).
    Allowed keys: AzureFirewallSubnet, AzureFirewallManagementSubnet, AzureBastionSubnet, GatewaySubnet, RouteServerSubnet.
    address_prefix: a CIDR inside the VNet; the smallest size Azure allows is /26 for AzureFirewallSubnet, AzureFirewallManagementSubnet and AzureBastionSubnet, and /27 for GatewaySubnet and RouteServerSubnet.
    No delegation and no NSG is attached to these subnets. An empty map creates none.
  EOT
  type = map(object({
    address_prefix = string
  }))

  validation {
    condition     = alltrue([for k in keys(var.special_subnets) : contains(["AzureFirewallSubnet", "AzureFirewallManagementSubnet", "AzureBastionSubnet", "GatewaySubnet", "RouteServerSubnet"], k)])
    error_message = "special_subnets keys must be one of: AzureFirewallSubnet, AzureFirewallManagementSubnet, AzureBastionSubnet, GatewaySubnet, RouteServerSubnet."
  }

  validation {
    condition     = alltrue([for s in values(var.special_subnets) : can(cidrhost(s.address_prefix, 0))])
    error_message = "Every special subnet address_prefix must be a valid CIDR block such as 10.10.1.0/26."
  }

  validation {
    condition = alltrue([
      for k, s in var.special_subnets :
      tonumber(split("/", s.address_prefix)[1]) <= (contains(["GatewaySubnet", "RouteServerSubnet"], k) ? 27 : 26)
    ])
    error_message = "AzureFirewallSubnet, AzureFirewallManagementSubnet and AzureBastionSubnet must be /26 or larger; GatewaySubnet and RouteServerSubnet /27 or larger."
  }
}

variable "network_security_groups" {
  description = "NSGs keyed by subnet key (pe, cae, vm, agents, agw, aci, app, func, aks), each with an optional map of rules. Same shape as the network-security-group module's variable. An empty rules map keeps Azure's default rules."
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
}

variable "tags" {
  description = "Base tags: Application, Owner, CostCenter, CostCenterEnvironment, ManagedBy, Repository, Purpose, BusinessContact, SupportContact, Criticality. Environment and TerraformRoot are added in locals."
  type        = map(string)

  validation {
    condition     = alltrue([for k in ["Application", "Owner", "CostCenter", "CostCenterEnvironment", "ManagedBy", "Repository", "Purpose", "BusinessContact", "SupportContact", "Criticality"] : contains(keys(var.tags), k)])
    error_message = "tags must contain Application, Owner, CostCenter, CostCenterEnvironment, ManagedBy, Repository, Purpose, BusinessContact, SupportContact and Criticality."
  }

  validation {
    condition     = !anytrue([for v in values(var.tags) : strcontains(v, "@")])
    error_message = "Tag values must not contain '@': the repository is public, so no emails."
  }
}

variable "resource_group_lock_enabled" {
  description = "true puts a CanNotDelete lock on the resource group this root creates. Keep false while testing (a lock blocks destroy); set the value in the env tfvars file."
  type        = bool
  default     = false
}
