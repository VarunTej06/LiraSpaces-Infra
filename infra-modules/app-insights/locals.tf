locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "app-insights"
    ModuleAuthor = "Varun Tej"
  }

  name        = "appi-lira-${var.environment}-${var.location_short}" # Application Insights
  secret_name = "appinsights-connection-string"                      # fixed: the apps look it up by this name

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })

  # A Key Vault secret accepts at most 15 tags. The 12 required caller tags plus the
  # module's 3 make 15, so optional ones (e.g. DataClassification) are left off the secret.
  secret_tags = {
    for k, v in local.tags : k => v
    if contains([
      "Application", "Environment", "Owner", "CostCenter", "CostCenterEnvironment", "ManagedBy",
      "Repository", "TerraformRoot", "Purpose", "BusinessContact", "SupportContact", "Criticality",
      "Module", "ModuleAuthor", "CreatedDate",
    ], k)
  }
}
