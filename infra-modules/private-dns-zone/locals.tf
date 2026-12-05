locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "private-dns-zone"
    ModuleAuthor = "Varun Tej"
  }

  # One entry per (zone, VNet) pair, so a zone linked to two VNets gets two links.
  # Link name: vnetlink-lira-<role>[-<n>]-<env>-<region>; the number appears from the 2nd VNet on.
  links = merge([
    for zone_name, zone in var.zones : {
      for idx, vnet_id in zone.vnet_ids :
      "${zone_name}|${idx}" => {
        zone_name = zone_name
        vnet_id   = vnet_id
        name = join("-", compact([
          "vnetlink", "lira", zone.role,
          idx == 0 ? "" : tostring(idx + 1),
          var.environment, var.location_short
        ]))
      }
    }
  ]...)

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
