locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "aks"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by every name below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  name                     = "aks-lira-${local.suffix}"         # the cluster
  dns_prefix               = "aks-lira-${local.suffix}"         # DNS prefix of the API address
  node_resource_group_name = "rg-lira-aksnodes-${local.suffix}" # the group Azure fills with nodes and disks

  # Cluster DNS address: the tenth address of the service range (Azure's own convention).
  dns_service_ip = cidrhost(var.service_cidr, 10)

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
