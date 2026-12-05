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
  description = "Environment the endpoint belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "role" {
  description = "Short word for what the endpoint reaches, e.g. 'kv', 'blob', 'psql', 'acr'. Gives pep-lira-<role>-<env>-<region>."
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
  description = "Name of the existing resource group to create the endpoint in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- What to connect ----------

variable "subnet_id" {
  description = "Id of the subnet to place the endpoint in (the 'pe' subnet from liraspaces-foundation)."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.subnet_id))
    error_message = "subnet_id must be a full subnet resource id."
  }
}

variable "target_resource_id" {
  description = "Resource id of the service the endpoint connects to (storage account, Key Vault, PostgreSQL server, registry)."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/.+", var.target_resource_id))
    error_message = "target_resource_id must be a full Azure resource id."
  }
}

variable "subresource_names" {
  description = "The sub-resource (group id) to reach, e.g. [\"blob\"] for storage, [\"vault\"] for Key Vault, [\"postgresqlServer\"], [\"registry\"]."
  type        = list(string)

  validation {
    condition     = length(var.subresource_names) == 1
    error_message = "Give exactly one sub-resource name per endpoint."
  }
}

variable "private_dns_zone_ids" {
  description = "Ids of the private DNS zones that should hold this endpoint's address (at least one)."
  type        = list(string)

  validation {
    condition     = alltrue([for id in var.private_dns_zone_ids : can(regex("/privateDnsZones/privatelink\\.", id))])
    error_message = "Each entry must be the id of a privatelink.* private DNS zone."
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
