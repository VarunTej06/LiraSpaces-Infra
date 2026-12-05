locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "resource-group"
    ModuleAuthor = "Varun Tej"
  }

  # rg-lira-[role]-<env>-<region>; compact() drops the role when it is empty.
  name = join("-", compact(["rg", "lira", var.role, var.environment, var.location_short]))

  # Name of the optional lock: same parts with the type 'lock'.
  lock_name = join("-", compact(["lock", "lira", var.role, var.environment, var.location_short]))

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
