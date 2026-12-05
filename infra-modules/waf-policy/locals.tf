locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "waf-policy"
    ModuleAuthor = "Varun Tej"
  }

  # WAF policy names allow letters and digits only, so the parts are joined with nothing between.
  name = "waflira${var.environment}${var.location_short}"

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
