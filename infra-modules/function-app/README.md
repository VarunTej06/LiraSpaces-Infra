# function-app

Creates a Linux function app whose hosting plan is chosen by `sku_name`: Elastic Premium or Premium v3 (a classic app), or `FC1` (Flex Consumption, pay per run). The plan is its own or one passed in. The app reaches its storage account with its managed identity (no key by default), so the account's shared keys can stay off. The app is private by default: public access is off, outbound traffic goes through a VNet integration subnet, and a private endpoint is needed to reach it. For module tests only, `public_network_access_enabled = true` (both kinds) opens it to the internet without any subnet; production never sets it.

FC1 is an agreed exception to DESIGN.md rule 27 (8 Dec 2026): the attachment malware-scan Function runs on Flex Consumption, which is pay per run instead of an always-on premium plan, but private by default and VNet-integrated. Every other plan follows rule 27. One module, one `sku_name`: nothing about the plan is hard-coded.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Two hosting kinds

| | Classic (`sku_name` EP1-EP3, P1v3-P3v3, P1mv3-P5mv3) | Flex (`sku_name` = `FC1`) |
|---|---|---|
| Function app resource | `azurerm_linux_function_app` | `azurerm_function_app_flex_consumption` |
| Integration subnet | `snet-lira-app-<env>-cin`, delegated to `Microsoft.Web/serverFarms` | `snet-lira-func-<env>-cin`, delegated to `Microsoft.App/environments` |
| Runtime input | `application_stack` | `runtime_name`, `runtime_version` |
| Scale input | the plan | `maximum_instance_count`, `instance_memory_in_mb` |
| Storage | `storage_account_id` (runtime); identity, or a key by `storage_account_access_key` | `storage_account_id`; identity only; a private deployment container is created in it |
| Only for this kind | `application_stack`, `functions_extension_version`, `always_on`, `health_check_path`, `storage_account_access_key` | `runtime_name`, `runtime_version`, `maximum_instance_count`, `instance_memory_in_mb`, `deployment_container_name` |

The inputs that belong to one kind default to `null` and a validation rejects them with a clear message when used with the other kind (for example `runtime_name` with `EP1`, or `always_on` with `FC1`). `sku_name` always chooses the kind, even when `service_plan_id` passes an existing plan (an FC1 app needs an FC1 plan).

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_linux_function_app.function_app` | `func-lira-<role>-<env>-cin` | Classic only. HTTPS only, TLS 1.2, FTPS off, publishing passwords off, system-assigned identity; the name is a public host name |
| `azurerm_function_app_flex_consumption.function_app` | `func-lira-<role>-<env>-cin` | Flex only. Node 22 by default, HTTPS only, TLS 1.2, public access off by default, publishing password off, system-assigned identity; the name is a public host name |
| `azurerm_service_plan.service_plan` | `asp-lira-<role>-<env>-cin` | Only when `service_plan_id` is null; Linux, size from `sku_name` (EP1 by default, `FC1` for Flex) |
| `azurerm_storage_container.deployment_container` | `app-package-<function name>` (default) | Flex only. Private container for the code package, in the account passed in |

## Usage

Create a test storage account first, by hand (portal or `az storage account create`, private, shared keys off) and delete it afterwards: the `storage-account` module cannot be run on its own. After the apply, give the app's identity (output `principal_id`) its roles in the calling root, not in this module, or no function will start.

Classic apps need these roles on the storage account:

| Role | Scope |
|---|---|
| `Storage Blob Data Owner` | The runtime storage account |
| `Storage Queue Data Contributor` | The runtime storage account |
| `Storage Table Data Contributor` | The runtime storage account |

Flex apps need these roles (the example is the malware-scan Function):

| Role | Scope |
|---|---|
| `Storage Blob Data Owner` | The storage account (deployment container and runtime) |
| `Storage Queue Data Reader` and `Storage Queue Data Message Processor` | The scan-results queue |
| `Storage Queue Data Message Sender` | The poison queue |
| `Storage Blob Data Contributor` | The attachments and quarantine containers |

Pass the app's own settings through `app_settings`, for example `ATTACHMENTS_ACCOUNT_URL`, `API_BASE_URL`, `SCAN_API_AUDIENCE` and `ScanQueue__queueServiceUri`.

The test tfvars use an EP1 plan and `public_network_access_enabled = true` (test only; the default is private), so no subnet is needed; a commented block shows the FC1 values. For a private test or real use, remove that line and set `virtual_network_subnet_id` (`snet-lira-app-<env>-cin` for classic, `snet-lira-func-<env>-cin` for FC1, from the foundation); the app then answers only inside the VNet or through a private endpoint. The storage account is still needed in both cases.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root, a classic app:

```hcl
module "function_app" {
  source = "../infra-modules/function-app"

