locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "automation-account"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by the names below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  automation_account_name = "aa-lira-${var.role}-${local.suffix}"

  # rb-lira-<key>-<env>-<region> and sch-lira-<key>-<env>-<region> for every key.
  runbook_names  = { for key in keys(var.runbooks) : key => "rb-lira-${key}-${local.suffix}" }
  schedule_names = { for key in keys(var.schedules) : key => "sch-lira-${key}-${local.suffix}" }

  # The time zones a schedule may use and their fixed offset from UTC (neither has daylight saving time).
  # Azure reads the offset in start_time together with the time zone.
  utc_offsets = {
    "Asia/Kolkata" = "+05:30"
    "UTC"          = "+00:00"
  }

  # The date of the first run: two days after the plan, so the start time is always in the future
  # (Azure needs at least 5 minutes ahead). The schedules ignore start_time afterwards.
  first_run_date = formatdate("YYYY-MM-DD", timeadd(plantimestamp(), "48h"))

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
