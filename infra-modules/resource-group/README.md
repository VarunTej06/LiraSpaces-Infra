# resource-group

Creates one Azure resource group, named from the naming convention, with an optional management lock. Liraspaces uses it for each environment's group and for the Terraform state group.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-8 |
| Status | Drafted: `fmt` and `validate` pass; not yet applied |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

This is the owner's module: friends never create resource groups (rule 24).

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_resource_group.resource_group` | `rg-lira-[role]-<env>-cin` | `rg-lira-dev-cin`, or `rg-lira-tfstate-shared-cin` with `role = "tfstate"` |
| `azurerm_management_lock.resource_group_lock` | `lock-lira-[role]-<env>-cin` | Only when `resource_group_lock_enabled` is `true` (`count`) |

## Usage

Standalone (creates `rg-lira-test-dev-cin`):

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root:

```hcl
module "resource_group" {
  source      = "../infra-modules/resource-group"
  environment = var.environment
  tags        = local.common_tags
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `role` | Optional role word before the environment (up to 12 lowercase letters or digits) | `string` | `""` | no |
| `location` | Azure region; only `centralindia` is accepted | `string` | `"centralindia"` | no |
| `location_short` | Short region code; only `cin` is accepted | `string` | `"cin"` | no |
| `resource_group_lock_enabled` | `true` creates the lock; keep `false` while testing | `bool` | `false` | no |
| `lock_level` | Level when the lock is on: `CanNotDelete` or `ReadOnly` | `string` | `CanNotDelete` | no |
| `tags` | Caller tags: Application, Environment, Owner, CostCenter, CostCenterEnvironment, ManagedBy, Repository, TerraformRoot, Purpose, BusinessContact, SupportContact, Criticality; no `@` in values | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `name` | Name of the resource group |
| `id` | Resource id of the resource group |

## Security

- Network exposure: none.
- Identity and access: none.
- Secrets: none.
- A `CanNotDelete` lock is used on the state resource group. A lock blocks `destroy` of the group and everything in it, so set `resource_group_lock_enabled = false` and apply before you destroy. Never lock an environment group.

## Dependencies

None.

## Environment differences

None. The Environment tag must equal `environment` (a precondition checks it).

## Tested

Not yet applied. Fill this in after the first `apply` and `destroy` (see the template in `docs/module-readme-template.md`).

## Cost

A resource group is free.

## Known issues and open questions

A provider block lives in `providers.tf`, so a caller cannot use `count`, `for_each` or `depends_on` on this module call; remove a call with `terraform destroy -target=module.<name>` first.