  subscription_id           = var.subscription_id
  environment               = var.environment
  role                      = "orders"
  sku_name                  = "EP1"
  resource_group_name       = data.azurerm_resource_group.resource_group.name
  storage_account_id        = module.functions_storage.id
  application_stack         = { node_version = "20" }
  virtual_network_subnet_id = data.azurerm_subnet.app.id

  tags = merge(local.common_tags, { DataClassification = "Internal" })

  # Uncommented once the module provider blocks are removed.
  # depends_on = [module.functions_storage]
}
```

From a root, a Flex Consumption app:

```hcl
module "function_app" {
  source = "../infra-modules/function-app"

  subscription_id           = var.subscription_id
  environment               = var.environment
  role                      = "scan"
  sku_name                  = "FC1"
  resource_group_name       = data.azurerm_resource_group.resource_group.name
  storage_account_id        = module.functions_storage.id
  virtual_network_subnet_id = data.azurerm_subnet.func.id

  app_settings = {
    ATTACHMENTS_ACCOUNT_URL    = "https://saliraattachdevcin.blob.core.windows.net"
    ScanQueue__queueServiceUri = "https://saliraattachdevcin.queue.core.windows.net"
  }

  tags = merge(local.common_tags, { DataClassification = "Internal" })

  # Uncommented once the module provider blocks are removed.
  # depends_on = [module.functions_storage]
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `role` | What it does, e.g. `web` or `scan`; part of every name | `string` | none | yes |
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | defaults | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `service_plan_id` | Existing plan; null creates one | `string` | `null` | no |
| `sku_name` | The plan and the kind: `EP1` to `EP3`, `P1v3` to `P3v3`, `P1mv3` to `P5mv3` (classic) or `FC1` (Flex Consumption); Consumption, Basic and Standard are not offered | `string` | `EP1` | no |
| `public_network_access_enabled` | TEST ONLY: reachable from the internet when true (both kinds); off in prod | `bool` | `false` | no |
| `virtual_network_subnet_id` | Outbound VNet integration subnet: `snet-lira-app-<env>-cin` delegated to `Microsoft.Web/serverFarms` (classic), or `snet-lira-func-<env>-cin` delegated to `Microsoft.App/environments` (FC1); required while public access is off | `string` | `null` | no (yes when private) |
| `identity_ids` | Extra user-assigned identity ids | `list(string)` | `[]` | no |
| `app_settings` | Plain settings; no secrets; the Application Insights key is blocked, and on FC1 so is `AzureWebJobsStorage*` | `map(string)` | `{}` | no |
| `storage_account_id` | Existing storage account (full resource id) for the runtime; on FC1 also holds the deployment container | `string` | none | yes |
| `storage_account_access_key` | Classic only. Key; null uses the identity; sensitive, set with `TF_VAR_` | `string` | `null` | no |
| `application_stack` | Classic only. One of `node_version`, `python_version`, `dotnet_version`; null gives Node `20` | `object` | `null` | no |
| `functions_extension_version` | Classic only. Runtime major version; null gives `~4` | `string` | `null` | no |
| `always_on` | Classic only. Keep the app loaded; null gives `false` (Elastic Premium); `true` on Premium v3 (a precondition checks a plan the module creates) | `bool` | `null` | no |
| `health_check_path` | Classic only. Health check path | `string` | `null` | no |
| `runtime_name` | FC1 only. `node`, `dotnet-isolated`, `python`, `java` or `powershell`; null gives `node` | `string` | `null` | no |
| `runtime_version` | FC1 only. Runtime version; null gives `22` | `string` | `null` | no |
| `maximum_instance_count` | FC1 only. Scale-out limit, 40 to 1000; null gives `40` | `number` | `null` | no |
| `instance_memory_in_mb` | FC1 only. `512`, `2048` or `4096`; null gives `2048` | `number` | `null` | no |
| `deployment_container_name` | FC1 only. Name of the package container; null gives `app-package-<function name>` | `string` | `null` | no |
| `application_insights_connection_string` | Sensitive; set with `TF_VAR_`; null for none | `string` | `null` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

Breaking change (8 Dec 2026): `storage_account_name` is replaced by `storage_account_id` (the full resource id; the module derives the name). `application_stack`, `functions_extension_version` and `always_on` now default to `null` (the same effective defaults).

## Outputs

One set for both kinds.

| Name | Description |
|---|---|
| `id` | Resource id of the function app |
| `name` | Name of the function app |
| `default_hostname` | `<name>.azurewebsites.net` |
| `principal_id` | Object id of the system-assigned identity (give it the storage roles above) |
| `service_plan_id` | Id of the plan the app runs on |

## Security

- Network exposure: private by default. Public access is off and, with a subnet, all outbound traffic goes through the VNet integration subnet; reach the app with a private endpoint. `public_network_access_enabled = true` is for module tests only and is never set in prod. A precondition fails the plan when the app is private and has no subnet. The storage account should be private too (its own private endpoints); the module does not change it.
- Identity and access: `Contributor` on `rg-lira-dev-cin` to create it. The app's identity needs the storage roles above; granting them needs Role Based Access Control Administrator.
- Encryption and TLS: HTTPS only, TLS 1.2, publishing passwords disabled; FTPS disabled on classic apps; Flex never uses a storage key.
- Secrets: a storage key or an Application Insights connection string are sensitive variables set with `TF_VAR_`; neither is an output.

## Dependencies

`storage-account` (the runtime's account; a separate account from ticket attachments is advised), `liraspaces-foundation` for the integration subnet (`snet-lira-app` for classic, `snet-lira-func` for Flex), `identity` or role assignments in the calling root. For private access: `private-endpoint` and the `privatelink.azurewebsites.net` zone.

## Environment differences

Classic: use a larger `sku_name` in prod, with pre-warmed and minimum instances set on the plan. Flex: `maximum_instance_count` and `instance_memory_in_mb` can be higher in prod.

## Tested

Not yet applied.

## Cost

Classic: an Elastic Premium plan is charged every hour it exists (at least one instance is always warm), whatever the functions do. The Consumption (Y1) plan is not offered: it has no VNet integration on Linux and cannot use the identity for storage. Flex (FC1): billed per execution and memory used, near zero when idle (to be verified on the first test); there is no always-on instance unless `always_ready` is added later. Destroy after the test.

## Known issues and open questions

- `Microsoft.Web` must be registered before the first apply.
- Classic: reaching storage by identity on a dedicated plan follows the azurerm documentation for `storage_uses_managed_identity`; confirm on the first test that the host starts once the roles exist.
- Flex: the subnet delegation is `Microsoft.App/environments`; confirm on the first test.
- Not supported: slots, deployment settings, custom domains and authentication (Flex also: always-ready instances).
- The app name must be unique in all of Azure.
- A test with `public_network_access_enabled = true` exposes the app to the internet; destroy it after the test.
