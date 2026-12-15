# liraspaces-dev

The dev environment. Its own code and its own state (`tfstate-dev` container, `liraspaces.tfstate`). It reads the resource group made by `liraspaces-foundation` with a data block and calls the service modules. It wires the whole dev environment, all private: storage, the attachment malware-scan pipeline (ADR-0016), monitoring, Key Vault, registry, PostgreSQL, private endpoints, Container Apps, a deployment VM and alerts.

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
| `data.azurerm_client_config.current`, `data.azurerm_virtual_network.virtual_network` | data blocks | tenant and caller ids; `vnet-lira-dev-cin` |
| `data.azurerm_subnet.*_subnet` (`pe`, `cae`, `vm`, `func`) | data blocks | `snet-lira-<key>-dev-cin` from the foundation |
| `module.attachments_storage` | `infra-modules/storage-account` | `saliraattachdevcin`, containers `attachments` and `quarantine`, private, Entra-only; no rule deletes blobs |
| `module.function_storage` | `infra-modules/storage-account` | `salirafuncdevcin`, private, no shared keys; queues, dead-letter and Function containers |
| `module.event_grid` | `infra-modules/event-grid` | `evgt-lira-scan-dev-cin`, queues `scan-results` and `scan-results-poison`, container `scan-deadletter`, the event subscription (when `create_scan_subscription` is true) |
| `module.defender_storage` | `infra-modules/defender-storage` | Defender for Storage malware scanning on the attachments account only, publishing to the topic |
| `module.log_analytics`, `module.app_insights` | `log-analytics`, `app-insights` | `log-lira-dev-cin` (1 GB a day cap), `appi-lira-dev-cin` (public ingestion and local auth ON in dev; connection string stored in Key Vault) |
| `module.key_vault` | `infra-modules/key-vault` | `kv-lira-dev-cin`, private, purge protection off in dev; the caller gets Secrets Officer |
| `module.identity` | `infra-modules/identity` | `id-lira-api-dev-cin` with Key Vault Secrets User and Blob Data Contributor (attachments) |
| `module.container_registry` | `infra-modules/container-registry` | `acrliradevcin`, Premium, private; AcrPull for the identity |
| `module.postgresql` | `infra-modules/postgresql-flexible` | `psql-lira-dev-cin`, Burstable B1ms, PostgreSQL 16, private; the password is generated and kept in Key Vault |
| `module.private_dns_zone`, `module.private_endpoint` | `private-dns-zone`, `private-endpoint` | Five privatelink zones; endpoints for Key Vault, registry, PostgreSQL and the two storage accounts (blob, queue) |
| `module.monitor_diagnostics` | `infra-modules/monitor-diagnostics` | Key Vault, PostgreSQL and registry logs and metrics to Log Analytics |
| `module.container_apps` | `infra-modules/container-apps` | `cae-lira-dev-cin` (internal); `ca-lira-web` and `ca-lira-api` only when `create_container_apps` is true |
| `module.virtual_machine` | `infra-modules/virtual-machine` | `vm-lira-agent-dev-cin`, no public address; pushes images (AcrPush) |
| `module.function_app` | `infra-modules/function-app` (`sku_name = "FC1"`) | `func-lira-scan-dev-cin`, Flex Consumption, Node 22, private, VNet-integrated |
| `azurerm_role_assignment.function_role_assignment`, `.event_grid_role_assignment` | root | The roles below |
| `module.alerts` | `infra-modules/alerts` | Action group, dead-letter and PostgreSQL CPU metric alerts, Function failure and API 5xx log alerts |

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

### Apply order

Everything is private, so Terraform cannot write Key Vault secrets, queues or containers from a laptop. Three switches control the order:

1. **Bootstrap apply from a laptop:** `bootstrap_public_access = true` and `TF_VAR_allowed_ip_addresses='["<ip>"]'`. Key Vault and the two storage accounts accept that IP only. Also set `TF_VAR_vm_admin_ssh_public_key` and `TF_VAR_alert_email_receivers`. `create_scan_subscription = false` and `create_container_apps = false`.
2. Wait a few minutes for the roles, set `create_scan_subscription = true` and apply again.
3. Push the images from the VM (`az login --identity`, `az acr login`, `docker push acrliradevcin.azurecr.io/lira-api:dev` and `lira-web:dev`), then set `create_container_apps = true` and apply.
4. Later runs of Terraform must come from inside the VNet (the VM) once `bootstrap_public_access` is false again: a refresh reads Key Vault secrets over the data plane.

### Before the pipeline works

- `api_base_url` and `scan_api_audience` are placeholders in `env/terraform.tfvars`: the owner sets the real public https address and the Entra Application ID URI.
- Set `$env:TF_VAR_alert_email_receivers = '{"name":"address"}'` (never committed).
- The Function gets no Application Insights connection string yet (the module takes it as plain text, which would land in state). The Function failure alert stays silent until telemetry flows. The API gets it from Key Vault.
- Event Grid delivery to a storage account with public access off relies on the `AzureServices` firewall bypass. Whether Defender can publish to a topic with public access off is unconfirmed (see the event-grid README).
- The Container Apps environment is internal: the apps are reachable from the VNet only (Front Door Standard cannot reach them: open decision in DESIGN.md). Image names and ports: `lira-web` and `lira-api` on port 3000 (`locals.tf`).
- Application Insights private link scope is future scope.
- Alerts left for later: poison queue depth (the storage queue metric has no per-queue filter).

## Inputs

| Name | Description | Default |
|---|---|---|
| `environment` | Always `dev` | `dev` |
| `cors_allowed_origins` | Site addresses for storage CORS | `[]` |
| `bootstrap_public_access` | Allow `allowed_ip_addresses` through the Key Vault and storage firewalls, for a laptop apply | `false` |
| `allowed_ip_addresses` | Firewall IPs, passed as `TF_VAR_allowed_ip_addresses` (never committed) | `[]` |
| `subscription_id` | Subscription id (not a secret) | in `env/terraform.tfvars` |
| `vm_size`, `vm_admin_ssh_public_key` | Deployment VM size and SSH public key (`TF_VAR_vm_admin_ssh_public_key`) | `Standard_B2s`, none |
| `create_container_apps`, `web_image_tag`, `api_image_tag` | Make the two apps once the images are pushed | `false`, `dev`, `dev` |
| `create_scan_subscription` | Create the Event Grid subscription (second apply) | `false` |
| `malware_scanning_cap_gb_per_month` | Defender scan cap, GB a month (`-1` unlimited) | `100` |
| `api_base_url` | Public https address of the API (placeholder in tfvars) | none |
| `scan_api_audience` | Application ID URI of the API's Entra app (placeholder in tfvars) | none |
| `alert_email_receivers` | Alert receivers, `name => address`; `TF_VAR_alert_email_receivers`, sensitive | none |
| `tags` | Base tags (cost centre `CC-Dev`, purpose, contacts, criticality) | in `env/terraform.tfvars` |

## Outputs

`attachments_storage_account_name`, `attachments_storage_account_id`, `function_storage_account_name`, `event_grid_topic_name`, `function_app_name`, `action_group_id`, `scan_function_principal_id`, `key_vault_name`, `container_registry_login_server`, `postgresql_server_name`, `container_apps_environment_name`, `app_insights_name`, `virtual_machine_name`, `app_identity_client_id`.
