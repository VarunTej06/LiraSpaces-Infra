# identity

Creates user-assigned managed identities (one per key, e.g. `web`, `api`) and gives them roles. Liraspaces apps use them to pull images and to read blobs and secrets without any password or key.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-13 |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_user_assigned_identity.user_assigned_identity` | `id-lira-<key>-<env>-cin` | One per entry of `identities` |
| `azurerm_role_assignment.role_assignment` | (Azure generates a GUID) | One per entry of `role_assignments`; no tags in Azure |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`):

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root (an environment folder passes names and ids in; the module has no data blocks):

```hcl
module "identity" {
  source              = "../infra-modules/identity"
  subscription_id     = var.subscription_id
  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  identities          = ["web", "api"]

  role_assignments = {
    "api-secrets" = {
      identity_key         = "api"
      scope                = module.key_vault.id
      role_definition_name = "Key Vault Secrets User"
    }
  }

  tags = merge(local.common_tags, { DataClassification = "Internal" })

  # depends_on = [module.key_vault]
}
```

The `# depends_on` line is uncommented once the module provider blocks are removed.

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | `centralindia` / `cin` | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `identities` | Identity keys, 1 to 12 lowercase letters or digits, at least one | `set(string)` | none | yes |
| `role_assignments` | Map of `{ identity_key, scope, role_definition_name }`; `identity_key` must be in `identities` (a validation) | `map(object)` | `{}` | no |
| `tags` | Caller tags: all 12 required keys, no `@` in values; `Environment` must equal `environment` | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `identity_ids` | Map of key to identity resource id |
| `principal_ids` | Map of key to principal (object) id |
| `client_ids` | Map of key to client id |

## Security

- Network exposure: none (an identity has no network endpoint).
- Identity and access: Contributor on `rg-lira-dev-cin` is enough to create the identities. Creating role assignments also needs `Role Based Access Control Administrator` (or `User Access Administrator` or `Owner`) on each scope used in `role_assignments`. Give each identity the smallest role on the smallest scope.
- Encryption and TLS: not applicable.
- Secrets: none.

## Dependencies

The resource group. Every resource used as a `scope` must exist first (or be created by an earlier module in the same root).

## Environment differences

None. The roles given are whatever each environment passes in.

## Tested

Not yet applied.

## Cost

Managed identities and role assignments are not charged.

## Known issues and open questions

- azurerm 5.x registers no resource providers by default. The subscription owner must register `Microsoft.ManagedIdentity` once, otherwise `apply` fails with `MissingSubscriptionRegistration` (a guest with Contributor on one resource group cannot register it).
- A new role assignment can take several minutes to take effect. An app that starts straight after the apply may be refused at first; retry.
- A role that is already assigned to the same identity at the same scope outside Terraform makes the apply fail (`RoleAssignmentExists`).
- Role names are not checked at plan; a misspelt one fails at apply.
