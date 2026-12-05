locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "storage-account"
    ModuleAuthor = "Varun Tej"
  }

  # sa + lira + role + env + [01] + region, joined with nothing between
  # (storage account names allow no hyphens). Example: saliratfstatesharedcin.
  name = join("", compact(["sa", "lira", var.role, var.environment, var.unique_suffix, var.location_short]))

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
