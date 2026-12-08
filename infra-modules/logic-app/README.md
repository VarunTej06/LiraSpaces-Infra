# logic-app

Creates a Logic App Standard on a Workflow Standard plan (WS1 to WS3, its own or one passed in), with a managed identity. It is private by default: public access is off, outbound traffic goes through a VNet integration subnet, and a private endpoint is needed to reach it. For module tests only, `public_network_access_enabled = true` opens it to the internet without any subnet; production never sets it (DESIGN.md rule 27). The workflows themselves are deployed later (from the portal or a pipeline), not created here. The Consumption logic app is not offered: it cannot join a VNet.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_logic_app_standard.logic_app_standard` | `logic-lira-<role>-<env>-cin` | HTTPS only, TLS 1.2, FTPS off, publishing passwords off, system-assigned identity; the name is a public host name |
| `azurerm_service_plan.service_plan` | `asp-lira-<role>-<env>-cin` | Only when `service_plan_id` is null; Windows, WS1 by default |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). Create a test storage account first (create it by hand in the portal or with `az storage account create`, and delete it afterwards: the `storage-account` module cannot be run on its own; Logic App Standard needs its key, so shared keys must be on for this account) and pass the key with `TF_VAR_storage_account_access_key`. The test tfvars use a WS1 plan and `public_network_access_enabled = true` (test only; the default is private), so no subnet is needed. For a private test or real use, remove that line and set `virtual_network_subnet_id` to `snet-lira-app-<env>-cin` from the foundation; the app then answers only inside the VNet or through a private endpoint.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root:

```hcl
module "logic_app" {
  source = "../infra-modules/logic-app"

  subscription_id     = var.subscription_id
  environment         = var.environment
  role                = "orders"
  resource_group_name = data.azurerm_resource_group.resource_group.name

  virtual_network_subnet_id   = data.azurerm_subnet.app.id
  storage_account_name        = module.storage_account.name
  storage_key_vault_secret_id = module.key_vault.secret_ids["logic-storage-key"]

  tags = merge(local.common_tags, { DataClassification = "Internal" })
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
| `service_plan_id` | Existing Workflow Standard plan; null creates one | `string` | `null` | no |
| `sku_name` | `WS1`, `WS2` or `WS3` | `string` | `WS1` | no |
| `public_network_access_enabled` | TEST ONLY: reachable from the internet when true (`Enabled`); off in prod | `bool` | `false` | no |
| `virtual_network_subnet_id` | Outbound VNet integration subnet (`snet-lira-app-<env>-cin`, delegated to `Microsoft.Web/serverFarms`); required while public access is off | `string` | `null` | no (yes when private) |
| `storage_account_name` | Existing storage account for the workflow state | `string` | none | yes |
| `storage_key_vault_secret_id` | Key Vault secret holding the storage key (preferred) | `string` | `null` | one of the two |
| `storage_account_access_key` | The storage key, if no secret is given; `TF_VAR_` only; sensitive | `string` | `null` | one of the two |
| `storage_account_share_name` | File share name; null lets Azure create one | `string` | `null` | no |
| `enabled` | `false` creates it switched off | `bool` | `true` | no |
| `app_settings` | Plain settings; no secrets (use Key Vault references) | `map(string)` | `{}` | no |
| `system_assigned_identity` | Give the workflow its own identity | `bool` | `true` | no |
| `identity_ids` | User-assigned identity ids | `list(string)` | `[]` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the logic app |
| `name` | Name of the logic app |
| `default_hostname` | `<name>.azurewebsites.net` (private address once a private endpoint exists) |
| `principal_id` | Object id of the system-assigned identity, or null |

## Security

- Network exposure: private by default. Public access is `Disabled` and, with a subnet, all outbound traffic goes through the VNet integration subnet; reach the app with a private endpoint (`privatelink.azurewebsites.net`). `public_network_access_enabled = true` is for module tests only and is never set in prod. A precondition fails the plan when the app is private and has no subnet.
- Identity and access: no role beyond `Contributor` on `rg-lira-dev-cin`. Give the identity (output `principal_id`) the roles its actions need.
- Secrets: the storage key is a sensitive variable or a Key Vault secret id; it is never an output. Logic App Standard cannot use an identity for its own storage, so that storage account needs shared keys on; keep it separate and private.

## Dependencies

`storage-account` (a separate account for the workflow state), `liraspaces-foundation` for the integration subnet (`snet-lira-app`, to be added), `key-vault` for the storage key. For access: `private-endpoint` and the `privatelink.azurewebsites.net` zone (not in the foundation yet).

## Environment differences

Use a larger `sku_name` in prod.

## Tested

Not yet applied.

## Cost

A Workflow Standard plan is charged every hour it exists, whatever the workflows do, and costs far more than a Consumption logic app. Destroy after the test.

## Known issues and open questions

- `Microsoft.Logic` must be registered before the first apply; it is not on the list checked on 5 Dec.
- The app has no workflows or connections: Standard workflows are deployed as files (portal, VS Code or a pipeline), not as Terraform resources.
- Storage by key is a limit of the product, not a choice; confirm on the first test that a Key Vault secret reference works for it.
- The app name must be unique in all of Azure.
- A test with `public_network_access_enabled = true` exposes the app to the internet; destroy it after the test.
