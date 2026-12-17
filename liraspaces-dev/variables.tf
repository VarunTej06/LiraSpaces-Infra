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

variable "create_scan_pipeline" {
  description = "false (default): the malware-scan pipeline is left out (Event Grid, Defender for Storage, the Function and its storage, their roles and alerts). true: all of it is made. Out of the first deploy: the API cannot use attachments yet (stage 5)."
  type        = bool
  default     = false
}

variable "defender_storage_enabled" {
  description = "With create_scan_pipeline: false removes the Defender for Storage plan on the attachments account (about Rs 910 a month) and leaves the rest of the pipeline; true (default) keeps it. A file is not scanned while it is off."
  type        = bool
  default     = true
}

variable "create_scan_subscription" {
  description = "Create the Event Grid event subscription (only with create_scan_pipeline). Keep false on the first apply, so the topic identity gets its two roles first; set true and apply again."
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

variable "create_deployment_vm" {
  description = "false (default): no deployment VM (the owner deploys from a laptop). true: make vm-lira-agent-dev-cin and its roles; then vm_admin_ssh_public_key is required."
  type        = bool
  default     = false
}

variable "vm_size" {
  description = "Size of the deployment VM. B2s is the cheapest size that runs Docker comfortably."
  type        = string
  default     = "Standard_B2s_v2"
}

variable "vm_admin_ssh_public_key" {
  description = "SSH public key of the deployment VM's admin user (the .pub file, not the private key). Not in tfvars: set TF_VAR_vm_admin_ssh_public_key, because the key comment often holds a name or an email."
  type        = string
  default     = null # only needed with create_deployment_vm = true

  validation {
    condition     = var.vm_admin_ssh_public_key == null || can(regex("^ssh-(rsa|ed25519) ", var.vm_admin_ssh_public_key))
    error_message = "vm_admin_ssh_public_key must be an OpenSSH public key starting with ssh-rsa or ssh-ed25519."
  }
}

variable "google_client_id" {
  description = "Client id of the Google OAuth client the API uses for Google sign-in and the connected Google account (an identifier, not a secret). The client secret and TOKEN_ENCRYPTION_KEY come from the Key Vault secrets google-client-secret and token-encryption-key; the API needs all four together."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+-[a-z0-9]+[.]apps[.]googleusercontent[.]com$", var.google_client_id))
    error_message = "google_client_id must look like 123456789-abc123.apps.googleusercontent.com."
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

variable "enable_web_custom_domain" {
  description = "false (default): the web app uses only its azurecontainerapps.io address. true: also bind web_custom_domain with an Azure-managed certificate. Turn on only after the CNAME and asuid TXT records exist (see the dev README) and create_container_apps is true."
  type        = bool
  default     = false
}

variable "web_custom_domain" {
  description = "Public host name of the web app, for example dev.liraspaces.com."
  type        = string
  default     = "dev.liraspaces.com"

  validation {
    condition     = can(regex("^([a-z0-9]([a-z0-9-]*[a-z0-9])?[.])+[a-z]{2,}$", var.web_custom_domain))
    error_message = "web_custom_domain must be a lower-case host name such as dev.liraspaces.com."
  }
}

# ---------- Private endpoints (DESIGN.md, 17 Dec 2026) ----------

variable "private_endpoint_keys" {
  description = "Which private endpoints exist: kv (Key Vault), psql (PostgreSQL), attblob (attachments storage), funcblob and funcqueue (Function storage; only with create_scan_pipeline). Default: all, the secure choice. Each costs about Rs 600 a month. A service without its endpoint takes traffic from any address, with Entra authentication only (dev only, never prod)."
  type        = set(string)
  default     = ["kv", "psql", "attblob", "funcblob", "funcqueue"]

  validation {
    condition     = alltrue([for key in var.private_endpoint_keys : contains(["kv", "psql", "attblob", "funcblob", "funcqueue"], key)])
    error_message = "private_endpoint_keys may hold only kv, psql, attblob, funcblob and funcqueue."
  }

  validation {
    condition     = var.environment != "prod" || length(setsubtract(["kv", "psql", "attblob", "funcblob", "funcqueue"], var.private_endpoint_keys)) == 0
    error_message = "In prod every private endpoint stays (DESIGN.md rule 27)."
  }
}

# ---------- Database stop and start schedule (DESIGN.md, 17 Dec 2026) ----------

variable "create_db_schedule" {
  description = "false (default): no schedule. true: an Automation account starts the dev database in the morning and stops it in the evening (about Rs 550 a day saved while it is stopped). A stopped server refuses changes, so start it before applying this root."
  type        = bool
  default     = false
}

variable "db_start_time" {
  description = "Time of day (IST, HH:MM, 24 hours) the database is started."
  type        = string
  default     = "09:00"

  validation {
    condition     = can(regex("^([01][0-9]|2[0-3]):[0-5][0-9]$", var.db_start_time))
    error_message = "db_start_time must be HH:MM in 24-hour form, for example 09:00."
  }
}

variable "db_stop_time" {
  description = "Time of day (IST, HH:MM, 24 hours) the database is stopped."
  type        = string
  default     = "21:00"

  validation {
    condition     = can(regex("^([01][0-9]|2[0-3]):[0-5][0-9]$", var.db_stop_time))
    error_message = "db_stop_time must be HH:MM in 24-hour form, for example 21:00."
  }
}

variable "db_start_days" {
  description = "Days the database is started in the morning. It stays stopped on the other days."
  type        = set(string)
  default     = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]

  validation {
    condition     = length(var.db_start_days) > 0 && alltrue([for d in var.db_start_days : contains(["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"], d)])
    error_message = "db_start_days must be a non-empty set of day names (Monday to Sunday)."
  }
}

variable "db_stop_days" {
  description = "Days the database is stopped in the evening. Keep all seven: Azure restarts a server stopped by hand after 7 days, and the next evening stop catches it."
  type        = set(string)
  default     = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"]

  validation {
    condition     = length(var.db_stop_days) > 0 && alltrue([for d in var.db_stop_days : contains(["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"], d)])
    error_message = "db_stop_days must be a non-empty set of day names (Monday to Sunday)."
  }
}
