variable "subscription_id" {
  description = "Azure subscription id (a GUID, not a secret) for the provider. Its value is set in the env tfvars file."
  type        = string

  validation {
    condition     = can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", var.subscription_id))
    error_message = "subscription_id must be a GUID such as 00000000-0000-0000-0000-000000000000."
  }
}

variable "environment" {
  description = "Environment of the storage account. Used only to check that the account name ends with <environment>cin (a guard against enabling the wrong account)."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "storage_account_id" {
  description = "Resource id of the ONE storage account to scan (the attachments account only). Passed in by the caller; the module has no data blocks."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[0-9a-fA-F-]{36}/resourceGroups/[^/]+/providers/Microsoft\\.Storage/storageAccounts/[a-z0-9]{3,24}$", var.storage_account_id))
    error_message = "storage_account_id must be a storage account id: /subscriptions/<guid>/resourceGroups/<rg>/providers/Microsoft.Storage/storageAccounts/<name>."
  }
}

variable "malware_scanning_on_upload_enabled" {
  description = "Scan every blob for malware when it is uploaded."
  type        = bool
  default     = true
}

variable "malware_scanning_cap_gb_per_month" {
  description = "Most GB scanned per month for this account (limits the per-GB cost). -1 means no limit."
  type        = number
  default     = 100

  validation {
    condition     = var.malware_scanning_cap_gb_per_month == -1 || (var.malware_scanning_cap_gb_per_month >= 1 && floor(var.malware_scanning_cap_gb_per_month) == var.malware_scanning_cap_gb_per_month)
    error_message = "malware_scanning_cap_gb_per_month must be a whole number of at least 1, or -1 for unlimited."
  }
}

variable "scan_results_event_grid_topic_id" {
  description = "Optional id of an Event Grid topic that receives each scan result (Microsoft.Security.MalwareScanningResult). null means no topic."
  type        = string
  default     = null

  validation {
    condition     = var.scan_results_event_grid_topic_id == null || can(regex("^/subscriptions/[0-9a-fA-F-]{36}/resourceGroups/[^/]+/providers/Microsoft\\.EventGrid/topics/[^/]+$", var.scan_results_event_grid_topic_id))
    error_message = "scan_results_event_grid_topic_id must be null or an Event Grid topic id (.../providers/Microsoft.EventGrid/topics/<name>)."
  }
}

variable "sensitive_data_discovery_enabled" {
  description = "Also turn on sensitive data discovery for the account (extra cost)."
  type        = bool
  default     = false
}

variable "override_subscription_settings_enabled" {
  description = "Let these account settings override the subscription-level Defender for Storage plan."
  type        = bool
  default     = true
}
