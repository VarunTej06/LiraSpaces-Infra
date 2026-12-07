# logic-app

Creates a Consumption logic app (a workflow billed per run) with optional HTTP request triggers, a managed identity and an IP allow-list for callers. The workflow's steps are not created here.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_logic_app_workflow.logic_app_workflow` | `logic-lira-<role>-<env>-cin` | System-assigned identity by default |
| `azurerm_logic_app_trigger_http_request.http_request_trigger` | the key in `http_triggers` | One per trigger |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The test tfvars make one HTTP trigger with an empty schema. A Consumption logic app has no network integration, so there is no subnet or private endpoint to set up. Add the workflow's actions in the portal or by a later change.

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

  http_triggers                    = { manual = { schema = "{\"type\":\"object\",\"properties\":{}}" } }
  allowed_caller_ip_address_ranges = ["10.10.0.0/16"]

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
| `enabled` | `false` creates it switched off | `bool` | `true` | no |
| `http_triggers` | Map by name: `schema` (JSON text), `method` (`POST`), `relative_path` | `map(object)` | `{}` | no |
| `allowed_caller_ip_address_ranges` | CIDR ranges allowed to call the triggers; empty allows any caller with the secret address | `list(string)` | `[]` | no |
| `system_assigned_identity` | Give the workflow its own identity | `bool` | `true` | no |
| `identity_ids` | User-assigned identity ids | `list(string)` | `[]` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the logic app |
| `name` | Name of the logic app |
| `principal_id` | Object id of the system-assigned identity, or null |

## Security

- Network exposure: an HTTP trigger is a public address protected by a secret key in the URL. Set `allowed_caller_ip_address_ranges` for anything real. A Consumption logic app cannot join a VNet.
- Identity and access: no role beyond `Contributor` on `rg-lira-dev-cin`. Give the identity (output `principal_id`) the roles its actions need.
- Secrets: the trigger's callback URL contains a key. The module never outputs it; read it in the portal.

## Dependencies

None to create it. The actions the workflow later runs may need `key-vault`, `storage-account` or others.

## Environment differences

None.

## Tested

Not yet applied.

## Cost

Billed per action run; an idle workflow costs almost nothing.

## Known issues and open questions

- `Microsoft.Logic` must be registered before the first apply; it is not on the list checked on 5 Dec.
- Logic App (Standard), which runs on an App Service plan and supports VNets, is not covered by this module.
- The workflow has no actions or connections. Terraform-managed actions use separate `azurerm_logic_app_action_*` resources, not added here.
- A workflow edited in the portal drifts from the trigger resources defined here; keep one place of truth.
