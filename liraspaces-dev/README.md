# liraspaces-dev

The dev environment. Its own code and its own state (`tfstate-dev` container, `liraspaces.tfstate`). It reads the resource group made by `liraspaces-foundation` with a data block and calls the service modules. It holds the attachments storage account `saliraattachdevcin` and the attachment malware-scan pipeline (ADR-0016).

## Order

1. `lira-state-bootstrap` applied (the state account exists).
2. `liraspaces-foundation` applied for dev (`rg-lira-dev-cin` exists).
3. This folder.

## Run it

```
az login
terraform init
terraform plan  -var-file=env/terraform.tfvars
terraform apply -var-file=env/terraform.tfvars
```

`backend.tf` holds every backend value, so `init` needs no arguments.

## What is here

| Item | Created by | Notes |
|---|---|---|
| `data.azurerm_resource_group.resource_group` | data block | `rg-lira-dev-cin` from the foundation |
| `data.azurerm_subnet.func_subnet` | data block | `snet-lira-func-dev-cin` from the foundation (Function VNet integration) |
| `module.attachments_storage` | `infra-modules/storage-account` | `saliraattachdevcin`, containers `attachments` and `quarantine`, private, Entra-only; no rule deletes blobs |
| `module.function_storage` | `infra-modules/storage-account` | `salirafuncdevcin`, private, no shared keys; queues, dead-letter and Function containers |
| `module.event_grid` | `infra-modules/event-grid` | `evgt-lira-scan-dev-cin`, queues `scan-results` and `scan-results-poison`, container `scan-deadletter`, the event subscription (when `create_scan_subscription` is true) |
| `module.defender_storage` | `infra-modules/defender-storage` | Defender for Storage malware scanning on the attachments account only, publishing to the topic |
| `module.log_analytics`, `module.app_insights` | `log-analytics`, `app-insights` | `log-lira-dev-cin` (1 GB a day cap), `appi-lira-dev-cin` |
| `module.function_app` | `infra-modules/function-app` (`sku_name = "FC1"`) | `func-lira-scan-dev-cin`, Flex Consumption, Node 22, private, VNet-integrated |
| `azurerm_role_assignment.function_role_assignment`, `.event_grid_role_assignment` | root | The roles below |
| `module.alerts` | `infra-modules/alerts` | Action group, dead-letter metric alert, Function failure log alert |

### Scan flow

Upload to `attachments` -> Defender for Storage scans -> Event Grid topic -> queue `scan-results` (poison queue `scan-results-poison`) -> the Function quarantines malicious blobs to `quarantine`.

### Roles made in this root

| Identity | Role | Scope |
|---|---|---|
| Function | Storage Blob Data Owner | `salirafuncdevcin` (account) |
| Function | Storage Queue Data Reader, Storage Queue Data Message Processor | queue `scan-results` (queue scope `<account id>/queueServices/default/queues/<name>`) |
| Function | Storage Queue Data Message Sender | queue `scan-results-poison` |
| Function | Storage Blob Data Contributor | containers `attachments` and `quarantine` on `saliraattachdevcin` |
| Event Grid topic | Storage Queue Data Message Sender | queue `scan-results` |
| Event Grid topic | Storage Blob Data Contributor | container `scan-deadletter` |

### Two-step apply (the subscription needs the topic roles first)

1. Apply with `create_scan_subscription = false` (the default in `env/terraform.tfvars`). This makes everything and the roles, but not the event subscription.
2. Wait a few minutes for the roles, set `create_scan_subscription = true` and apply again.

### Before the pipeline works

- `api_base_url` and `scan_api_audience` are placeholders in `env/terraform.tfvars`: the owner sets the real public https address and the Entra Application ID URI.
- Set `$env:TF_VAR_alert_email_receivers = '{"name":"address"}'` (never committed).
- The Function gets no Application Insights connection string yet (`app-insights` outputs none; its ingestion is private with no private link). The Function failure alert therefore stays silent until telemetry flows.
- Private access is not finished: the storage accounts and the Function have no private endpoints yet, and Event Grid delivery to a storage account with public access off relies on the `AzureServices` firewall bypass. Whether Defender can publish to a topic with public access off is unconfirmed (see the event-grid README).
- Alerts left for later: poison queue depth (the storage queue metric has no per-queue filter).

The VNet and client config data blocks are added when a module needs them.

## Inputs

| Name | Description | Default |
|---|---|---|
| `environment` | Always `dev` | `dev` |
| `cors_allowed_origins` | Site addresses for storage CORS | `[]` |
| `attachments_public_network_access` | `Enabled` or `Disabled` | `Disabled` |
| `allowed_ip_addresses` | Firewall IPs, passed as `TF_VAR_allowed_ip_addresses` (never committed) | `[]` |
| `subscription_id` | Subscription id (not a secret) | in `env/terraform.tfvars` |
| `create_scan_subscription` | Create the Event Grid subscription (second apply) | `false` |
| `malware_scanning_cap_gb_per_month` | Defender scan cap, GB a month (`-1` unlimited) | `100` |
| `api_base_url` | Public https address of the API (placeholder in tfvars) | none |
| `scan_api_audience` | Application ID URI of the API's Entra app (placeholder in tfvars) | none |
| `alert_email_receivers` | Alert receivers, `name => address`; `TF_VAR_alert_email_receivers`, sensitive | none |
| `tags` | Base tags (cost centre `CC-Dev`, purpose, contacts, criticality) | in `env/terraform.tfvars` |

## Outputs

`attachments_storage_account_name`, `attachments_storage_account_id`, `function_storage_account_name`, `event_grid_topic_name`, `function_app_name`, `action_group_id`.
