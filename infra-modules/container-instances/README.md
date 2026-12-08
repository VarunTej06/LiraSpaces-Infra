# container-instances

Creates an Azure container group: one or more containers that share a lifetime and a network address. Private address by default (inside a delegated subnet). For module tests only, `ip_address_type` can be `Public` or `None`; production never uses them (DESIGN.md rule 27). It suits one-off jobs and small services without a cluster.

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

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The test tfvars set `ip_address_type = "None"` (test only; the default is `Private`): no address and no subnet are needed, and the group is not reachable from the internet. Use `Public` only to reach a test container from a laptop. For a private test or real use, remove that line and set `subnet_id` to `snet-lira-aci-<env>-cin` from the foundation (delegated to `Microsoft.ContainerInstance/containerGroups`, used by nothing else). The test tfvars run a public sample image; a private group needs a route out to pull it (or use a private registry).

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
  subnet_id           = data.azurerm_subnet.aci.id # always a private address in this subnet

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
| `ip_address_type` | `Private` (default, needs `subnet_id`), `Public` (TEST ONLY) or `None` (no address); the last two need `subnet_id` null | `string` | `Private` | no |
| `subnet_id` | Delegated subnet (`snet-lira-aci-<env>-cin`); required for `Private`, must be null for `Public` and `None` | `string` | `null` | no (yes when `Private`) |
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
| `ip_address` | The private address in the subnet |

## Security

- Network exposure: private by default: a private address in the delegated subnet. `Public` (internet address) and `None` (no address) are for module tests only and are never used in prod. Preconditions fail the plan when `Private` has no subnet or `Public`/`None` has one.
- Identity and access: no role beyond `Contributor` on `rg-lira-dev-cin` is needed. Pulling from the registry needs the `AcrPull` role for the identity (assigned by the `identity` module).
- Secrets: `secure_environment_variables` is sensitive and is set with `TF_VAR_secure_environment_variables`; it is kept in state, so state access is protected (DESIGN.md section 7).

## Dependencies

A delegated subnet (`liraspaces-foundation`, to be added). For registry pulls: `container-registry` and `identity`.

## Environment differences

None.

## Tested

Not yet applied.

## Cost

Billed per second for the CPU and memory of running containers. A group left running costs money: destroy after the test.

## Known issues and open questions

- The foundation creates the delegated subnet in code (not applied yet); a private test needs it, a test with `ip_address_type` `None` or `Public` does not.
- `Microsoft.ContainerInstance` must be registered before the first apply (azurerm 5 registers nothing by default); it is not on the list checked on 5 Dec.
- Not supported: volumes, probes, init containers, DNS settings, GPU, diagnostics to Log Analytics (it needs a workspace key, a secret).
- A `Public` group is open to the internet; destroy it after the test. The `ip_address` output is the private, public or (for `None`) empty address.
- A private group pulling a public image needs outbound internet through the VNet (for example the firewall); confirm on the first test.
