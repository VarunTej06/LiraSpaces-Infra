# One set of code for dev and prod. The environment comes from -var-file=env/<env>.tfvars
# and the matching backend container. Creates the resource group, VNet and subnets.
# No data blocks are needed here: this root creates the resource group instead of reading it.

# rg-lira-<env>-cin
module "resource_group" {
  source          = "../infra-modules/resource-group"
  subscription_id = var.subscription_id

  environment    = var.environment
  location       = var.location
  location_short = var.location_short
  tags           = local.common_tags

  resource_group_lock_enabled = var.resource_group_lock_enabled
}

# nsg-lira-<pe|cae|vm|agents>-<env>-cin: one NSG per subnet key, rules from the tfvars.
module "network_security_group" {
  source = "../infra-modules/network-security-group"

  subscription_id         = var.subscription_id
  environment             = var.environment
  location                = var.location
  location_short          = var.location_short
  resource_group_name     = module.resource_group.name
  network_security_groups = var.network_security_groups
  tags                    = local.common_tags

  # Explicit order (owner's rule). Terraform forbids depends_on on a module call while the module has its own
  # provider block: uncomment this when those provider blocks are deleted.
  # depends_on = [module.resource_group]
}

# vnet-lira-<env>-cin and snet-lira-<pe|cae|vm|agents>-<env>-cin, with each NSG attached to its subnet.
module "virtual_network" {
  source          = "../infra-modules/virtual-network"
  subscription_id = var.subscription_id

  environment         = var.environment
  location            = var.location
  location_short      = var.location_short
  resource_group_name = module.resource_group.name
  address_space       = var.address_space
  subnets             = var.subnets

  # NSG ids keyed by subnet key; the module attaches each NSG to its subnet.
  network_security_group_ids = module.network_security_group.network_security_group_ids
  tags                       = local.common_tags

  # Explicit order (owner's rule). Terraform forbids depends_on on a module call while the module has its own
  # provider block: uncomment this when those provider blocks are deleted.
  # depends_on = [module.resource_group, module.network_security_group]
}

# Compares var.environment with the resource group this run manages, so a mix-up
# (e.g. dev.tfvars with the prod backend container) shows at plan.
# A check block reports a failed assertion as a warning; it does not stop the run.
check "environment_matches_resource_group" {
  assert {
    condition     = module.resource_group.name == "rg-lira-${var.environment}-${var.location_short}"
    error_message = "var.environment is '${var.environment}' but the resource group is '${module.resource_group.name}'. Use the matching -var-file and backend container."
  }
}
