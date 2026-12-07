# function-app

Creates a Linux function app on an Elastic Premium or Premium v3 plan (its own, or one passed in). The runtime reaches its storage account with the app's managed identity, so the account's shared keys can stay off. The app is private only: public access is off (not a variable), outbound traffic goes through a VNet integration subnet, and a private endpoint is needed to reach it.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_linux_function_app.function_app` | `func-lira-<role>-<env>-cin` | HTTPS only, TLS 1.2, FTPS off, publishing passwords off, system-assigned identity; the name is a public host name |
| `azurerm_service_plan.service_plan` | `asp-lira-<role>-<env>-cin` | Only when `service_plan_id` is null; Linux, EP1 by default |

## Usage

Create a test storage account first (the `storage-account` module). After the apply, give the app's identity (output `principal_id`) the roles `Storage Blob Data Owner`, `Storage Queue Data Contributor` and `Storage Table Data Contributor` on it, or no function will start. The test tfvars use an EP1 plan and the `snet-lira-app-dev-cin` subnet, which the owner must add to the foundation first (DESIGN.md section 11, decision 3). The app is private, so it answers only inside the VNet or through a private endpoint.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root:

```hcl
module "function_app" {
  source = "../infra-modules/function-app"

  subscription_id      = var.subscription_id
  environment          = var.environment
  role                 = "orders"
  resource_group_name  = data.azurerm_resource_group.resource_group.name
  storage_account_name = module.functions_storage.name

  application_stack         = { node_version = "20" }
  virtual_network_subnet_id = data.azurerm_subnet.app.id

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
| `role` | What it does, e.g. `web`; part of every name | `string` | none | yes |
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | defaults | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `service_plan_id` | Existing plan; null creates one | `string` | `null` | no |
| `sku_name` | `EP1` to `EP3` (Elastic Premium) or `P1v3` to `P3v3`, `P1mv3` to `P5mv3` (Premium v3); Consumption, Basic and Standard are not offered | `string` | `EP1` | no |
| `public_network_access_enabled` | `false`: reachable only through a private endpoint | `bool` | `false` | no |
| `virtual_network_subnet_id` | Outbound VNet integration subnet (`snet-lira-app-<env>-cin`, delegated to `Microsoft.Web/serverFarms`) | `string` | none | yes |
| `always_on` | Keep the app loaded; `false` on Elastic Premium, `true` on Premium v3 (a precondition checks a plan the module creates) | `bool` | `false` | no |
| `identity_ids` | Extra user-assigned identity ids | `list(string)` | `[]` | no |
| `app_settings` | Plain settings; no secrets | `map(string)` | `{}` | no |
| `health_check_path` | Health check path | `string` | `null` | no |
| `storage_account_name` | Existing storage account for the runtime | `string` | none | yes |
| `storage_account_access_key` | Key; null uses the identity; sensitive, set with `TF_VAR_` | `string` | `null` | no |
| `application_stack` | One of `node_version`, `python_version`, `dotnet_version` | `object` | Node `20` | no |
| `functions_extension_version` | Runtime major version | `string` | `~4` | no |
| `application_insights_connection_string` | Sensitive; set with `TF_VAR_`; null for none | `string` | `null` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the function app |
| `name` | Name of the function app |
| `default_hostname` | `<name>.azurewebsites.net` |
| `principal_id` | Object id of the system-assigned identity (give it the storage roles) |
| `service_plan_id` | Id of the plan the app runs on |

## Security

- Network exposure: private only. Public access is always off and all outbound traffic goes through the VNet integration subnet. Reach the app with a private endpoint. The storage account should be private too (its own private endpoints); the module does not change it.
- Identity and access: no role beyond `Contributor` on `rg-lira-dev-cin` to create it. The app's identity needs the three storage roles above; granting them needs Role Based Access Control Administrator.
- Encryption and TLS: HTTPS only, TLS 1.2, FTPS disabled, publishing passwords disabled.
- Secrets: a storage key or an Application Insights connection string are sensitive variables set with `TF_VAR_`; neither is an output.

## Dependencies

`storage-account` (the runtime's account; a separate account from ticket attachments is advised), `liraspaces-foundation` for the integration subnet (`snet-lira-app`, to be added), `identity` or a role assignment for the storage roles. For private access: `private-endpoint` and the `privatelink.azurewebsites.net` zone.

## Environment differences

Use a larger `sku_name` in prod, with pre-warmed and minimum instances set on the plan.

## Tested

Not yet applied.

## Cost

An Elastic Premium plan is charged every hour it exists (at least one instance is always warm), whatever the functions do. The Consumption (Y1) plan is not offered: it has no VNet integration on Linux and cannot use the identity for storage. Destroy after the test.

## Known issues and open questions

- `Microsoft.Web` must be registered before the first apply; it is not on the list checked on 5 Dec.
- Reaching storage by identity on a dedicated plan follows the azurerm documentation for `storage_uses_managed_identity`; confirm on the first test that the host starts once the roles exist.
- Not supported: slots, Flex Consumption, deployment settings, custom domains and authentication.
- The app name must be unique in all of Azure.
