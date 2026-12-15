# ---------- Naming inputs ----------

variable "environment" {
  description = "Environment the account belongs to. 'shared' is for the Terraform state account."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "role" {
  description = "What the account is for, e.g. 'attach' (ticket attachments) or 'tfstate'. Joined into the name: sa + lira + role + env + region."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9]{1,10}$", var.role))
    error_message = "role must be 1 to 10 lowercase letters and digits (storage account names allow no hyphens)."
  }
}

variable "unique_suffix" {
  description = "Optional '01', '02' placed before the region when the name is already taken in Azure."
  type        = string
  default     = ""

  validation {
    condition     = can(regex("^[0-9]{0,2}$", var.unique_suffix))
    error_message = "unique_suffix must be empty or up to two digits, e.g. 01."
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
  description = "Name of the existing resource group to create the account in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Account settings ----------

variable "account_tier" {
  description = "Standard (default, general purpose v2) or Premium (SSD, BlockBlobStorage kind: blob only, no queues or tables; needs replication_type LRS or ZRS)."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Standard", "Premium"], var.account_tier)
    error_message = "account_tier must be Standard or Premium."
  }

  validation {
    condition     = var.account_tier == "Standard" || contains(["LRS", "ZRS"], var.replication_type)
    error_message = "A Premium account supports only replication_type LRS or ZRS."
  }
}

variable "replication_type" {
  description = "Replication: LRS (cheapest, used for now), ZRS, GRS or RA-GRS."
  type        = string
  default     = "LRS"

  validation {
    condition     = contains(["LRS", "ZRS", "GRS", "RAGRS"], var.replication_type)
    error_message = "replication_type must be one of: LRS, ZRS, GRS, RAGRS."
  }
}

variable "containers" {
  description = "Names of the private blob containers to create."
  type        = set(string)
  default     = []

  validation {
    condition     = alltrue([for c in var.containers : can(regex("^[a-z0-9](?:[a-z0-9]|-[a-z0-9]){2,62}$", c))])
    error_message = "Container names must be 3 to 63 lowercase letters, digits or single hyphens, starting and ending with a letter or digit."
  }
}

variable "versioning_enabled" {
  description = "Keep old versions of blobs, so a damaged or deleted blob (e.g. a state file) can be restored."
  type        = bool
  default     = true
}

variable "soft_delete_days" {
  description = "Days a deleted blob or container is kept before it is gone for good."
  type        = number
  default     = 30

  validation {
    condition     = var.soft_delete_days >= 1 && var.soft_delete_days <= 365 && floor(var.soft_delete_days) == var.soft_delete_days
    error_message = "soft_delete_days must be a whole number from 1 to 365."
  }
}

variable "cors_allowed_origins" {
  description = "Site addresses allowed to call the blob endpoint from a browser, e.g. [\"https://lira.example.com\"]. Empty means no CORS rule. '*' is not allowed."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for o in var.cors_allowed_origins : o != "*" && can(regex("^https?://", o))])
    error_message = "Each CORS origin must start with http:// or https:// and must not be '*'."
  }
}

variable "cors_allowed_methods" {
  description = "HTTP methods the CORS rule allows (only used when cors_allowed_origins is not empty). Narrow it to what the browser needs, e.g. [\"GET\", \"HEAD\", \"PUT\"]."
  type        = list(string)
  default     = ["GET", "PUT", "HEAD", "OPTIONS"]

  validation {
    condition     = length(var.cors_allowed_methods) > 0 && alltrue([for m in var.cors_allowed_methods : contains(["DELETE", "GET", "HEAD", "MERGE", "POST", "OPTIONS", "PUT", "PATCH"], m)])
    error_message = "cors_allowed_methods must be a non-empty list of: DELETE, GET, HEAD, MERGE, POST, OPTIONS, PUT, PATCH."
  }
}

variable "cors_allowed_headers" {
  description = "Request headers the CORS rule allows (only used when cors_allowed_origins is not empty). The default [\"*\"] allows any; narrow it, e.g. [\"content-type\", \"x-ms-*\"] (a trailing * is a prefix match)."
  type        = list(string)
  default     = ["*"]
}

# ---------- Network and access ----------

variable "network_default_action" {
  description = "Firewall default action when public_network_access is Enabled: \"Deny\" (default: only the listed IPs and subnets) or \"Allow\" (any address, for browsers that upload and download with short-lived links; requests still need an Entra token or a signed link because shared keys are off and no blob is anonymous). \"Allow\" needs public_network_access = \"Enabled\". Never for prod."
  type        = string
  default     = "Deny"

  validation {
    condition     = contains(["Deny", "Allow"], var.network_default_action)
    error_message = "network_default_action must be Deny or Allow."
  }
}

variable "public_network_access" {
  description = "'Disabled' (default, secure) or 'Enabled'. When Enabled, the firewall still denies everything except the ip and subnet lists below."
  type        = string
  default     = "Disabled"

  validation {
    condition     = contains(["Enabled", "Disabled"], var.public_network_access)
    error_message = "public_network_access must be 'Enabled' or 'Disabled'."
  }
}

variable "allowed_ip_addresses" {
  description = "Public IPv4 addresses or CIDR ranges allowed through the firewall. Single addresses are fine; /31 and /32 ranges are not accepted by Azure."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for ip in var.allowed_ip_addresses : can(cidrhost(strcontains(ip, "/") ? ip : "${ip}/32", 0))])
    error_message = "Each entry must be a valid IPv4 address or CIDR block."
  }

  validation {
    condition     = alltrue([for ip in var.allowed_ip_addresses : !endswith(ip, "/31") && !endswith(ip, "/32")])
    error_message = "Azure storage firewalls do not accept /31 or /32 ranges: write a single address without a prefix."
  }
}

variable "allowed_subnet_ids" {
  description = "Subnet ids allowed through the firewall (the subnet needs the Microsoft.Storage service endpoint)."
  type        = list(string)
  default     = []
}

variable "shared_access_key_enabled" {
  description = "Allow access with account keys. Off by default: callers use Microsoft Entra ID (RBAC) only."
  type        = bool
  default     = false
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
