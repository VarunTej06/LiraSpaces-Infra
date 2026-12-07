locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "logic-app"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by every name below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  name = "logic-lira-${var.role}-${local.suffix}" # the logic app
  identity_type = (var.system_assigned_identity && length(var.identity_ids) > 0 ? "SystemAssigned, UserAssigned" :
    var.system_assigned_identity ? "SystemAssigned" :
  length(var.identity_ids) > 0 ? "UserAssigned" : null)

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
