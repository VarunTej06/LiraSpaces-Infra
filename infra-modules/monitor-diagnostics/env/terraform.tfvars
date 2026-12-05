subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment = "dev"

# Made by the log-analytics module: apply it first.
log_analytics_workspace_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.OperationalInsights/workspaces/log-lira-dev-cin"

targets = {
  # The test target is the workspace itself, so only the log-analytics module is needed.
  test = {
    target_resource_id  = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.OperationalInsights/workspaces/log-lira-dev-cin"
    log_category_groups = ["audit"]
    metric_categories   = ["AllMetrics"]
  }

  # Example for the test Key Vault kv-lira-dev-99-cin: the key-vault module test creates it.
  # testkv = {
  #   target_resource_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.KeyVault/vaults/kv-lira-dev-99-cin"
  #   log_categories     = ["AuditEvent"]
  #   metric_categories  = ["AllMetrics"]
  # }
}

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "monitor-diagnostics"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
