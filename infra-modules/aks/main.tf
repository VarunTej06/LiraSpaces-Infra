# An AKS (Kubernetes) cluster with Azure RBAC, a system node pool and overlay networking.
resource "azurerm_kubernetes_cluster" "kubernetes_cluster" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  dns_prefix          = local.dns_prefix
  node_resource_group = local.node_resource_group_name
  kubernetes_version  = var.kubernetes_version
  sku_tier            = var.sku_tier
  tags                = local.tags

  # Secure defaults: private API (default), no local admin accounts, Entra sign-in with Azure RBAC.
  private_cluster_enabled             = var.private_cluster_enabled # true (default): the API has no public address; false is for tests only
  private_cluster_public_fqdn_enabled = false
  local_account_disabled              = true
  role_based_access_control_enabled   = true
  oidc_issuer_enabled                 = true # lets pods use workload identity instead of passwords
  workload_identity_enabled           = true
  automatic_upgrade_channel           = "patch"

  # The cluster's own identity (used to manage Azure resources for the cluster).
  identity {
    type = "SystemAssigned"
  }

  # Public API only (tests): limit who may reach it to the caller's address ranges.
  dynamic "api_server_access_profile" {
    for_each = length(var.authorized_ip_ranges) > 0 ? [1] : []

    content {
      authorized_ip_ranges = var.authorized_ip_ranges
    }
  }

  # The system node pool: scales between the two limits.
  default_node_pool {
    name                        = "system"
    vm_size                     = var.node_vm_size
    vnet_subnet_id              = var.node_subnet_id
    auto_scaling_enabled        = true
    min_count                   = var.node_min_count
    max_count                   = var.node_max_count
    zones                       = var.zones
    temporary_name_for_rotation = "systemtmp" # needed when Azure must replace the pool for a size change

    upgrade_settings {
      max_surge = "10%"
    }
  }

  azure_active_directory_role_based_access_control {
    azure_rbac_enabled     = true
    admin_group_object_ids = var.admin_group_object_ids
  }

  # Azure CNI overlay: pods get addresses from pod_cidr, so they do not use up VNet addresses.
  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    network_policy      = "azure"
    load_balancer_sku   = "standard"
    outbound_type       = var.outbound_type
    pod_cidr            = var.pod_cidr
    service_cidr        = var.service_cidr
    dns_service_ip      = local.dns_service_ip
  }

  # azurerm 5 requires this block. Manual means the node pool above is the only one Azure manages (no automatic node provisioning).
  node_provisioning_profile {
    mode = "Manual"
  }

  # Container monitoring, only when a workspace is given.
  dynamic "oms_agent" {
    for_each = var.log_analytics_workspace_id == null ? [] : [1]

    content {
      log_analytics_workspace_id      = var.log_analytics_workspace_id
      msi_auth_for_monitoring_enabled = true
    }
  }

  lifecycle {
    precondition {
      condition     = !var.private_cluster_enabled || var.node_subnet_id != null
      error_message = "A private cluster needs node_subnet_id."
    }

    precondition {
      condition     = !var.private_cluster_enabled || length(var.authorized_ip_ranges) == 0
      error_message = "authorized_ip_ranges applies only to a public API: set private_cluster_enabled = false or leave the list empty."
    }

    precondition {
      condition     = var.node_min_count <= var.node_max_count
      error_message = "node_min_count must not be larger than node_max_count."
    }

    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean. Azure changes the version by itself on the patch channel.
    ignore_changes = [tags["CreatedDate"], kubernetes_version]
  }
}
