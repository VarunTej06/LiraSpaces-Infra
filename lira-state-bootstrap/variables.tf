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

variable "state_containers" {
  description = "One container per state owner: bootstrap itself plus each environment, so access can be granted per environment."
  type        = set(string)
  default     = ["tfstate-bootstrap", "tfstate-dev", "tfstate-prod"]
}

variable "replication_type" {
  description = "Replication of the state account. LRS for now; consider ZRS or GRS later."
  type        = string
  default     = "LRS"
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

variable "resource_group_lock_enabled" {
  description = "true puts a CanNotDelete lock on the resource group this root creates. Keep false while testing (a lock blocks destroy); set the value in the env tfvars file."
  type        = bool
  default     = false
}
