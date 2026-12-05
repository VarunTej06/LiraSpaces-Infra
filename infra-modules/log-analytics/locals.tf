locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "log-analytics"
    ModuleAuthor = "Varun Tej"
  }

  name = "log-lira-${var.environment}-${var.location_short}" # the workspace

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
