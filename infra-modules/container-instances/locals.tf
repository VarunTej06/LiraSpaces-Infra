locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "container-instances"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by every name below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  name = "ci-lira-${var.role}-${local.suffix}" # the container group

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
