variable "subscription_id" {
  description = "Azure subscription id (a GUID, not a secret) for the provider. Its value is set in the env tfvars file."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.subscription_id))
    error_message = "subscription_id must be a GUID such as 00000000-0000-0000-0000-000000000000."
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

variable "allowed_ip_addresses" {
  description = "Public IPv4 addresses allowed through the state account firewall (the owner's laptop). No default and NOT in tfvars: set it with TF_VAR_allowed_ip_addresses so the IP is never committed."
  type        = list(string)

  validation {
    condition     = length(var.allowed_ip_addresses) > 0
    error_message = "Give at least one allowed IP address, otherwise nobody (not even Terraform) can reach the state."
  }
}

variable "tags" {
  description = "Base tags: Application, Owner, CostCenter, CostCenterEnvironment, ManagedBy, Repository, Purpose, BusinessContact, SupportContact, Criticality. Environment (shared), TerraformRoot and DataClassification are added in the root."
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

variable "environment" {
  description = "Environment name used in the resource names and the Environment tag of the state resources. Allowed: dev, prod, shared. This root uses 'shared' (one state home for every environment); the same value is used for the resource group, the storage account and the tag."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "role" {
  description = "Role word in the names: rg-lira-<role>-<environment>-<region> and salira<role><environment><region>. 1 to 12 lowercase letters or digits, no hyphens (storage account names allow none). The same value is used for the resource group and the storage account, e.g. 'tfstate'."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{1,12}$", var.role))
    error_message = "role must be 1 to 12 lowercase letters or digits (no hyphens)."
  }
}

variable "terraform_root" {
  description = "Value of the TerraformRoot tag: the folder name of this root. Allowed: lira-state-bootstrap."
  type        = string

  validation {
    condition     = var.terraform_root == "lira-state-bootstrap"
    error_message = "terraform_root must be lira-state-bootstrap (the folder of this root)."
  }
}

variable "data_classification" {
  description = "DataClassification tag of the state storage account. Allowed: Public, Internal, Confidential (DESIGN.md section 3: Confidential for storage)."
  type        = string

  validation {
    condition     = contains(["Public", "Internal", "Confidential"], var.data_classification)
    error_message = "data_classification must be one of: Public, Internal, Confidential."
  }
}

variable "resource_group_lock_enabled" {
  description = "true puts a management lock on the state resource group; false (while testing, a lock blocks destroy) puts none. Allowed: true, false. Set in the env tfvars file."
  type        = bool
}

variable "lock_level" {
  description = "Level of the lock when resource_group_lock_enabled is true. Allowed: CanNotDelete (can be changed, not deleted) or ReadOnly (nothing can change, which also blocks some normal operations)."
  type        = string

  validation {
    condition     = contains(["CanNotDelete", "ReadOnly"], var.lock_level)
    error_message = "lock_level must be CanNotDelete or ReadOnly."
  }
}

variable "state_containers" {
  description = "One private blob container per state owner: bootstrap itself plus each environment, so access can be granted per environment. 3 to 63 lowercase letters, digits or single hyphens each. Example: tfstate-bootstrap, tfstate-dev, tfstate-prod."
  type        = set(string)

  validation {
    condition     = length(var.state_containers) > 0 && alltrue([for c in var.state_containers : can(regex("^[a-z0-9](?:[a-z0-9]|-[a-z0-9]){2,62}$", c))])
    error_message = "state_containers needs at least one name; each is 3 to 63 lowercase letters, digits or single hyphens, starting and ending with a letter or digit."
  }
}

variable "replication_type" {
  description = "Replication of the state account. Allowed: LRS (one datacentre, cheapest), ZRS (three zones), GRS (second region), RAGRS (second region, readable)."
  type        = string

  validation {
    condition     = contains(["LRS", "ZRS", "GRS", "RAGRS"], var.replication_type)
    error_message = "replication_type must be one of: LRS, ZRS, GRS, RAGRS."
  }
}

variable "versioning_enabled" {
  description = "Keep old versions of blobs, so a damaged or deleted state file can be restored. Allowed: true, false. true is strongly advised for state."
  type        = bool
}

variable "soft_delete_days" {
  description = "Days a deleted blob or container is kept before it is gone for good. Allowed: a whole number from 1 to 365."
  type        = number

  validation {
    condition     = var.soft_delete_days >= 1 && var.soft_delete_days <= 365 && floor(var.soft_delete_days) == var.soft_delete_days
    error_message = "soft_delete_days must be a whole number from 1 to 365."
  }
}

variable "public_network_access" {
  description = "Public endpoint of the state account. Allowed: Enabled (the firewall still denies everything except allowed_ip_addresses; laptops and pipeline agents can reach the state) or Disabled (only private endpoints; nobody outside the VNet can reach the state)."
  type        = string

  validation {
    condition     = contains(["Enabled", "Disabled"], var.public_network_access)
    error_message = "public_network_access must be 'Enabled' or 'Disabled'."
  }
}

variable "shared_access_key_enabled" {
  description = "Allow access with the storage account keys. Allowed: false (Entra ID and roles only; advised, and required by the backend setting use_azuread_auth) or true (keys work too)."
  type        = bool
}

variable "owner_role_definition_name" {
  description = "Data-plane role given to the person running this root, so state can be read and written when shared keys are off. Allowed: 'Storage Blob Data Contributor' (read and write blobs) or 'Storage Blob Data Owner' (also manages access control on blobs)."
  type        = string

  validation {
    condition     = contains(["Storage Blob Data Contributor", "Storage Blob Data Owner"], var.owner_role_definition_name)
    error_message = "owner_role_definition_name must be 'Storage Blob Data Contributor' or 'Storage Blob Data Owner'."
  }
}
