locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "key-vault"
    ModuleAuthor = "Varun Tej"
  }

  # kv-lira-<env>-[01]-<region>, e.g. kv-lira-dev-cin or kv-lira-dev-01-cin.
  # The longest possible (kv-lira-shared-01-cin) is within Azure's 24 characters.
  name = join("-", compact(["kv", "lira", var.environment, var.unique_suffix, var.location_short]))

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
