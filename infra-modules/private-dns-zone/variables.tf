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
  description = "Environment the zones serve. Used in the VNet link names."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "location_short" {
  description = "Short region code used in names. (DNS zones are global, so there is no location argument.)"
  type        = string
  default     = "cin"

  validation {
    condition     = var.location_short == "cin"
    error_message = "location_short must be 'cin' (Central India)."
  }
}

variable "resource_group_name" {
  description = "Name of the existing resource group to create the zones in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Zones ----------

variable "zones" {
  description = <<-EOT
    Private DNS zones to create, keyed by the zone name fixed by Azure,
    e.g. "privatelink.vaultcore.azure.net".
    - role: short word used in the link name, e.g. "vault" gives vnetlink-lira-vault-dev-cin.
    - vnet_ids: the VNets to link the zone to (a VNet can link only one zone of a given name).
  EOT
  type = map(object({
    role     = string
    vnet_ids = list(string)
  }))

  validation {
    condition     = alltrue([for name in keys(var.zones) : can(regex("^privatelink\\.[a-z0-9.-]+$", name))])
    error_message = "Zone names must start with 'privatelink.', e.g. privatelink.vaultcore.azure.net."
  }

  validation {
    condition     = alltrue([for z in values(var.zones) : can(regex("^[a-z0-9]{1,12}$", z.role))])
    error_message = "Each zone role must be 1 to 12 lowercase letters or digits (no hyphens), e.g. vault, blob, psql."
  }

  validation {
    condition     = alltrue([for z in values(var.zones) : length(z.vnet_ids) > 0])
    error_message = "Each zone needs at least one VNet id to link to."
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
