locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "identity"
    ModuleAuthor = "Varun Tej"
  }

  # One name per identity key: id-lira-<key>-<env>-<region>.
  identity_names = { for k in var.identities : k => "id-lira-${k}-${var.environment}-${var.location_short}" }

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
