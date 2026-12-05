locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "front-door"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by every name below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  profile_name         = "afd-lira-${local.suffix}"   # the Front Door profile
  endpoint_name        = "fde-lira-${local.suffix}"   # the public endpoint
  origin_group_name    = "og-lira-${local.suffix}"    # the group of back ends
  route_name           = "route-lira-${local.suffix}" # the route
  security_policy_name = "secp-lira-${local.suffix}"  # the WAF attachment

  # origin-lira-<key>-<env>-<region> for every origin.
  origin_names = {
    for key in keys(var.origins) : key => "origin-lira-${key}-${local.suffix}"
  }

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
