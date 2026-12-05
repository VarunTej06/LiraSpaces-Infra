# monitor-diagnostics

Creates diagnostic settings that send the resource logs and metrics of other Azure resources to the Log Analytics workspace.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-20 |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_monitor_diagnostic_setting.diagnostic_setting["<key>"]` | `diag-lira-<key>-<env>-cin` | One per target; destination Log Analytics only |

## Usage

Standalone, from this folder (local state). The `log-analytics` module must be applied first.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root (names and ids are passed in; the module has no data blocks):

```hcl
module "diagnostics" {
  source = "../infra-modules/monitor-diagnostics"

  subscription_id            = var.subscription_id
  environment                = var.environment
  log_analytics_workspace_id = module.log_analytics.id

  targets = {
    kv = {
      target_resource_id = module.key_vault.id
      log_categories     = ["AuditEvent"]
      metric_categories  = ["AllMetrics"]
    }
  }

  tags = local.common_tags

  # Uncommented once the module provider blocks are removed (Terraform forbids depends_on until then).
  # depends_on = [module.log_analytics, module.key_vault]
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `location_short` | Only `cin`. There is no `location` or `resource_group_name`: a setting belongs to its target | `string` | `"cin"` | no |
| `log_analytics_workspace_id` | Workspace resource id | `string` | none | yes |
| `targets` | key => `{ target_resource_id, log_categories, log_category_groups, metric_categories }`; at least one category per target | `map(object)` | none | yes |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `diagnostic_setting_ids` | Setting ids keyed like `targets` |

## Security

- Network exposure: none added.
- Identity and access: no roles assigned.
- Encryption and TLS: managed by Azure Monitor.
- Secrets: none. Resource logs can contain caller IPs and identities, so limit who reads the workspace.
- Roles the tester needs beyond Contributor on `rg-lira-dev-cin`: none, as long as every target and the workspace are in that resource group.

## Dependencies

A Log Analytics workspace (`log-analytics`, output `id`) and every target resource.

## Environment differences

prod may collect more categories. The module is the same.

## Tested

Not yet applied.

## Cost

The settings themselves are not what costs: the data they send is billed as Log Analytics ingestion and retention. `allLogs` and `AllMetrics` send the most.

## Known issues and open questions

- Category and group names differ per service and are checked only by Azure at `apply`. List them with `az monitor diagnostic-settings categories list --resource <resource id>`.
- Azure may refuse a setting that mixes `log_categories` and `log_category_groups`; use one of the two per target. Not verified.
- Azure limits the number of diagnostic settings per resource, and may refuse a second one sending the same category to the same workspace.
- The resource has no tags; `tags` is taken so every module call looks the same and the `Environment` precondition applies.
- `log_analytics_destination_type` is not set, so Azure chooses the table style (for many services the shared `AzureDiagnostics` table).
- azurerm 5.x registers no resource providers by default. The subscription owner must have `Microsoft.Insights` registered, otherwise `apply` fails (a guest with Contributor on one resource group cannot register it).
