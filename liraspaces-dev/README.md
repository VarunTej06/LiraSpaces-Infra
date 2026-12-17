# liraspaces-dev

The dev environment. Its own code and its own state (`tfstate-dev` container, `liraspaces.tfstate`). It reads the resource group made by `liraspaces-foundation` with a data block and calls the service modules. It wires the whole dev environment: only the database has a private endpoint (DESIGN.md, 17 Dec 2026, cost); Key Vault and the storage accounts take traffic from any address with Entra authentication only, and the web tier is public. Storage, the attachment malware-scan pipeline (ADR-0016), monitoring, Key Vault, registry, PostgreSQL, private endpoints, Container Apps, a deployment VM and alerts.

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
| `module.attachments_storage` | `infra-modules/storage-account` | `saliraattachdevcin`, containers `attachments` and `quarantine`; public network access Enabled with firewall default Allow (browsers use short-lived links; Entra-only, no shared keys, TLS 1.2, private endpoint kept); CORS only `https://<web_custom_domain>` (GET, HEAD, PUT; headers `content-type` and `x-ms-*`); no rule deletes blobs |
| `module.function_storage` | `infra-modules/storage-account` | `salirafuncdevcin`, private, no shared keys; queues, dead-letter and Function containers |
| `module.event_grid` | `infra-modules/event-grid` | `evgt-lira-scan-dev-cin`, queues `scan-results` and `scan-results-poison`, container `scan-deadletter`, the event subscription (when `create_scan_subscription` is true) |
| `module.defender_storage` | `infra-modules/defender-storage` | Defender for Storage malware scanning on the attachments account only, publishing to the topic |
| `module.log_analytics`, `module.app_insights` | `log-analytics`, `app-insights` | `log-lira-dev-cin` (1 GB a day cap), `appi-lira-dev-cin` (public ingestion and local auth ON in dev; connection string stored in Key Vault) |
| `module.key_vault` | `infra-modules/key-vault` | `kv-lira-dev-cin`, public with the firewall open while `kv` is not in `private_endpoint_keys` (dev; Entra and RBAC only, every request needs a token and a role), purge protection off in dev; the caller gets Secrets Officer |
| `module.identity` | `infra-modules/identity` | `id-lira-api-dev-cin` with Key Vault Secrets User and Blob Data Contributor (attachments) |
| `module.container_registry` | `infra-modules/container-registry` | `acrliradevcin`, Standard and public (dev only, cost: login and role only, no IP rules, no private endpoint); AcrPull for the identity |
| `module.postgresql` | `infra-modules/postgresql-flexible` | `psql-lira-dev-cin`, General Purpose D2ds_v4 (B1ms is refused on this subscription; stop the server when idle), PostgreSQL 16, private; the password is generated and kept in Key Vault |
| `module.private_dns_zone`, `module.private_endpoint` | `private-dns-zone`, `private-endpoint` | Endpoints are chosen by `private_endpoint_keys` (default all five: `kv`, `psql`, `attblob`, `funcblob`, `funcqueue`; the dev tfvars keep `psql` only, about Rs 600 a month saved per endpoint removed). Only the zones the endpoints in use need exist (dev: `privatelink.postgres.database.azure.com`). None for the registry. Prod keeps all five |
| `module.monitor_diagnostics` | `infra-modules/monitor-diagnostics` | Key Vault, PostgreSQL and registry logs and metrics to Log Analytics |
| `module.container_apps` | `infra-modules/container-apps` | `cae-lira-dev-cin` (external); `ca-lira-web` (public) and `ca-lira-api` (internal) only when `create_container_apps` is true. The API's `DATABASE_URL` is a Key Vault reference to the secret `database-url` |
| `module.virtual_machine` | `infra-modules/virtual-machine` | `vm-lira-agent-dev-cin`, no public address; cloud-init installs Docker, Node 22 and the Azure CLI; AcrPush and Key Vault Secrets Officer |
| `module.function_app` | `infra-modules/function-app` (`sku_name = "FC1"`) | `func-lira-scan-dev-cin`, Flex Consumption, Node 22, public in dev (owner's decision; no HTTP functions; prod is private), VNet-integrated |
| `azurerm_role_assignment.function_role_assignment`, `.event_grid_role_assignment` | root | The roles below |
| `module.alerts` | `infra-modules/alerts` | Action group, dead-letter and PostgreSQL CPU metric alerts, Function failure and API 5xx log alerts |
| `module.automation_account`, `azurerm_role_definition.psql_start_stop_role` | `infra-modules/automation-account`, root | Only when `create_db_schedule` is true. `aa-lira-ops-dev-cin` runs the runbook `rb-lira-dbstate-dev-cin` (`runbooks/set-postgresql-state.ps1`) on two schedules (IST): start 09:00 Monday to Friday, stop 21:00 every day (variables `db_start_time`, `db_stop_time`, `db_start_days`, `db_stop_days`). Its identity has a custom role (read, start, stop) on `psql-lira-dev-cin` only. About 0 rupees a month. **A stopped server refuses changes: start it (or wait for 09:00) before `terraform apply` on this root.** To use dev outside the hours, start it by hand; the 21:00 stop turns it off again |

### Scan flow

Upload to `attachments` -> Defender for Storage scans -> Event Grid topic -> queue `scan-results` (poison queue `scan-results-poison`) -> the Function quarantines malicious blobs to `quarantine`.

### Roles made in this root

| Identity | Role | Scope |
|---|---|---|
| Function | Storage Blob Data Owner | `salirafuncdevcin` (account) |
| Function | Storage Queue Data Reader, Storage Queue Data Message Processor | queue `scan-results` (queue scope `<account id>/queueServices/default/queues/<name>`) |
| Function | Storage Queue Data Message Sender | queue `scan-results-poison` |
| Function | Storage Blob Data Contributor | containers `attachments` and `quarantine` on `saliraattachdevcin` |
| Event Grid topic | Storage Queue Data Message Sender | `salirafuncdevcin` (account; queue scope failed Event Grid's delivery check) |
| Event Grid topic | Storage Blob Data Contributor | `salirafuncdevcin` (account; same reason) |
| Automation account (`create_db_schedule`) | `role-lira-psqlstartstop-dev-cin` (custom: read, start, stop) | `psql-lira-dev-cin` (the server) |

### Apply order (the first deploy)

Everything except the web app is private, so Terraform running on a laptop cannot write Key Vault secrets or create storage containers. For the first deploy the laptop does all the work: while `bootstrap_public_access = true`, Key Vault, the storage accounts and PostgreSQL accept the IPs in `allowed_ip_addresses` (the private endpoints stay). The VM is not needed yet. Switches (in `env/terraform.tfvars` or `-var`): `bootstrap_public_access`, `create_container_apps`, `create_scan_pipeline` (stays false: attachments are stage 5), `create_scan_subscription` (scan pipeline only).

**Before you start**
- Roles for the person applying: Owner on `rg-lira-dev-cin`, or Contributor plus Role Based Access Control Administrator (Terraform makes role assignments). Terraform gives the deployer Key Vault Secrets Officer itself. With the scan pipeline on, Defender also needs Security Admin or Owner on the subscription.
- Resource providers registered (checked 15 Dec 2026): App, Authorization, Compute, ContainerRegistry, DBforPostgreSQL, KeyVault, ManagedIdentity, Network, OperationalInsights, Storage, microsoft.insights. Also registered (15 Dec 2026) for the scan pipeline: `Microsoft.EventGrid`, `Microsoft.Security` and `Microsoft.Web`. `Microsoft.ContainerInstance` and `Microsoft.Logic` are for modules this root does not call.
- `az login`, then set outside git: `TF_VAR_allowed_ip_addresses='["<your ip>"]'` (add friends' addresses to the list), `TF_VAR_vm_admin_ssh_public_key`, `TF_VAR_alert_email_receivers='{"name":"address"}'`. The state account's firewall must allow your IP.

**Pass 1: the base (laptop)**
1. `bootstrap_public_access = true`, `create_container_apps = false`. `terraform init`, `plan`, then `apply`. This makes Key Vault, registry, PostgreSQL (database `lira`), identity, private endpoints, the Container Apps environment (external, no apps), Log Analytics, Application Insights, the VM and alerts. The VM installs Docker, Node 22 and the Azure CLI at first boot (a few minutes).
2. Keep `bootstrap_public_access = true` for steps 3 to 10 below, then set it to `false` and apply again to close everything. Later Terraform runs must then come from inside the VNet (the VM), or from the laptop with the flag on again.

**On your laptop, in the Lira repo** (the VM can do the same later, from a shell on it)
3. `az login`.
4. Build and push: `az acr login --name acrliradevcin`, then `docker build --build-context database=database -t acrliradevcin.azurecr.io/liraspaces-api:dev api` and `docker build -t acrliradevcin.azurecr.io/liraspaces-web:dev lira-app`, then `docker push` both. The tags must equal `api_image_tag` and `web_image_tag`.
5. Migrate: read the administrator password from the Key Vault secret made by the PostgreSQL module (`az keyvault secret show`), then `ADMIN_DATABASE_URL=postgres://liraadmin:<pw>@<psql fqdn>:5432/lira?sslmode=require APP_DB_PASSWORD=<new password for lira_app> npm run migrate` in `api` (the database name is `lira`, made by the module; the Lira README shows `postgres`, but the API connects to whichever the URL names). The server accepts your IP because `bootstrap_public_access` is true. Get the admin password from the secret `psql-lira-dev-cin-admin-password` in Key Vault (also open to your IP).
6. Write the secret: `az keyvault secret set --vault-name kv-lira-dev-cin --name database-url --value "postgres://lira_app:<pw>@<psql fqdn>:5432/lira"`. Terraform never sees this value.

**Pass 2: the apps (from the laptop, with `bootstrap_public_access` still true)**
7. `create_container_apps = true`, apply. The web app's address is the output `web_origin` (`https://ca-lira-web-dev-cin.<default domain>`); `ALLOWED_ORIGINS` already uses it. If a revision fails to pull or read a secret right after the roles were created, wait a few minutes and restart the revision.

**Pass 3: the custom domain `dev.liraspaces.com` (optional, after pass 2)**
8. Read the two outputs `web_default_fqdn` and `custom_domain_verification_id`.
9. In the DNS of `liraspaces.com` (the owner's hosting provider) add: a `CNAME` record named `dev` pointing to `web_default_fqdn`, and a `TXT` record named `asuid.dev` with the value of `custom_domain_verification_id`. Wait until both answer (`nslookup`).
10. Set `enable_web_custom_domain = true` (in `env/terraform.tfvars`) and apply. This adds the host name `dev.liraspaces.com` to `ca-lira-web-dev-cin`, and `ALLOWED_ORIGINS` becomes `https://dev.liraspaces.com` (the API revision restarts).
11. Issue the certificate and bind it, once: `az containerapp hostname bind -g rg-lira-dev-cin -n ca-lira-web-dev-cin --environment cae-lira-dev-cin --hostname dev.liraspaces.com --validation-method CNAME`. Azure creates a managed certificate (a few minutes) and renews it. It is not in Terraform state.

Logs: the console and system logs of both apps go to the Log Analytics workspace (diagnostic setting `diag-lira-cae-dev-cin`). In the workspace, query the tables `ContainerAppConsoleLogs_CL` and `ContainerAppSystemLogs_CL`.

### Attachments and the scan pipeline (15 Dec 2026)

`create_scan_pipeline = true`, `create_scan_subscription = true` (both applied in dev on 15 Dec 2026) and `malware_scanning_cap_gb_per_month = 1` in `env/terraform.tfvars`. The API gets `STORAGE_ACCOUNT`, `STORAGE_CONTAINER`, `AZURE_CLIENT_ID` and (with the pipeline) `SCAN_ENTRA_TENANT_ID`, `SCAN_FUNCTION_PRINCIPAL_ID`, `SCAN_API_AUDIENCE`; the web app gets `STORAGE_ORIGIN`. The API's identity has Storage Blob Data Contributor, which includes `generateUserDelegationKey`. Providers needed: `Microsoft.Web`, `Microsoft.EventGrid`, `Microsoft.Security`; Defender needs Security Admin or Owner on the subscription. Cost: Defender about Rs 910 a month plus Rs 13.94 a GB scanned (cap 1 GB), two more private endpoints, the Function and Event Grid a few rupees. Switch the Defender plan off with `defender_storage_enabled = false` (apply), or at once with `az security pricing create -n StorageAccounts --tier free`.

Apply order: (1) apply with `bootstrap_public_access = true` and `create_scan_subscription = false`; (2) set `create_scan_subscription = true` and apply; (3) deploy the Function code: `npm ci`, `npm run build`, then zip `dist`, `host.json`, `package.json` and production `node_modules`, and run `az functionapp deployment source config-zip --src <zip> --name func-lira-scan-dev-cin --resource-group rg-lira-dev-cin` (the Flex Consumption command in the Azure docs; the code is the Lira repo's `functions` folder, built in a scratch copy because that repo is read-only for the infra session; done 15 Dec 2026, function `scanResult`). The upload writes to the Function's storage account from the laptop, so open its firewall for the upload (`az storage account update -n salirafuncdevcin -g rg-lira-dev-cin --default-action Allow`) and run `terraform apply` afterwards, which sets Deny again; (4) the apps get new revisions from the apply (new settings), else `az containerapp revision restart`. The scan Entra app (`SCAN_API_AUDIENCE`) must exist in this tenant: `az ad app show --id <app id>`.

### Before the pipeline works

- `scan_api_audience` (scan pipeline only) is the Application ID URI of the Entra app; the Function's `API_BASE_URL` is the web app's public address (`web_origin`).
- Set `$env:TF_VAR_alert_email_receivers = '{"name":"address"}'` (never committed).
- The Function gets no Application Insights connection string yet (the module takes it as plain text, which would land in state). The Function failure alert stays silent until telemetry flows. The API gets it from Key Vault.
- Event Grid delivery to a storage account with public access off relies on the `AzureServices` firewall bypass. Whether Defender can publish to a topic with public access off is unconfirmed (see the event-grid README).
- The Container Apps environment is external: only `ca-lira-web` is public, on its default address (DESIGN.md, 15 Dec 2026; Front Door later). `ca-lira-api` is internal. No private DNS zone is needed for the default domain. Images `liraspaces-web` and `liraspaces-api`, both on port 8080 (`locals.tf`).
- Application Insights private link scope is future scope.
- `TRUST_PROXY_HOPS` is 3 (decided 15 Dec 2026): platform edge, nginx in the web app, platform edge. The default of 1 made every user look like the internal address. Add one when Front Door is put in front.
- **Google sign-in (15 Dec 2026):** `ca-lira-api-dev-cin` gets `GOOGLE_CLIENT_ID` (variable `google_client_id`), `GOOGLE_REDIRECT_URI` (`<web origin>/api/google/callback`) and the secrets `GOOGLE_CLIENT_SECRET` and `TOKEN_ENCRYPTION_KEY`, read from the Key Vault secrets `google-client-secret` and `token-encryption-key` (made by hand; Terraform builds only their addresses and never reads the values; the API's identity reads them). Needs, outside Terraform: both secrets exist (the key is 32 bytes in base64), and the Google OAuth client lists both `https://dev.liraspaces.com/api/auth/google/callback` (sign-in) and `https://dev.liraspaces.com/api/google/callback` (connected account). Check afterwards: `https://dev.liraspaces.com/api/auth/providers` answers `google: true`. Adding the settings makes a new API revision; the old one stays live until the new one is healthy.
- Open: the Container Apps environment sends no console logs anywhere (`logs_destination = "azure-monitor"` has no diagnostic setting yet).
- Alerts left for later: poison queue depth (the storage queue metric has no per-queue filter).

## Inputs

| Name | Description | Default |
|---|---|---|
| `environment` | Always `dev` | `dev` |
| `bootstrap_public_access` | Allow `allowed_ip_addresses` through the Key Vault and storage firewalls, for a laptop apply | `false` |
| `allowed_ip_addresses` | Firewall IPs, passed as `TF_VAR_allowed_ip_addresses` (never committed) | `[]` |
| `subscription_id` | Subscription id (not a secret) | in `env/terraform.tfvars` |
| `create_deployment_vm` | Make the deployment VM and its roles (off for now: the owner deploys from a laptop) | `false` |
| `vm_size`, `vm_admin_ssh_public_key` | Deployment VM size and SSH public key, needed only when the VM is on (`TF_VAR_vm_admin_ssh_public_key`) | `Standard_B2s_v2`, none |
| `google_client_id` | Google OAuth client id (not a secret), set in `env/terraform.tfvars` | none (required) |
| `create_container_apps`, `web_image_tag`, `api_image_tag` | Make the two apps once the images are pushed and `database-url` exists | `false`, `dev`, `dev` |
| `enable_web_custom_domain`, `web_custom_domain` | Bind a custom host name with a managed certificate (pass 3) | `false`, `dev.liraspaces.com` |
| `create_scan_subscription` | Create the Event Grid subscription (second apply) | `false` |
| `malware_scanning_cap_gb_per_month` | Defender scan cap, GB a month (`-1` unlimited) | `100` |
| `create_scan_pipeline` | Make the malware-scan pipeline (true in dev from 15 Dec 2026) | `false` |
| `defender_storage_enabled` | With the pipeline: keep the Defender for Storage plan (false removes it, saves about Rs 910 a month) | `true` |
| `scan_api_audience` | Application ID URI of the API's Entra app (placeholder in tfvars) | none |
| `alert_email_receivers` | Alert receivers, `name => address`; `TF_VAR_alert_email_receivers`, sensitive | none |
| `tags` | Base tags (cost centre `CC-Dev`, purpose, contacts, criticality) | in `env/terraform.tfvars` |

## Outputs

`attachments_storage_account_name`, `attachments_storage_account_id`, `function_storage_account_name`, `event_grid_topic_name`, `function_app_name`, `action_group_id`, `scan_function_principal_id`, `key_vault_name`, `container_registry_login_server`, `postgresql_server_name`, `container_apps_environment_name`, `app_insights_name`, `virtual_machine_name`, `app_identity_client_id`, `web_origin`. The scan outputs are null while `create_scan_pipeline` is false.
