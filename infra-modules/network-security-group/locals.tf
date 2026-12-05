locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "network-security-group"
    ModuleAuthor = "Varun Tej"
  }

  # nsg-lira-<key>-<env>-<region> for every NSG key (pe, cae, vm, agents ...).
  nsg_names = {
    for key in keys(var.network_security_groups) :
    key => join("-", ["nsg", "lira", key, var.environment, var.location_short])
  }

  # One flat map of every rule of every NSG, keyed "<nsg key>/<rule name>", so a single
  # for_each can create them all. merge() with the ... expansion joins the per-NSG maps.
  rules = merge({}, [
    for nsg_key, nsg in var.network_security_groups : {
      for rule_name, rule in nsg.rules :
      "${nsg_key}/${rule_name}" => merge(rule, { nsg_key = nsg_key, rule_name = rule_name })
    }
  ]...)

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
