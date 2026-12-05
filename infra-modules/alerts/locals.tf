locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "alerts"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by the names below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  action_group_name       = "ag-lira-${local.suffix}"
  action_group_short_name = "lira-${var.environment}" # shown in notifications; at most 12 characters

  # The ISO 8601 durations the alerts accept, in minutes, so preconditions can compare them.
  minutes = {
    PT1M = 1, PT5M = 5, PT10M = 10, PT15M = 15, PT30M = 30, PT45M = 45,
    PT1H = 60, PT2H = 120, PT3H = 180, PT6H = 360, PT12H = 720, P1D = 1440
  }

  # alert-lira-<key>-<env>-<region> for every alert key.
  metric_alert_names = { for key in keys(var.metric_alerts) : key => "alert-lira-${key}-${local.suffix}" }
  log_alert_names    = { for key in keys(var.log_alerts) : key => "alert-lira-${key}-${local.suffix}" }

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
