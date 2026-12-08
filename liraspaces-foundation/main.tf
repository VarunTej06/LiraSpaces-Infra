# One set of code for dev and prod. The environment comes from -var-file=env/<env>.tfvars
# and the matching backend container. Creates the resource group, VNet and subnets.
# No data blocks are needed here: this root creates the resource group instead of reading it.

# rg-lira-<env>-cin
module "resource_group" {
  source = "../infra-modules/resource-group"

  environment    = var.environment
  location       = var.location
  location_short = var.location_short
  tags           = local.common_tags

  resource_group_lock_enabled = var.resource_group_lock_enabled
}

# nsg-lira-<pe|cae|vm|agents|agw|aci|app|func|aks>-<env>-cin: one NSG per subnet key, rules from the tfvars.
module "network_security_group" {
  # Explicit order (owner's rule), even though the inputs already reference these resources.
  depends_on = [module.resource_group]

  source                  = "../infra-modules/network-security-group"
  environment             = var.environment
  location                = var.location
  location_short          = var.location_short
  resource_group_name     = module.resource_group.name
  network_security_groups = var.network_security_groups
  tags                    = local.common_tags
}

# vnet-lira-<env>-cin and snet-lira-<pe|cae|vm|agents|agw|aci|app|func|aks>-<env>-cin, with each NSG attached to its subnet.
module "virtual_network" {
  # Explicit order (owner's rule), even though the inputs already reference these resources.
  depends_on = [module.resource_group, module.network_security_group]

  source = "../infra-modules/virtual-network"

  environment         = var.environment
  location            = var.location
  location_short      = var.location_short
  resource_group_name = module.resource_group.name
  address_space       = var.address_space
  subnets             = var.subnets

  # NSG ids keyed by subnet key; the module attaches each NSG to its subnet.
  network_security_group_ids = module.network_security_group.network_security_group_ids
  tags                       = local.common_tags
}

# The subnets whose name Azure fixes (var.special_subnets: AzureFirewallSubnet and so on). They cannot come from the
# virtual-network module (which builds snet-lira-<key>-<env>-cin). No delegation and no NSG: Azure does not allow either.
resource "azurerm_subnet" "special_subnet" {
  for_each = var.special_subnets

  name                 = each.key # the exact name Azure requires
  resource_group_name  = module.resource_group.name
  virtual_network_name = module.virtual_network.vnet_name
  address_prefixes     = [each.value.address_prefix]

  # Explicit order: the VNet and its other subnets first (Azure changes a VNet one subnet at a time).
  depends_on = [module.virtual_network]

  lifecycle {
    # The subnet must sit inside the VNet's address space (same test as the virtual-network module).
    precondition {
      condition = anytrue([
        for space in var.address_space :
        tonumber(split("/", each.value.address_prefix)[1]) >= tonumber(split("/", space)[1]) &&
        cidrhost("${cidrhost(each.value.address_prefix, 0)}/${split("/", space)[1]}", 0) == cidrhost(space, 0)
      ])
      error_message = "${each.key} (${each.value.address_prefix}) is not inside the VNet address space ${jsonencode(var.address_space)}."
    }
  }
}

# Guard against the wrong -var-file or the wrong backend container (e.g. env/dev.tfvars with the prod state).
# Terraform cannot see which backend container was used, so the state remembers instead: the marker stores the environment
# it was first created for (ignore_changes keeps that value), and the postcondition compares it with var.environment on
# every plan and apply. Dev tfvars against the prod state (or the reverse) stops the run with an error, before any change.
# terraform_data is built into Terraform: it needs no provider and creates nothing in Azure.
resource "terraform_data" "environment_marker" {
  input = var.environment

  lifecycle {
    ignore_changes = [input] # keep the environment this state was created for

    postcondition {
      condition     = self.output == var.environment
      error_message = "This state belongs to '${self.output}' but var.environment is '${var.environment}'. Use the matching -var-file and backend container."
    }
  }
}
