# A Web Application Firewall (WAF) policy for Front Door: rules that inspect each web request.
# The policy does nothing on its own; the front-door module attaches it to an endpoint.
resource "azurerm_cdn_frontdoor_firewall_policy" "firewall_policy" {
  name                = local.name
  resource_group_name = var.resource_group_name
  sku_name            = var.sku_name # must be the same as the Front Door profile's
  mode                = var.mode
  tags                = local.tags

  # One custom_rule block per entry of var.custom_rules.
  dynamic "custom_rule" {
    for_each = var.custom_rules

    content {
      name                           = custom_rule.key
      priority                       = custom_rule.value.priority
      type                           = custom_rule.value.type
      action                         = custom_rule.value.action
      enabled                        = custom_rule.value.enabled
      rate_limit_threshold           = custom_rule.value.rate_limit_threshold
      rate_limit_duration_in_minutes = custom_rule.value.rate_limit_duration_in_minutes

      # All conditions of a rule must match for its action to apply.
      dynamic "match_condition" {
        for_each = custom_rule.value.match_conditions

        content {
          match_variable     = match_condition.value.match_variable
          operator           = match_condition.value.operator
          match_values       = match_condition.value.match_values
          selector           = match_condition.value.selector
          negation_condition = match_condition.value.negation_condition
          transforms         = match_condition.value.transforms
        }
      }
    }
  }

  # One managed_rule block per Microsoft rule set (Premium only).
  dynamic "managed_rule" {
    for_each = var.managed_rules

    content {
      type    = managed_rule.key
      version = managed_rule.value.version
      action  = managed_rule.value.action
    }
  }

  lifecycle {
    # Azure refuses managed rule sets on the Standard SKU; say so at plan instead of failing at apply.
    precondition {
      condition     = length(var.managed_rules) == 0 || var.sku_name == "Premium_AzureFrontDoor"
      error_message = "managed_rules need sku_name = Premium_AzureFrontDoor."
    }

    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}
