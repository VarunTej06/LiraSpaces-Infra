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
  description = "Environment the cluster belongs to."
  type        = string

  validation {
    condition     = contains(["dev", "prod", "shared"], var.environment)
    error_message = "environment must be one of: dev, prod, shared."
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
  description = "Name of the existing resource group to create the cluster in (passed in by the caller)."
  type        = string

  validation {
    condition     = can(regex("^rg-lira-[a-z0-9-]+-cin$", var.resource_group_name))
    error_message = "resource_group_name must follow the convention rg-lira-[role]-<env>-cin."
  }
}

# ---------- Cluster ----------

variable "kubernetes_version" {
  description = "Kubernetes version, e.g. \"1.31\". Null (default) uses the version Azure currently recommends."
  type        = string
  default     = null

  validation {
    condition     = var.kubernetes_version == null ? true : can(regex("^[0-9]+\\.[0-9]+(\\.[0-9]+)?$", var.kubernetes_version))
    error_message = "kubernetes_version must look like 1.31 or 1.31.2."
  }
}

variable "sku_tier" {
  description = "Standard (default: financially backed uptime SLA) or Premium (adds long-term support). The Free tier is not offered."
  type        = string
  default     = "Standard"

  validation {
    condition     = contains(["Standard", "Premium"], var.sku_tier)
    error_message = "sku_tier must be Standard or Premium."
  }
}

variable "outbound_type" {
  description = "How nodes reach the internet: loadBalancer (default; the cluster makes a public IP for outbound traffic only) or userDefinedRouting (a route table on the node subnet sends traffic to the firewall; build that first)."
  type        = string
  default     = "loadBalancer"

  validation {
    condition     = contains(["loadBalancer", "userDefinedRouting"], var.outbound_type)
    error_message = "outbound_type must be loadBalancer or userDefinedRouting."
  }
}

variable "admin_group_object_ids" {
  description = "Object ids of Microsoft Entra groups that administer the cluster. Empty is allowed: access then comes only from Azure RBAC role assignments (for example Azure Kubernetes Service RBAC Cluster Admin)."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for id in var.admin_group_object_ids : can(regex("^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$", id))])
    error_message = "Every admin group object id must be a GUID."
  }
}

variable "log_analytics_workspace_id" {
  description = "Id of a Log Analytics workspace for container monitoring (the log-analytics module). Null means no monitoring agent."
  type        = string
  default     = null

  validation {
    condition     = var.log_analytics_workspace_id == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.OperationalInsights/workspaces/[^/]+$", var.log_analytics_workspace_id))
    error_message = "log_analytics_workspace_id must be a full workspace resource id."
  }
}

# ---------- Nodes and network ----------

variable "private_cluster_enabled" {
  description = "true (default): the Kubernetes API has no public address (private cluster). false is TEST ONLY: the API is reachable from the internet; never in prod. Until the later rework this lets friends test from a laptop."
  type        = bool
  default     = true
}

variable "authorized_ip_ranges" {
  description = "CIDR ranges allowed to reach the public API (for example your own address as x.x.x.x/32; set with TF_VAR_authorized_ip_ranges, never commit it). Only with private_cluster_enabled = false. Empty (default) adds no restriction."
  type        = list(string)
  default     = []

  validation {
    condition     = alltrue([for r in var.authorized_ip_ranges : can(cidrhost(r, 0))])
    error_message = "Every authorized_ip_ranges entry must be a CIDR range such as 203.0.113.7/32."
  }
}

variable "node_subnet_id" {
  description = "Subnet for the nodes (snet-lira-aks-<env>-cin, made by the foundation). Required for a private cluster. Null (default) lets Azure create its own network for the nodes, for a standalone test only."
  type        = string
  default     = null

  validation {
    condition     = var.node_subnet_id == null ? true : can(regex("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft.Network/virtualNetworks/[^/]+/subnets/[^/]+$", var.node_subnet_id))
    error_message = "node_subnet_id must be a full subnet resource id."
  }
}

variable "node_vm_size" {
  description = "Size of each node. The default has 4 cores and 16 GB; check that your subscription has quota for it in Central India. Burstable B-series sizes are not accepted."
  type        = string
  default     = "Standard_D4ds_v5"

  validation {
    condition     = can(regex("^Standard_(D|E|F)[0-9]+[a-z]*_v[0-9]$", var.node_vm_size))
    error_message = "node_vm_size must be a general-purpose or memory/compute D, E or F size such as Standard_D4ds_v5."
  }
}

variable "node_min_count" {
  description = "Fewest nodes in the system pool. The default 3 gives one node per zone."
  type        = number
  default     = 3

  validation {
    condition     = var.node_min_count >= 1 && var.node_min_count <= 100 && floor(var.node_min_count) == var.node_min_count
    error_message = "node_min_count must be a whole number from 1 to 100."
  }
}

variable "node_max_count" {
  description = "Most nodes in the system pool."
  type        = number
  default     = 5

  validation {
    condition     = var.node_max_count >= 1 && var.node_max_count <= 100 && floor(var.node_max_count) == var.node_max_count
    error_message = "node_max_count must be a whole number from 1 to 100."
  }
}

variable "zones" {
  description = "Availability zones for the nodes. Default spreads them over all three zones of Central India."
  type        = list(string)
  default     = ["1", "2", "3"]

  validation {
    condition     = alltrue([for z in var.zones : contains(["1", "2", "3"], z)])
    error_message = "zones may only contain \"1\", \"2\" and \"3\"."
  }
}

variable "pod_cidr" {
  description = "Address range for pods (overlay networking). Must not overlap the VNets: dev is 10.10.0.0/16, prod 10.30.0.0/16, hub 10.0.0.0/16."
  type        = string
  default     = "10.244.0.0/16"

  validation {
    condition     = can(cidrhost(var.pod_cidr, 0))
    error_message = "pod_cidr must be a CIDR range."
  }
}

variable "service_cidr" {
  description = "Address range for Kubernetes services. Must not overlap the VNets or pod_cidr. The cluster DNS address is its tenth address."
  type        = string
  default     = "10.250.0.0/16"

  validation {
    condition     = can(cidrhost(var.service_cidr, 0))
    error_message = "service_cidr must be a CIDR range."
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
