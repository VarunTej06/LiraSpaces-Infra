# defender-storage

Turns on Microsoft Defender for Storage malware scanning for ONE storage account (the attachments account), never subscription-wide. Every blob uploaded is scanned; the app's Function reads the result and quarantines infected files.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Draft: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_security_center_storage_defender.storage_defender` | none | The resource has no name and no tags in Azure. It is a setting on the storage account (`.../providers/Microsoft.Security/defenderForStorageSettings/current`). Defender's own soft delete of malicious blobs is not enabled. |

Because there is no name and no tags, the module has no `location`, `location_short` or `tags` variables. `environment` is kept for one check: the account name in `storage_account_id` must end with `<environment>cin` (a precondition).

## Usage

Standalone, from this folder (local state; the account must already exist):

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root (an environment folder passes the id in; the module has no data blocks):

```hcl
module "defender_storage" {
  source             = "../infra-modules/defender-storage"
  subscription_id    = var.subscription_id
  environment        = var.environment
  storage_account_id = module.storage_account.id # the attachments account only

  malware_scanning_cap_gb_per_month = 100

  # Uncommented once the module provider blocks are removed (DESIGN.md section 2).
  # depends_on = [module.storage_account]
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared`; checked against the account name | `string` | none | yes |
| `storage_account_id` | Id of the one storage account to scan | `string` | none | yes |
| `malware_scanning_on_upload_enabled` | Scan blobs on upload | `bool` | `true` | no |
| `malware_scanning_cap_gb_per_month` | GB scanned per month at most; whole number >= 1, or -1 for unlimited | `number` | `100` | no |
| `scan_results_event_grid_topic_id` | Event Grid topic id for scan results, or `null` | `string` | `null` | no |
| `sensitive_data_discovery_enabled` | Sensitive data discovery (extra cost) | `bool` | `false` | no |
| `override_subscription_settings_enabled` | Account settings override the subscription plan | `bool` | `true` | no |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the Defender for Storage setting |

## Security

- Network exposure: none (a setting, not a network resource).
- Identity and access: turning it on needs Security Admin or Owner on the storage account's scope. Contributor is not enough, so the owner applies this module (testers cannot).
- Scan results: each blob gets the blob index tag `Malware Scanning scan result` (for example `No threats found` or `Malicious`). If `scan_results_event_grid_topic_id` is set, an Event Grid event of type `Microsoft.Security.MalwareScanningResult` is also sent for every scan; the app's Function can subscribe to quarantine malicious blobs.
- Encryption and TLS: not applicable.
- Secrets: none.

## Dependencies

The storage account (`storage-account` module) must exist first. Optionally an Event Grid topic for the results.

Use this module only for the attachments account. Do not point it at other accounts: it is billed per account.

## Environment differences

None in the module. Dev may use a lower cap or leave it off; prod uses the cap the owner decides.

## Tested

| | |
|---|---|
| Date | not yet |
| Resource group | rg-lira-dev-cin |
| Result | not yet applied (needs Security Admin or Owner) |
| Checks | fmt, validate |

## Cost

Per storage account per month, about 10 USD, plus about 0.15 USD per GB scanned (figures to be verified against current Azure pricing). `malware_scanning_cap_gb_per_month` limits only the per-GB part, not the monthly fee. Sensitive data discovery adds cost.

## Known issues and open questions

- Verify the pricing figures above.
- `override_subscription_settings_enabled = true` is needed when the subscription has no Defender for Storage plan; with it the setting applies to this account only.
