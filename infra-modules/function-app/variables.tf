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
  description = "Environment the function app belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
  }
}

variable "role" {
  description = "Short word for what the function app does, e.g. 'web' or 'jobs'. Gives the <role> part of every name."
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
  description = "Name of the existing resource group to create the function app in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Hosting plan ----------

variable "service_plan_id" {
  description = "Id of an existing App Service plan to host the app. Null (default) creates a plan for this app."
  type        = string
  default     = null

  validation {
    condition     = var.service_plan_id == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Web/serverfarms/[^/]+$", var.service_plan_id))
    error_message = "service_plan_id must be a full App Service plan resource id."
  }
}

variable "sku_name" {
  description = "Hosting plan, and with it the kind of app: Elastic Premium (EP1 to EP3, scales out, pre-warmed instances), Premium v3 (P1v3 to P3v3, P1mv3 to P5mv3) or FC1 (Flex Consumption, pay per run). FC1 creates a Flex Consumption app; every other value creates a classic Linux function app. The plan is created only when service_plan_id is null, but sku_name still chooses the kind, so it must match an existing plan. All support VNet integration and private endpoints. Consumption, Basic and Standard plans are not offered."
  type        = string
  default     = "EP1"

  validation {
    condition     = can(regex("^(EP[1-3]|P[1-3]v3|P[1-5]mv3|FC1)$", var.sku_name))
    error_message = "sku_name must be EP1-EP3, P1v3-P3v3, P1mv3-P5mv3 or FC1 (the enterprise plans and Flex Consumption, all with VNet integration and private endpoints)."
  }
}

# ---------- Network and access ----------

variable "public_network_access_enabled" {
  description = "TEST ONLY. When true the app is reachable from the internet. Keep false (the default, private) everywhere except a module test; never true in prod. Until the later rework this lets friends test from a laptop without the foundation subnets."
  type        = bool
  default     = false
}

variable "virtual_network_subnet_id" {
  description = "Subnet for outbound VNet integration. Required while public_network_access_enabled is false; null (default) means no integration, for a standalone test only. Classic (EP and P plans): snet-lira-app-<env>-cin, delegated to Microsoft.Web/serverFarms. Flex (FC1): snet-lira-func-<env>-cin, delegated to Microsoft.App/environments."
  type        = string
  default     = null

  validation {
    condition     = var.virtual_network_subnet_id == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.virtual_network_subnet_id))
    error_message = "virtual_network_subnet_id must be a full subnet resource id."
  }
}

variable "always_on" {
  description = "Classic apps only (must stay null on FC1). Keep the app loaded. Null (default) means false, which matches the default Elastic Premium plan (EP1-EP3); set true on a Premium v3 plan (a precondition checks a plan the module creates)."
  type        = bool
  default     = null

  validation {
    condition     = var.always_on == null || var.sku_name != "FC1"
    error_message = "always_on applies only to classic apps (EP and P plans). Remove it when sku_name is FC1."
  }
}

variable "identity_ids" {
  description = "Ids of user-assigned managed identities for the app (made by the identity module)."
  type        = list(string)
  default     = []
}

variable "app_settings" {
  description = "Plain app settings. No secrets here: use a Key Vault reference (@Microsoft.KeyVault(...)) and give the identity access to the vault."
  type        = map(string)
  default     = {}

  validation {
    condition     = var.sku_name != "FC1" || !anytrue([for k in keys(var.app_settings) : startswith(upper(k), "AZUREWEBJOBSSTORAGE")])
    error_message = "On FC1, app_settings must not contain AzureWebJobsStorage or AzureWebJobsStorage__* keys: the module owns the storage connection (managed identity)."
  }

  validation {
    condition     = !contains(keys(var.app_settings), "APPLICATIONINSIGHTS_CONNECTION_STRING")
    error_message = "Set Application Insights with application_insights_connection_string, not in app_settings."
  }
}

variable "health_check_path" {
  description = "Classic apps only (must stay null on FC1). Path Azure calls to check the app is healthy, e.g. /ready. Null means no health check."
  type        = string
  default     = null

  validation {
    condition     = var.health_check_path == null ? true : startswith(var.health_check_path, "/")
    error_message = "health_check_path must start with /."
  }

  validation {
    condition     = var.health_check_path == null || var.sku_name != "FC1"
    error_message = "health_check_path applies only to classic apps (EP and P plans). Remove it when sku_name is FC1."
  }
}

# ---------- Storage ----------

variable "storage_account_id" {
  description = "Resource id of the existing storage account the app uses (made by the storage-account module; a separate account from the ticket attachments is advised). Classic apps: the runtime account (the module derives its name from the id). Flex: also holds the private deployment package container the module creates."
  type        = string

  validation {
    condition     = can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Storage/storageAccounts/[a-z0-9]{3,24}$", var.storage_account_id))
    error_message = "storage_account_id must be a full storage account resource id."
  }
}

variable "storage_account_access_key" {
  description = "Classic apps only (must stay null on FC1, which never uses a key). Key of the storage account. Null (default) makes the app use its managed identity instead, which needs shared keys off and three roles (see the README). Set only with TF_VAR_storage_account_access_key."
  type        = string
  default     = null
  sensitive   = true

  validation {
    condition     = var.storage_account_access_key == null || var.sku_name != "FC1"
    error_message = "storage_account_access_key applies only to classic apps (EP and P plans). Flex (FC1) always uses the managed identity."
  }
}

