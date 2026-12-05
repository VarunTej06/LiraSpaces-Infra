# alerts

Creates the action group that emails the team, and the metric and log query alerts that use it: `/ready` failures, 5xx and error rate.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-21 |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_monitor_action_group.action_group` | `ag-lira-<env>-cin` | Global; short name `lira-<env>`; email receivers with the common alert schema |
| `azurerm_monitor_metric_alert.metric_alert["<key>"]` | `alert-lira-<key>-<env>-cin` | One static condition on one resource |
| `azurerm_monitor_scheduled_query_rules_alert_v2.log_alert["<key>"]` | `alert-lira-<key>-<env>-cin` | Scheduled KQL query, auto-resolves |

## Usage

Standalone, from this folder (local state). Apply `log-analytics` and `app-insights` first, and set the receivers in your shell (`export TF_VAR_email_receivers='{"tester"="<your address>"}'`).

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root (names and ids are passed in; the module has no data blocks):

```hcl
module "alerts" {
  source = "../infra-modules/alerts"

  subscription_id     = var.subscription_id
  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  email_receivers     = var.email_receivers # a sensitive root variable, set with TF_VAR_email_receivers

  log_alerts = {
    ready = {
      scope_resource_id = module.log_analytics.id
      query             = "AppRequests | where Url endswith '/ready' and Success == false"
      operator          = "GreaterThan"
      threshold         = 0
    }
  }

  tags = local.common_tags

  # Uncommented once the module provider blocks are removed (Terraform forbids depends_on until then).
  # depends_on = [module.log_analytics, module.app_insights]
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | defaults | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `email_receivers` | name => address; sensitive; set only with `TF_VAR_email_receivers`; at least one | `map(string)` | none | yes |
| `metric_alerts` | key => `{ scope_resource_id, metric_namespace, metric_name, aggregation, operator, threshold, description, severity (2), frequency (PT5M), window_size (PT15M), dimensions }` | `map(object)` | `{}` | no |
| `log_alerts` | key => `{ scope_resource_id, query, operator, threshold, description, severity (2), time_aggregation_method (Count), metric_measure_column, evaluation_frequency (PT5M), window_duration (PT15M), evaluation_periods (1), minimum_failing_periods (1), skip_query_validation (false) }` | `map(object)` | `{}` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `action_group_id` | Action group id |
| `metric_alert_ids` | Metric alert ids by key |
| `log_alert_ids` | Log alert ids by key |

## Security

- Network exposure: none.
- Identity and access: no roles assigned. Anyone who can read the action group in Azure sees the addresses.
- Encryption and TLS: managed by Azure Monitor.
- Secrets: `email_receivers` is sensitive (hidden in plan output) and never committed or output. The addresses are still stored in state. Receiver names are shown, so use a first name or a role.
- Roles the tester needs beyond Contributor on `rg-lira-dev-cin`: none, as long as the watched resources and the workspace are in that group.

## Dependencies

An existing resource group, and every resource named in a `scope_resource_id`: usually `log-analytics` (output `id`) and `app-insights` (output `id`).

## Environment differences

prod would use real thresholds, severities and receivers. The module is the same.

## Tested

Not yet applied.

## Cost

Driven by the number of metric time series watched, and for log alerts by the number of rules and how often each runs (`evaluation_frequency`). Notifications are charged beyond the included amount.

## Known issues and open questions

- No alert has been deployed or fired yet. The test queries and thresholds are starting points: run each query on the workspace's Logs page.
- The `/ready` alert only sees requests the API records in Application Insights. If probe requests are filtered or sampled out, another signal is needed.
- A 5xx or restart alert on Container Apps can be a `metric_alerts` entry on the app's platform metrics once `container-apps` is deployed.
- Azure requires `evaluation_periods = 1` for a query that returns no time column (the test error rate query is one).
- With no data (app stopped, daily quota reached, telemetry blocked) these alerts stay quiet.
- A new email receiver gets a notice from Azure; mail filters may catch it.
- Using the same key in `metric_alerts` and `log_alerts` gives two alerts with the same name; use different keys.
- azurerm 5.x registers no resource providers by default. The subscription owner must have `Microsoft.Insights` registered, otherwise `apply` fails (a guest with Contributor on one resource group cannot register it).
