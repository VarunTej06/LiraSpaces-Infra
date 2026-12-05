# log-analytics

Creates the Log Analytics workspace of an environment. Application Insights, diagnostic settings, Container Apps and alerts send their data to it or read from it.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-18 |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_log_analytics_workspace.log_analytics_workspace` | `log-lira-<env>-cin` | `PerGB2018`, retention 30 days by default, shared keys off, public ingestion and query off |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`):

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root (names and ids are passed in; the module has no data blocks):

```hcl
module "log_analytics" {
  source = "../infra-modules/log-analytics"

  subscription_id     = var.subscription_id
  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  retention_in_days   = 30
  daily_quota_gb      = 1
  tags                = local.common_tags

  # Uncommented once the module provider blocks are removed (Terraform forbids depends_on until then).
  # depends_on = [data.azurerm_resource_group.resource_group]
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
| `sku` | Only `PerGB2018` | `string` | `"PerGB2018"` | no |
| `retention_in_days` | 30 to 730 | `number` | `30` | no |
| `daily_quota_gb` | Daily ingestion cap in GB; `-1` = no limit | `number` | `-1` | no |
| `local_authentication_enabled` | Allow workspace shared keys | `bool` | `false` | no |
| `public_network_access_enabled` | Public ingestion and query | `bool` | `false` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the workspace |
| `name` | Workspace name |
| `workspace_id` | Workspace (customer) GUID |

## Security

- Network exposure: public ingestion and query are off by default. This project has no Azure Monitor Private Link Scope yet, so with the default, logs sent over the public network and queries from a laptop are refused. The test tfvars turns public access on.
- Identity and access: shared keys off (`local_authentication_enabled = false`). No roles are assigned.
- Encryption and TLS: encrypted at rest with Microsoft-managed keys.
- Secrets: none created or output. The shared keys are never output, but as attributes of the resource they are held in state.
- Roles the tester needs beyond Contributor on `rg-lira-dev-cin`: none.

## Dependencies

An existing resource group. Nothing else.

## Environment differences

prod would use a longer `retention_in_days` and no (or a higher) `daily_quota_gb`. The module is the same.

## Tested

Not yet applied.

## Cost

Driven by the GB ingested per day, plus retention beyond the included period. `daily_quota_gb` caps ingestion.

## Known issues and open questions

- Container Apps: the `container-apps` module uses the `azure-monitor` log destination, so its logs arrive through a `monitor-diagnostics` target on the environment and need no workspace shared key. Not verified by deploying.
- Not verified: whether log query alerts (the `alerts` module) work while public query access is off.
- `destroy` soft-deletes the workspace (the provider default). Creating the same name again in the same resource group may recover the old workspace and its data.
- Once the daily quota is reached, later data of that day is not collected, so log alerts see nothing.
- azurerm 5.x registers no resource providers by default. The subscription owner must have `Microsoft.OperationalInsights` registered, otherwise `apply` fails (a guest with Contributor on one resource group cannot register it).
