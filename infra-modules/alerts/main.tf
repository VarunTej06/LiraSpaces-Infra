# The action group: who is told when any alert below fires. Action groups are a global service,
# so no location is set.
resource "azurerm_monitor_action_group" "action_group" {
  name                = local.action_group_name
  resource_group_name = var.resource_group_name
  short_name          = local.action_group_short_name
  tags                = local.tags

  # One email receiver per entry. The names (keys) may be shown; the addresses stay sensitive,
  # so we loop over the names only and look each address up.
  dynamic "email_receiver" {
    for_each = toset(nonsensitive(keys(var.email_receivers)))
    content {
      name                    = email_receiver.value
      email_address           = var.email_receivers[email_receiver.value]
      use_common_alert_schema = true # one payload shape for every alert type
    }
  }

  lifecycle {
    # The Environment tag must agree with the environment in the name, so a wrong tag is caught at plan.
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# Metric alerts: watch a platform metric of one resource.
resource "azurerm_monitor_metric_alert" "metric_alert" {
  for_each = var.metric_alerts

  name                = local.metric_alert_names[each.key]
  resource_group_name = var.resource_group_name
  scopes              = [each.value.scope_resource_id]
  description         = each.value.description
  severity            = each.value.severity
  frequency           = each.value.frequency   # how often it is checked
  window_size         = each.value.window_size # how far back each check looks
  tags                = local.tags

  criteria {
    metric_namespace = each.value.metric_namespace
    metric_name      = each.value.metric_name
    aggregation      = each.value.aggregation
    operator         = each.value.operator
    threshold        = each.value.threshold

    # Optional filters on the metric, e.g. only the status code category 5xx.
    dynamic "dimension" {
      for_each = each.value.dimensions
      content {
        name     = dimension.key
        operator = "Include"
        values   = dimension.value
      }
    }
  }

  action {
    action_group_id = azurerm_monitor_action_group.action_group.id
  }

  # Explicit order: the action group first, even though action_group_id already references it.
  depends_on = [azurerm_monitor_action_group.action_group]

  lifecycle {
    # Each check must look back at least as far as the gap to the previous check.
    precondition {
      condition     = local.minutes[each.value.window_size] >= local.minutes[each.value.frequency]
      error_message = "Metric alert '${each.key}': window_size must not be shorter than frequency."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# Log alerts: run a query on a schedule and fire on its result (/ready failures, 5xx, error rate).
resource "azurerm_monitor_scheduled_query_rules_alert_v2" "log_alert" {
  for_each = var.log_alerts

  name                = local.log_alert_names[each.key]
  location            = var.location
  resource_group_name = var.resource_group_name
  scopes              = [each.value.scope_resource_id]
  description         = each.value.description
  severity            = each.value.severity
  tags                = local.tags

  evaluation_frequency    = each.value.evaluation_frequency # how often the query runs
  window_duration         = each.value.window_duration      # how far back each run looks
  auto_mitigation_enabled = true                            # closes the alert when the condition clears
  skip_query_validation   = each.value.skip_query_validation

  criteria {
    query                   = each.value.query
    time_aggregation_method = each.value.time_aggregation_method
    metric_measure_column   = each.value.metric_measure_column # null when counting rows
    operator                = each.value.operator
    threshold               = each.value.threshold

    # Fire only after enough of the recent runs breached the threshold (default: 1 of 1).
    failing_periods {
      minimum_failing_periods_to_trigger_alert = each.value.minimum_failing_periods
      number_of_evaluation_periods             = each.value.evaluation_periods
    }
  }

  action {
    action_groups = [azurerm_monitor_action_group.action_group.id]
  }

  # Explicit order: the action group first, even though action_groups already references it.
  depends_on = [azurerm_monitor_action_group.action_group]

  lifecycle {
    # "Count" counts the returned rows; every other method needs the column that holds the number.
    precondition {
      condition     = (each.value.time_aggregation_method == "Count") == (each.value.metric_measure_column == null)
      error_message = "Log alert '${each.key}': give metric_measure_column for Average, Maximum, Minimum or Total, and leave it out for Count."
    }

    # Azure limits the total look-back (window x periods) to between the run interval and 48 hours.
    precondition {
      condition = (
        local.minutes[each.value.window_duration] * each.value.evaluation_periods >= local.minutes[each.value.evaluation_frequency] &&
        local.minutes[each.value.window_duration] * each.value.evaluation_periods <= 2880
      )
      error_message = "Log alert '${each.key}': window_duration x evaluation_periods must be at least evaluation_frequency and at most 48 hours."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}
