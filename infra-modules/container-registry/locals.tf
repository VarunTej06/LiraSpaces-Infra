locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "container-registry"
    ModuleAuthor = "Varun Tej"
  }

  # acr + lira + env + [01] + region, joined with nothing between (registry names allow
  # no hyphens). Example: acrliradevcin. Always within Azure's 5 to 50 characters.
  name = join("", compact(["acr", "lira", var.environment, var.unique_suffix, var.location_short]))

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
