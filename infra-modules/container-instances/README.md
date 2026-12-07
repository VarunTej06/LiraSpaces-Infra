# container-instances

Creates an Azure container group: one or more containers that share a lifetime and a network address. Private by default (inside a delegated subnet); it suits one-off jobs and small services without a cluster.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_container_group.container_group` | `ci-lira-<role>-<env>-cin` | One `container` block per entry of `containers`; optional user-assigned identity and registry pull by identity |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The test tfvars use `ip_address_type = "None"` and a public sample image, so no subnet is needed. A Private group needs a subnet delegated to `Microsoft.ContainerInstance/containerGroups` that nothing else uses (DESIGN.md section 11, decision 3).

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root:

```hcl
module "jobs" {
  source = "../infra-modules/container-instances"

  subscription_id     = var.subscription_id
  environment         = var.environment
  role                = "jobs"
  resource_group_name = data.azurerm_resource_group.resource_group.name
  subnet_id           = data.azurerm_subnet.aci.id # ip_address_type = "Private" is the default

  identity_ids              = [module.identity.identity_ids["jobs"]]
  image_registry_identities = { "acrliradevcin.azurecr.io" = module.identity.identity_ids["jobs"] }

  containers = {
    worker = { image = "acrliradevcin.azurecr.io/worker:1.0", cpu = 1, memory = 2 }
  }

  tags = merge(local.common_tags, { DataClassification = "Internal" })

  # Uncommented once the module provider blocks are removed.
  # depends_on = [module.identity]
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
| `ip_address_type` | `Private`, `Public` or `None` | `string` | `Private` | no |
| `subnet_id` | Delegated subnet; required for Private, null otherwise (a precondition) | `string` | `null` | no |
| `os_type` | `Linux` or `Windows` | `string` | `Linux` | no |
| `restart_policy` | `Always`, `OnFailure` or `Never` | `string` | `OnFailure` | no |
| `containers` | Map by name: `image`, `cpu` (1), `memory` (1.5), `ports`, `environment_variables`, `commands` | `map(object)` | none | yes |
| `secure_environment_variables` | Secret settings by container then name; sensitive, set with `TF_VAR_` | `map(map(string))` | `{}` | no |
| `identity_ids` | User-assigned identity ids | `list(string)` | `[]` | no |
| `image_registry_identities` | Registry server to the identity that pulls from it | `map(string)` | `{}` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the container group |
| `name` | Name of the container group |
| `ip_address` | Private, public or no address, by `ip_address_type` |

## Security

- Network exposure: Private by default. `Public` gives the group an internet address: avoid it for anything real.
- Identity and access: no role beyond `Contributor` on `rg-lira-dev-cin` is needed. Pulling from the registry needs the `AcrPull` role for the identity (assigned by the `identity` module).
- Secrets: `secure_environment_variables` is sensitive and is set with `TF_VAR_secure_environment_variables`; it is kept in state, so state access is protected (DESIGN.md section 7).

## Dependencies

For Private: a delegated subnet (`liraspaces-foundation`, to be added). For registry pulls: `container-registry` and `identity`.

## Environment differences

None.

## Tested

Not yet applied.

## Cost

Billed per second for the CPU and memory of running containers. A group left running costs money: destroy after the test.

## Known issues and open questions

- The foundation does not create the delegated subnet yet (DESIGN.md section 11, decision 3).
- `Microsoft.ContainerInstance` must be registered before the first apply (azurerm 5 registers nothing by default); it is not on the list checked on 5 Dec.
- Not supported: volumes, probes, init containers, DNS settings, GPU, diagnostics to Log Analytics (it needs a workspace key, a secret).
- `ip_address_type = "None"` is allowed by the provider schema; confirm Azure accepts it on the first test.
