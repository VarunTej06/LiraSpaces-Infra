subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names only, no secrets).
environment         = "dev"
resource_group_name = "rg-lira-dev-cin" # the dev resource group made by the owner

sku_name = "Standard_AzureFrontDoor" # cheapest; use the same value in the front-door module
mode     = "Prevention"

# Example rule: block a client IP that sends more than 100 requests in one minute.
custom_rules = {
  ratelimit = {
    priority                       = 100
    type                           = "RateLimitRule"
    action                         = "Block"
    rate_limit_threshold           = 100
    rate_limit_duration_in_minutes = 1
    match_conditions = [
      {
        match_variable = "RequestUri"
        operator       = "Contains"
        match_values   = ["/"] # every request address contains "/", so every request is counted
      }
    ]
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
  TerraformRoot         = "waf-policy"
  Purpose               = "Module standalone test"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "low"
}
