locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "postgresql-flexible"
    ModuleAuthor = "Varun Tej"
  }

  # psql-lira-<env>-[01]-<region>, e.g. psql-lira-dev-cin. Within Azure's 3 to 63 characters.
  name = join("-", compact(["psql", "lira", var.environment, var.unique_suffix, var.location_short]))

  database_name        = "lira"                         # the application's database
  password_secret_name = "${local.name}-admin-password" # secret name in Key Vault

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
