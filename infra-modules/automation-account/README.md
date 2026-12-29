# automation-account

Creates an Azure Automation account with a system-assigned identity, and the PowerShell runbooks, schedules and role assignments passed to it. Liraspaces uses it in dev to stop the PostgreSQL server every evening (the owner starts it by hand), because Azure Database for PostgreSQL has no autoscale and no scale to zero: a stopped server is the only way to stop the compute charge.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate and a plan pass; not applied |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_automation_account.automation_account` | `aa-lira-<role>-<env>-cin` | SKU `Basic` (the only paid SKU); system-assigned identity; local authentication off; public network access off |
| `azurerm_automation_runbook.runbook["<key>"]` | `rb-lira-<key>-<env>-cin` | PowerShell 7.2 by default; the script text comes from the caller; job logging off |
| `azurerm_automation_schedule.schedule["<key>"]` | `sch-lira-<key>-<env>-cin` | Day or Week; time of day in IST (or UTC); first run two days after the plan; `start_time` ignored later |
| `azurerm_automation_job_schedule.job_schedule["<key>"]` | (no name) | Links a runbook to a schedule, with lowercase parameters |
| `azurerm_role_assignment.role_assignment["<key>"]` | (generated) | Roles of the account's identity, on the scope the caller names |

## Usage

Not run on its own (decided 17 Dec 2026): this module has no provider block, so it is used from a root only (`liraspaces-dev`), whose provider holds the subscription. That lets the root put an active `depends_on` on the call. `env/terraform.tfvars` keeps test values for reference.

From a root (names and ids are passed in; the module has no data blocks). The dev root gives the identity a custom role that can only read, start and stop one server:

```hcl
module "automation_account" {
  depends_on = [module.postgresql]

  source = "../infra-modules/automation-account"

  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name

  runbooks = {
    dbstate = { content = file("${path.module}/runbooks/set-postgresql-state.ps1") }
  }
  schedules = {
    dbstop = { frequency = "Week", time = "21:00", week_days = ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"] }
  }
  job_schedules = {
    dbstop = { runbook = "dbstate", schedule = "dbstop", parameters = { serverresourceid = module.postgresql.id, action = "Stop" } }
  }
  role_assignments = {
    postgresql = { scope = module.postgresql.id, role_definition_id = azurerm_role_definition.psql_start_stop_role.role_definition_resource_id }
  }

  tags = local.common_tags
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | defaults | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `role` | Role word in the account name (`aa-lira-<role>-<env>-cin`) | `string` | `ops` | no |
| `public_network_access_enabled` | `false`: private only. `true`: module testing only, never in prod | `bool` | `false` | no |
| `runbooks` | key => `{ content, runbook_type (PowerShell72), description }` | `map(object)` | `{}` | no |
| `schedules` | key => `{ frequency (Day or Week), time (HH:MM), interval (1), week_days, timezone (Asia/Kolkata or UTC), description }` | `map(object)` | `{}` | no |
| `job_schedules` | key => `{ runbook, schedule, parameters }`; parameter names lowercase | `map(object)` | `{}` | no |
| `role_assignments` | key => `{ scope, role_definition_id or role_definition_name }` for the account's identity | `map(object)` | `{}` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id`, `name` | The Automation account |
| `principal_id` | Object id of the account's identity (an identifier, not a secret) |
| `runbook_ids` | Runbook ids, keyed like `var.runbooks` |
| `schedule_ids` | Schedule ids, keyed like `var.schedules` |

## Security

- Network exposure: public network access off by default; scheduled jobs run inside Azure and do not need it. Webhooks and the portal's job views from the internet are refused until a private endpoint exists. If the first apply is refused because of this, set `public_network_access_enabled = true` for the test only, never in prod.
- Identity and access: a system-assigned identity; the caller grants it roles. Give the narrowest scope and a custom role where a built-in one is too wide (the dev root uses read, start and stop on one server).
- Encryption and TLS: Azure's defaults (HTTPS only).
- Secrets: none. Local authentication (account and agent keys) is off; runbooks sign in with the managed identity. Parameters are plain text, so never pass a secret as a parameter.

## Dependencies

The resource group (passed in by name) and whatever the roles point at, for example the PostgreSQL server from `postgresql-flexible`. A role must exist before the schedule's first run.

## Environment differences

Dev only for now: the dev root calls it with `create_db_schedule`. Prod keeps its database always on and does not call it.

## Tested

| | |
|---|---|
| Date | 2026-12-17 |
| Resource group | not applied |
| Result | `terraform plan` of the module in a scratch wrapper: 6 to add, start time `2026-12-19T09:00:00+05:30`, private, `Basic`, local authentication off |
| Checks | fmt, validate; tflint, trivy, checkov not installed |

## Cost

The account and the schedules cost nothing. Azure bills job run time only, and the first 500 minutes a month are free: a start and a stop job take about 1 to 3 minutes each, so one job a day uses about 90 minutes. Beyond the free minutes the price is about $0.002 a minute (check the Azure pricing page for the current figure). The saving is the point: the dev database stopped for 12 hours a day saves about Rs 275 a day.

## Known issues and open questions

- Azure Database for PostgreSQL has no scale to zero; a stopped server still bills for its storage.
- A stopped server refuses changes: start it by hand before `terraform apply` on the root.
- Azure restarts a server stopped by hand after 7 days. The daily evening stop catches that, because the runbook stops a Ready server whatever the reason it is running.
- The `Basic` SKU is the only paid one and conflicts with the "never Basic or Free" wording of rule 27: DESIGN.md records it as an agreed exception, to be confirmed in review.
- Not applied yet: the first apply may show that a private account refuses a call; see Security.

Changing a schedule's `time` rebuilds that schedule and its job links (`terraform_data.schedule_time`); the first run is then two days after the plan. A change to `week_days` or `frequency` alone updates in place.
