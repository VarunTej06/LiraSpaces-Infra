subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets, no addresses).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

# email_receivers is NOT set here (public repository). Set it in your shell before plan or apply:
#   export TF_VAR_email_receivers='{"tester"="<your address>"}'     # Git Bash
#   $env:TF_VAR_email_receivers = '{"tester"="<your address>"}'     # PowerShell

metric_alerts = {
  # More than 5 failed requests in 15 minutes.
  testfailed = {
    scope_resource_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Insights/components/appi-lira-dev-cin" # made by the app-insights module
    metric_namespace  = "microsoft.insights/components"
    metric_name       = "requests/failed"
    aggregation       = "Count"
    operator          = "GreaterThan"
    threshold         = 5
    description       = "Failed requests"
  }
}

# The queries read the AppRequests table of the workspace (filled by Application Insights).
# skip_query_validation is true because a new workspace holds no request data yet.
log_alerts = {
  testready = {
    scope_resource_id     = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.OperationalInsights/workspaces/log-lira-dev-cin" # made by the log-analytics module
    description           = "The /ready check is failing"
    severity              = 1
    query                 = <<-KQL
      AppRequests
      | where Url endswith "/ready" and Success == false
    KQL
    operator              = "GreaterThan"
    threshold             = 0
    skip_query_validation = true
  }
  test5xx = {
    scope_resource_id     = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.OperationalInsights/workspaces/log-lira-dev-cin"
    description           = "Server errors (HTTP 5xx)"
    query                 = <<-KQL
      AppRequests
      | where toint(ResultCode) >= 500
    KQL
    operator              = "GreaterThan"
    threshold             = 5
    skip_query_validation = true
  }
  testerrorrate = {
    scope_resource_id       = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.OperationalInsights/workspaces/log-lira-dev-cin"
    description             = "More than 5 percent of requests fail"
    query                   = <<-KQL
      AppRequests
      | summarize Total = sum(ItemCount), Failed = sumif(ItemCount, Success == false)
      | where Total > 0
      | project ErrorRate = 100.0 * Failed / Total
    KQL
    time_aggregation_method = "Maximum"
    metric_measure_column   = "ErrorRate"
    operator                = "GreaterThan"
    threshold               = 5
    skip_query_validation   = true
  }
}

tags = {
  Application           = "Lira Spaces"
  Environment           = "dev"
  Owner                 = "Varun"
  CostCenter            = "CC-Module-Test"
  CostCenterEnvironment = "CC-Module-Test"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  TerraformRoot         = "alerts"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