variable "deployment_container_name" {
  description = "Flex (FC1) only (must stay null on other plans). Name of the private container for the deployment package. Null (default) gives app-package-<function app name>."
  type        = string
  default     = null

  validation {
    condition     = var.deployment_container_name == null ? true : can(regex("^[a-z0-9]([a-z0-9]|-[a-z0-9]){2,62}$", var.deployment_container_name))
    error_message = "deployment_container_name must be 3 to 63 lowercase letters, digits or single hyphens, starting and ending with a letter or digit."
  }

  validation {
    condition     = var.deployment_container_name == null || var.sku_name == "FC1"
    error_message = "deployment_container_name applies only to Flex Consumption. Remove it unless sku_name is FC1."
  }
}

# ---------- Runtime ----------

variable "application_stack" {
  description = "Classic apps only (must stay null on FC1; use runtime_name and runtime_version there). What the functions run: one of node_version (\"20\"), python_version (\"3.12\") or dotnet_version (\"8.0\", with use_dotnet_isolated_runtime = true). Null (default) means Node 20."
  type = object({
    node_version                = optional(string)
    python_version              = optional(string)
    dotnet_version              = optional(string)
    use_dotnet_isolated_runtime = optional(bool)
  })
  default = null

  validation {
    condition     = var.application_stack == null ? true : length([for v in [var.application_stack.node_version, var.application_stack.python_version, var.application_stack.dotnet_version] : v if v != null]) == 1
    error_message = "application_stack needs exactly one of node_version, python_version or dotnet_version."
  }

  validation {
    condition     = var.application_stack == null || var.sku_name != "FC1"
    error_message = "application_stack applies only to classic apps (EP and P plans). On FC1 use runtime_name and runtime_version."
  }
}

variable "functions_extension_version" {
  description = "Classic apps only (must stay null on FC1). Functions runtime major version. Null (default) means ~4."
  type        = string
  default     = null

  validation {
    condition     = var.functions_extension_version == null ? true : can(regex("^~[0-9]+$", var.functions_extension_version))
    error_message = "functions_extension_version must look like ~4."
  }

  validation {
    condition     = var.functions_extension_version == null || var.sku_name != "FC1"
    error_message = "functions_extension_version applies only to classic apps (EP and P plans). Remove it when sku_name is FC1."
  }
}

variable "runtime_name" {
  description = "Flex (FC1) only (must stay null on other plans; use application_stack there). Language runtime of the functions. Null (default) means node."
  type        = string
  default     = null

  validation {
    condition     = var.runtime_name == null ? true : contains(["node", "dotnet-isolated", "python", "java", "powershell"], var.runtime_name)
    error_message = "runtime_name must be one of: node, dotnet-isolated, python, java, powershell."
  }

  validation {
    condition     = var.runtime_name == null || var.sku_name == "FC1"
    error_message = "runtime_name applies only to Flex Consumption. Remove it unless sku_name is FC1 (classic apps use application_stack)."
  }
}

variable "runtime_version" {
  description = "Flex (FC1) only (must stay null on other plans). Version of the runtime, e.g. 22 for node; it must be a version Flex Consumption supports for the runtime. Null (default) means 22."
  type        = string
  default     = null

  validation {
    condition     = var.runtime_version == null ? true : can(regex("^[0-9]+(\\.[0-9]+)?$", var.runtime_version))
    error_message = "runtime_version must look like 22 or 3.12."
  }

  validation {
    condition     = var.runtime_version == null || var.sku_name == "FC1"
    error_message = "runtime_version applies only to Flex Consumption. Remove it unless sku_name is FC1 (classic apps use application_stack)."
  }
}

variable "maximum_instance_count" {
  description = "Flex (FC1) only (must stay null on other plans). Highest number of instances the app scales out to (40 to 1000). Null (default) means 40."
  type        = number
  default     = null

  validation {
    condition     = var.maximum_instance_count == null ? true : (var.maximum_instance_count >= 40 && var.maximum_instance_count <= 1000 && floor(var.maximum_instance_count) == var.maximum_instance_count)
    error_message = "maximum_instance_count must be a whole number from 40 to 1000."
  }

  validation {
    condition     = var.maximum_instance_count == null || var.sku_name == "FC1"
    error_message = "maximum_instance_count applies only to Flex Consumption. Remove it unless sku_name is FC1."
  }
}

variable "instance_memory_in_mb" {
  description = "Flex (FC1) only (must stay null on other plans). Memory of each instance in MB: 512, 2048 or 4096. Null (default) means 2048."
  type        = number
  default     = null

  validation {
    condition     = var.instance_memory_in_mb == null ? true : contains([512, 2048, 4096], var.instance_memory_in_mb)
    error_message = "instance_memory_in_mb must be 512, 2048 or 4096."
  }

  validation {
    condition     = var.instance_memory_in_mb == null || var.sku_name == "FC1"
    error_message = "instance_memory_in_mb applies only to Flex Consumption. Remove it unless sku_name is FC1."
  }
}

variable "application_insights_connection_string" {
  description = "Connection string of the Application Insights resource. It is a secret by the repository rules: set only with TF_VAR_application_insights_connection_string. Null means no Application Insights."
  type        = string
  default     = null
  sensitive   = true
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
