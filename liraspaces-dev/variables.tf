variable "subscription_id" {
  description = "Azure subscription id (a GUID, not a secret) for the provider. Its value is set in the env tfvars file."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.subscription_id))
    error_message = "subscription_id must be a GUID such as 00000000-0000-0000-0000-000000000000."
  }
}

variable "environment" {
  description = "Environment of this folder. Always dev here."
  type        = string
  default     = "dev"

  validation {
    condition     = var.environment == "dev"
    error_message = "This folder is for dev only. Prod has its own folder."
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

variable "cors_allowed_origins" {
  description = "Site addresses allowed to call the attachments storage from a browser, e.g. [\"https://dev.example.com\"]. Empty means no CORS rule."
  type        = list(string)
  default     = []
}

variable "attachments_public_network_access" {
  description = "'Disabled' (default) or 'Enabled' for the attachments storage account. Enabled still denies everything except the allowed IPs."
  type        = string
  default     = "Disabled"

  validation {
    condition     = contains(["Enabled", "Disabled"], var.attachments_public_network_access)
    error_message = "attachments_public_network_access must be 'Enabled' or 'Disabled'."
  }
}

variable "allowed_ip_addresses" {
  description = "Public IPs allowed through the attachments storage firewall when public access is Enabled. Not in tfvars: set TF_VAR_allowed_ip_addresses so an IP is never committed."
  type        = list(string)
  default     = []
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
