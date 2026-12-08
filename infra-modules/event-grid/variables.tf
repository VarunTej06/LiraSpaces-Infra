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
  description = "Environment the topic belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "role" {
  description = "What the topic is for. Joined into the name: evgt-lira-<role>-<env>-cin."
  type        = string
  default     = "scan"

  validation {
    condition     = can(regex("^[a-z0-9]{1,10}$", var.role))
    error_message = "role must be 1 to 10 lowercase letters and digits."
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
  description = "Name of the existing resource group to create the topic in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Topic settings ----------

variable "public_network_access_enabled" {
  description = "Allow the topic to be reached from the public internet. Off by default. UNCONFIRMED whether Defender for Storage can publish to a topic with public access off: flip to true if the first test shows no events."
  type        = bool
  default     = false
}

variable "local_auth_enabled" {
  description = "Allow publishing with the topic's access keys (SAS). Off by default: Entra ID only. UNCONFIRMED whether Defender for Storage publishes without keys: set true if the first test shows no events."
  type        = bool
  default     = false
}

# ---------- Queues, dead-letter and subscription ----------

variable "queue_storage_account_id" {
  description = "Resource id of the storage account that holds the queues (the Function's account)."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.Storage/storageAccounts/[^/]+$", var.queue_storage_account_id))
    error_message = "queue_storage_account_id must be a storage account resource id."
  }
}

variable "queue_name" {
  description = "Queue that receives the scan results."
  type        = string
  default     = "scan-results"

  validation {
    condition     = can(regex("^[a-z0-9](?:[a-z0-9]|-[a-z0-9]){2,62}$", var.queue_name))
    error_message = "queue_name must be 3 to 63 lowercase letters, digits or single hyphens, starting and ending with a letter or digit."
  }
}

variable "poison_queue_name" {
  description = "Queue where the Function parks messages it cannot process."
  type        = string
  default     = "scan-results-poison"

  validation {
    condition     = can(regex("^[a-z0-9](?:[a-z0-9]|-[a-z0-9]){2,62}$", var.poison_queue_name))
    error_message = "poison_queue_name must be 3 to 63 lowercase letters, digits or single hyphens, starting and ending with a letter or digit."
  }

  validation {
    condition     = var.poison_queue_name != var.queue_name
    error_message = "poison_queue_name must differ from queue_name."
  }
}

variable "dead_letter_storage_account_id" {
  description = "Resource id of the storage account for the dead-letter container (the Function's account, NOT the attachments account)."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft\\.Storage/storageAccounts/[^/]+$", var.dead_letter_storage_account_id))
    error_message = "dead_letter_storage_account_id must be a storage account resource id."
  }
}

variable "dead_letter_container_name" {
  description = "Private blob container that receives events that could not be delivered."
  type        = string
  default     = "scan-deadletter"

  validation {
    condition     = can(regex("^[a-z0-9](?:[a-z0-9]|-[a-z0-9]){2,62}$", var.dead_letter_container_name))
    error_message = "dead_letter_container_name must be 3 to 63 lowercase letters, digits or single hyphens, starting and ending with a letter or digit."
  }
}

variable "create_event_subscription" {
  description = "Create the event subscription. Set false for a first apply that makes only the topic, queues and container, so the calling root can give the topic identity its roles; then set true and apply again."
  type        = bool
  default     = true
}

variable "max_delivery_attempts" {
  description = "Delivery attempts before an event is dead-lettered."
  type        = number
  default     = 30

  validation {
    condition     = var.max_delivery_attempts >= 1 && var.max_delivery_attempts <= 30 && floor(var.max_delivery_attempts) == var.max_delivery_attempts
    error_message = "max_delivery_attempts must be a whole number from 1 to 30."
  }
}

variable "event_time_to_live" {
  description = "Minutes an event is retried before it is dead-lettered (1440 = one day)."
  type        = number
  default     = 1440

  validation {
    condition     = var.event_time_to_live >= 1 && var.event_time_to_live <= 1440 && floor(var.event_time_to_live) == var.event_time_to_live
    error_message = "event_time_to_live must be a whole number of minutes from 1 to 1440."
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
