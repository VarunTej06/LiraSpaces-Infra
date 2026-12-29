# The Automation account. It runs the runbooks below on their schedules with its own
# system-assigned identity, so no password or key is stored anywhere.
resource "azurerm_automation_account" "automation_account" {
  name                = local.automation_account_name
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags

  # Basic is the only paid SKU (Free has no service guarantee); the first 500 job minutes a month cost nothing.
  sku_name = "Basic"

  # No account keys or agent registration keys: runbooks sign in with the managed identity.
  local_authentication_enabled = false

  # Private by default (DESIGN.md rule 27). Scheduled jobs run inside Azure and do not need public access.
  public_network_access_enabled = var.public_network_access_enabled

  identity {
    type = "SystemAssigned"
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

# The runbooks: the script text comes from the caller. Created and published, ready for a schedule.
resource "azurerm_automation_runbook" "runbook" {
  for_each = var.runbooks

  name                    = local.runbook_names[each.key]
  location                = var.location
  resource_group_name     = var.resource_group_name
  automation_account_name = azurerm_automation_account.automation_account.name
  runbook_type            = each.value.runbook_type
  description             = each.value.description
  content                 = each.value.content
  tags                    = local.tags

  # Keep the job log small (and the Log Analytics bill at zero): errors and output are still kept.
  log_progress = false
  log_verbose  = false

  lifecycle {
    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    # Azure reports a PowerShell72 runbook back as "PowerShell", which would replace it (and drop its schedule link) on every apply.
    ignore_changes = [tags["CreatedDate"], runbook_type]
  }
}

# The schedules: when a runbook may run.
# Holds each schedule's time of day: a change rebuilds the schedule, because its start_time is otherwise ignored.
resource "terraform_data" "schedule_time" {
  for_each = var.schedules

  input = each.value.time
}

resource "azurerm_automation_schedule" "schedule" {
  for_each = var.schedules

  name                    = local.schedule_names[each.key]
  resource_group_name     = var.resource_group_name
  automation_account_name = azurerm_automation_account.automation_account.name
  description             = each.value.description
  frequency               = each.value.frequency
  interval                = each.value.interval
  timezone                = each.value.timezone

  # First run two days after the plan, at the chosen time, with the time zone's fixed offset.
  start_time = "${local.first_run_date}T${each.value.time}:00${local.utc_offsets[each.value.timezone]}"

  # Only a weekly schedule has week days.
  week_days = each.value.frequency == "Week" ? each.value.week_days : null

  lifecycle {
    # The start time is only for the first run; without this every plan would move it forward.
    ignore_changes       = [start_time]
    replace_triggered_by = [terraform_data.schedule_time[each.key]]
  }
}

# The links: which runbook runs on which schedule, with which parameters.
resource "azurerm_automation_job_schedule" "job_schedule" {
  for_each = var.job_schedules

  resource_group_name     = var.resource_group_name
  automation_account_name = azurerm_automation_account.automation_account.name
  runbook_name            = azurerm_automation_runbook.runbook[each.value.runbook].name
  schedule_name           = azurerm_automation_schedule.schedule[each.value.schedule].name
  parameters              = each.value.parameters

  # Azure drops the link when a schedule is rebuilt, so make it again.
  lifecycle {
    replace_triggered_by = [azurerm_automation_schedule.schedule]
  }
}

# Roles of the account's identity (give the narrowest scope that works).
resource "azurerm_role_assignment" "role_assignment" {
  for_each = var.role_assignments

  scope                = each.value.scope
  role_definition_id   = each.value.role_definition_id
  role_definition_name = each.value.role_definition_name
  principal_id         = azurerm_automation_account.automation_account.identity[0].principal_id

  # The identity is a service principal created just before; skip the directory lookup race.
  principal_type = "ServicePrincipal"
}
