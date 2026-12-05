locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "communication-services"
    ModuleAuthor = "Varun Tej"
  }

  # <env>-<region>, or <env>-<unique_suffix>-<region> (compact() drops the empty suffix).
  suffix = join("-", compact([var.environment, var.unique_suffix, var.location_short]))

  communication_service_name = "acs-lira-${local.suffix}"   # the Communication Service
  email_service_name         = "email-lira-${local.suffix}" # the Email Communication Service

  # Fixed by Azure: an Azure managed domain must have exactly this name.
  email_domain_name = "AzureManagedDomain"

  # The secret name the apps look for in Key Vault.
  connection_string_secret_name = "communication-connection-string"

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
