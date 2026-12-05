locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "virtual-network"
    ModuleAuthor = "Varun Tej"
  }

  # vnet-lira-[role]-<env>-<region>
  vnet_name = join("-", compact(["vnet", "lira", var.role, var.environment, var.location_short]))

  # snet-lira-<key>-<env>-<region> for every subnet key (pe, cae, vm, agents ...).
  subnet_names = {
    for key in keys(var.subnets) :
    key => join("-", ["snet", "lira", key, var.environment, var.location_short])
  }

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
