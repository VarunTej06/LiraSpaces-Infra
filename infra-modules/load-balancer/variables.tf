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
  description = "Environment the load balancer belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "role" {
  description = "Short word for what the load balancer does, e.g. 'agent' or 'web'. Gives the <role> part of every name."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{1,12}$", var.role))
    error_message = "role must be 1 to 12 lowercase letters or digits (no hyphens)."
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
  description = "Name of the existing resource group to create the load balancer in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Frontend ----------

variable "internal" {
  description = "true (default): private load balancer with an address in subnet_id. false: public load balancer with a new public IP."
  type        = bool
  default     = true
}

variable "subnet_id" {
  description = "Subnet for the private frontend address. Required when internal is true; leave null when it is false."
  type        = string
  default     = null

  validation {
    condition     = var.subnet_id == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.subnet_id))
    error_message = "subnet_id must be a full subnet resource id."
  }
}

# ---------- Probes, rules and backends ----------

variable "probes" {
  description = <<-EOT
    Health probes, keyed by probe name. A backend that fails the probe gets no new traffic.
    protocol: Tcp (default), Http or Https. port: the port to check.
    request_path: required for Http and Https (e.g. "/ready"), not allowed for Tcp.
    interval_in_seconds (default 15) and number_of_probes (default 2).
  EOT
  type = map(object({
    protocol            = optional(string, "Tcp")
    port                = number
    request_path        = optional(string)
    interval_in_seconds = optional(number, 15)
    number_of_probes    = optional(number, 2)
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.probes) : can(regex("^[A-Za-z0-9]([A-Za-z0-9_.-]{0,78}[A-Za-z0-9_])?$", k))])
    error_message = "Probe names must use letters, digits, '_', '.' and '-' (up to 80 characters)."
  }

  validation {
    condition     = alltrue([for p in values(var.probes) : contains(["Tcp", "Http", "Https"], p.protocol)])
    error_message = "A probe protocol must be Tcp, Http or Https."
  }

  validation {
    condition     = alltrue([for p in values(var.probes) : p.port >= 1 && p.port <= 65535])
    error_message = "A probe port must be between 1 and 65535."
  }

  validation {
    condition     = alltrue([for p in values(var.probes) : (p.protocol == "Tcp") == (p.request_path == null)])
    error_message = "request_path is required for Http and Https probes and must be left out for Tcp probes."
  }

  validation {
    condition     = alltrue([for p in values(var.probes) : p.interval_in_seconds >= 5 && p.number_of_probes >= 1 && p.interval_in_seconds * p.number_of_probes >= 10])
    error_message = "interval_in_seconds must be at least 5, and interval_in_seconds x number_of_probes at least 10."
  }
}

variable "rules" {
  description = <<-EOT
    Load balancing rules, keyed by rule name: traffic to frontend_port goes to backend_port on a healthy backend.
    protocol: Tcp (default) or Udp. probe_key: a key of var.probes. idle_timeout_in_minutes: default 4.
  EOT
  type = map(object({
    protocol                = optional(string, "Tcp")
    frontend_port           = number
    backend_port            = number
    probe_key               = string
    idle_timeout_in_minutes = optional(number, 4)
  }))
  default = {}

  validation {
    condition     = alltrue([for k in keys(var.rules) : can(regex("^[A-Za-z0-9]([A-Za-z0-9_.-]{0,78}[A-Za-z0-9_])?$", k))])
    error_message = "Rule names must use letters, digits, '_', '.' and '-' (up to 80 characters)."
  }

  validation {
    condition     = alltrue([for r in values(var.rules) : contains(["Tcp", "Udp"], r.protocol)])
    error_message = "A rule protocol must be Tcp or Udp."
  }

  validation {
    condition     = alltrue([for r in values(var.rules) : r.frontend_port >= 1 && r.frontend_port <= 65534 && r.backend_port >= 1 && r.backend_port <= 65535])
    error_message = "frontend_port must be 1 to 65534 and backend_port 1 to 65535."
  }

  validation {
    condition     = alltrue([for r in values(var.rules) : r.idle_timeout_in_minutes >= 4 && r.idle_timeout_in_minutes <= 100])
    error_message = "idle_timeout_in_minutes must be between 4 and 100."
  }
}

variable "backend_network_interfaces" {
  description = "Network cards to put in the backend pool, keyed by a fixed name you choose. Use the virtual-machine outputs network_interface_id and ip_configuration_name."
  type = map(object({
    network_interface_id  = string
    ip_configuration_name = string
  }))
  default = {}

  validation {
    condition     = alltrue([for n in values(var.backend_network_interfaces) : can(regex("/providers/Microsoft.Network/networkInterfaces/[^/]+$", n.network_interface_id))])
    error_message = "Each network_interface_id must be a full network interface resource id."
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
