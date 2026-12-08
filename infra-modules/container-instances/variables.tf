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
  description = "Environment the container group belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "role" {
  description = "Short word for what the container group does, e.g. 'web' or 'jobs'. Gives the <role> part of every name."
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
  description = "Name of the existing resource group to create the container group in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Network ----------

variable "ip_address_type" {
  description = "Private (default): a private address in subnet_id, no internet address. Public: TEST ONLY, an address reachable from the internet; never in prod. None: no address at all (the containers only run, for a test of a job). Until the later rework Public and None let friends test from a laptop without the foundation subnets."
  type        = string
  default     = "Private"

  validation {
    condition     = contains(["Private", "Public", "None"], var.ip_address_type)
    error_message = "ip_address_type must be Private, Public or None."
  }
}

variable "subnet_id" {
  description = "Subnet for the group (snet-lira-aci-<env>-cin). It must be delegated to Microsoft.ContainerInstance/containerGroups and used by nothing else. Required when ip_address_type is Private; must stay null (default) for Public and None."
  type        = string
  default     = null

  validation {
    condition     = var.subnet_id == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.subnet_id))
    error_message = "subnet_id must be a full subnet resource id."
  }
}

# ---------- Containers ----------

variable "os_type" {
  description = "Linux (default) or Windows."
  type        = string
  default     = "Linux"

  validation {
    condition     = contains(["Linux", "Windows"], var.os_type)
    error_message = "os_type must be Linux or Windows."
  }
}

variable "restart_policy" {
  description = "Always keeps a service running; OnFailure restarts only a failed container; Never runs once."
  type        = string
  default     = "OnFailure"

  validation {
    condition     = contains(["Always", "OnFailure", "Never"], var.restart_policy)
    error_message = "restart_policy must be Always, OnFailure or Never."
  }
}

variable "containers" {
  description = <<-EOT
    The containers in the group, keyed by name (lowercase letters, digits and hyphens).
    image: full image name, e.g. acrliradevcin.azurecr.io/web:1.0.
    cpu: cores (0.1 to 4); memory: GB (0.1 to 16). ports: TCP ports the container listens on.
    environment_variables: plain settings only. Secrets go in secure_environment_variables.
    commands: overrides the image's start command.
  EOT
  type = map(object({
    image                 = string
    cpu                   = optional(number, 1)
    memory                = optional(number, 1.5)
    ports                 = optional(list(number), [])
    environment_variables = optional(map(string), {})
    commands              = optional(list(string))
  }))

  validation {
    condition     = length(var.containers) >= 1
    error_message = "At least one container is needed."
  }

  validation {
    condition     = alltrue([for name in keys(var.containers) : can(regex("^[a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?$", name))])
    error_message = "Container names must be lowercase letters, digits and hyphens, starting and ending with a letter or digit."
  }

  validation {
    condition     = alltrue([for c in values(var.containers) : c.cpu >= 0.1 && c.cpu <= 4 && c.memory >= 0.1 && c.memory <= 16])
    error_message = "cpu must be 0.1 to 4 and memory 0.1 to 16 for every container."
  }

  validation {
    condition     = alltrue(flatten([for c in values(var.containers) : [for p in c.ports : p >= 1 && p <= 65535]]))
    error_message = "Every port must be from 1 to 65535."
  }
}

variable "secure_environment_variables" {
  description = "Secret settings, keyed by container name, then by variable name. Set with TF_VAR_secure_environment_variables; never write values in a tfvars file."
  type        = map(map(string))
  default     = {}
  sensitive   = true
}

# ---------- Identity and image registry ----------

variable "identity_ids" {
  description = "Ids of user-assigned managed identities for the group (made by the identity module). Needed to pull images from a registry without a password."
  type        = list(string)
  default     = []
}

variable "image_registry_identities" {
  description = "Registry server to the id of the identity that pulls from it, e.g. { \"acrliradevcin.azurecr.io\" = <id> }. The identity must be in identity_ids and have the AcrPull role. Empty for public images."
  type        = map(string)
  default     = {}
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
