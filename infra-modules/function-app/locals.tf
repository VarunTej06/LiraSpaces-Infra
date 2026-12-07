locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "function-app"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by every name below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  name            = "func-lira-${var.role}-${local.suffix}" # the function app
  plan_name       = "asp-lira-${var.role}-${local.suffix}"  # its plan
  create_plan     = var.service_plan_id == null
  service_plan_id = var.service_plan_id != null ? var.service_plan_id : one(azurerm_service_plan.service_plan[*].id)

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
