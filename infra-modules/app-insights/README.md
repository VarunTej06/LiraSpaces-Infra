# app-insights

Creates workspace-based Application Insights for the API's traces, requests and metrics, and can store its connection string in Key Vault.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-19 |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_application_insights.application_insights` | `appi-lira-<env>-cin` | Type `web`, workspace-based, local authentication off, public endpoints off, IPs masked |
| `azurerm_key_vault_secret.connection_string_secret[0]` | `appinsights-connection-string` | Only when `write_connection_string_secret = true`; value written with `value_wo`; at most 15 tags |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The `log-analytics` module must be applied first.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

To also test the Key Vault secret: first apply the `key-vault` module with its test tfvars (it creates `kv-lira-dev-99-cin`, the vault in `key_vault_id`), give yourself `Key Vault Secrets Officer` on it, let your machine through its firewall, then set `write_connection_string_secret = true`. Destroy this module before the vault.

From a root (names and ids are passed in; the module has no data blocks):

```hcl
module "app_insights" {
  source = "../infra-modules/app-insights"

  subscription_id            = var.subscription_id
  environment                = var.environment
  resource_group_name        = data.azurerm_resource_group.resource_group.name
  log_analytics_workspace_id = module.log_analytics.id

  write_connection_string_secret = true
  key_vault_id                   = module.key_vault.id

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
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | defaults | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `log_analytics_workspace_id` | Workspace resource id | `string` | none | yes |
| `local_authentication_enabled` | Allow connection-string-only ingestion | `bool` | `false` | no |
| `public_network_access_enabled` | Public ingestion and query | `bool` | `false` | no |
| `write_connection_string_secret` | Write the secret | `bool` | `false` | no |
| `key_vault_id` | Vault for the secret (needed when the flag is true, a precondition) | `string` | `null` | no |
| `connection_string_secret_version` | Raise to rewrite the secret | `number` | `1` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id |
| `name` | Name |
| `connection_string_secret_id` | Versionless secret URI, `null` when not stored |

## Security

- Network exposure: public ingestion and query are off by default. There is no Azure Monitor Private Link Scope yet, so apps cannot send telemetry over the public network until `public_network_access_enabled = true` (as in the test tfvars) or private link exists.
- Identity and access: local authentication is off by default. The app then needs Microsoft Entra authentication in its telemetry SDK and the role `Monitoring Metrics Publisher` on this resource (assigned by the root, not here). Set `local_authentication_enabled = true` if the app uses only the connection string.
- Encryption and TLS: managed by Azure Monitor.
- Secrets: the connection string is never output. The secret resource uses a write-only value, but `azurerm_application_insights` itself keeps `connection_string` and `instrumentation_key` in state, so access to state is still access to secrets.
- The secret carries only the 12 required caller tags and the module's 3: Key Vault allows 15 tags per secret, so `DataClassification` and other extra keys are left off it.
- Roles the tester needs beyond Contributor on `rg-lira-dev-cin`: none for Application Insights alone. With the Key Vault secret: `Key Vault Secrets Officer` on the vault (and network access to the vault through its firewall or the VNet).

## Dependencies

A Log Analytics workspace (`log-analytics`, output `id`). Optionally a Key Vault with RBAC authorization (`key-vault`, output `id`).

## Environment differences

None in the module. The root decides public access and local authentication.

## Tested

Not yet applied.

## Cost

Telemetry is billed as Log Analytics ingestion and retention in the workspace, so the volume the app sends drives it. The Key Vault secret adds only per-operation charges.

## Known issues and open questions

- The flag `write_connection_string_secret` exists because `count` cannot depend on a `key_vault_id` that is only known after apply.
- If Application Insights is replaced, raise `connection_string_secret_version`, otherwise the secret keeps the old value.
- Azure may add its own Smart Detection rule and action group (`Application Insights Smart Detection`) to the resource group. Terraform state does not hold the action group; check the portal after `destroy` and delete only what your test created.
- The daily data cap of Application Insights is left at the provider default; the workspace `daily_quota_gb` is the cost guard.
- azurerm 5.x registers no resource providers by default. The subscription owner must have `Microsoft.Insights` registered, otherwise `apply` fails (a guest with Contributor on one resource group cannot register it).
