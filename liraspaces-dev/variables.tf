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

variable "bootstrap_public_access" {
  description = "false (default): Key Vault and the two storage accounts are private. true: they accept the allowed_ip_addresses only. Needed while the owner applies from a laptop (Terraform writes secrets, queues and containers over the data plane); set it back to false once a run from inside the VNet (the VM) takes over."
  type        = bool
  default     = false
}

variable "allowed_ip_addresses" {
  description = "Public IPs allowed through the firewalls of Key Vault and the storage accounts when bootstrap_public_access is true. Not in tfvars: set TF_VAR_allowed_ip_addresses so an IP is never committed."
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

# ---------- Attachment malware-scan pipeline (ADR-0016) ----------

variable "create_scan_subscription" {
  description = "Create the Event Grid event subscription. Keep false on the first apply, so the topic identity gets its two roles first; set true and apply again."
  type        = bool
  default     = false
}

variable "malware_scanning_cap_gb_per_month" {
  description = "Most GB Defender for Storage scans a month on the attachments account (limits the per-GB cost). -1 means no limit."
  type        = number
  default     = 100

  validation {
    condition     = var.malware_scanning_cap_gb_per_month == -1 || (var.malware_scanning_cap_gb_per_month >= 1 && floor(var.malware_scanning_cap_gb_per_month) == var.malware_scanning_cap_gb_per_month)
    error_message = "malware_scanning_cap_gb_per_month must be a whole number of at least 1, or -1 for unlimited."
  }
}

variable "api_base_url" {
  description = "Public https address of the Lira API the scan Function calls (no trailing slash). The owner sets the real address."
  type        = string

  validation {
    condition     = can(regex("^https://[^/ ]+$", var.api_base_url))
    error_message = "api_base_url must start with https:// and have no path or trailing slash, e.g. https://api.example.invalid."
  }
}

variable "scan_api_audience" {
  description = "Application ID URI of the Entra app that protects the scan endpoints of the API (the audience of the Function's token). The owner supplies it."
  type        = string

  validation {
    condition     = can(regex("^(api|https)://[^ ]+$", var.scan_api_audience))
    error_message = "scan_api_audience must be an Application ID URI such as api://<guid> or https://<domain>/<name>."
  }
}

variable "alert_email_receivers" {
  description = "Alert email receivers as name => address. Never put this in a tfvars file (the repository is public): set TF_VAR_alert_email_receivers in the shell."
  type        = map(string)
  sensitive   = true
}

# ---------- Deployment VM and container apps ----------

variable "vm_size" {
  description = "Size of the deployment VM. B2s is the cheapest size that runs Docker comfortably."
  type        = string
  default     = "Standard_B2s"
}

variable "vm_admin_ssh_public_key" {
  description = "SSH public key of the deployment VM's admin user (the .pub file, not the private key). Not in tfvars: set TF_VAR_vm_admin_ssh_public_key, because the key comment often holds a name or an email."
  type        = string

  validation {
    condition     = can(regex("^ssh-(rsa|ed25519) ", var.vm_admin_ssh_public_key))
    error_message = "vm_admin_ssh_public_key must be an OpenSSH public key starting with ssh-rsa or ssh-ed25519."
  }
}

variable "create_container_apps" {
  description = "false (default): only the Container Apps environment is made. true: also ca-lira-web and ca-lira-api, after their images are pushed to the registry (lira-web and lira-api, with the tags below)."
  type        = bool
  default     = false
}

variable "web_image_tag" {
  description = "Tag of the lira-web image in the registry."
  type        = string
  default     = "dev"
}

variable "api_image_tag" {
  description = "Tag of the lira-api image in the registry."
  type        = string
  default     = "dev"
}
