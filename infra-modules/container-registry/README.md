# container-registry

Creates the Azure Container Registry that stores the Liraspaces web and API images, and lets the listed identities pull from it. No admin user, so there is no registry password.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-12 |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_container_registry.container_registry` | `acrlira<env>cin` (`acrlira<env>01cin` with `unique_suffix`) | SKU Premium by default, admin user and anonymous pull off, public access off by default |
| `azurerm_role_assignment.acr_pull` | (Azure generates a GUID) | `AcrPull` for each entry of `pull_principal_ids` |

## Usage

Not run on its own (decided 9 Dec 2026): this module has no provider block, so it is used from a root only (`liraspaces-dev`, `liraspaces-prod`), whose provider holds the subscription. That lets the root put an active `depends_on` on the call. `env/terraform.tfvars` keeps the test values for reference.

From a root (an environment folder passes names and ids in; the module has no data blocks):

```hcl
module "container_registry" {
  source              = "../infra-modules/container-registry"
  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name

  # Premium with public access off is the default. The map keys are fixed labels.
  pull_principal_ids = {
    web = module.identity.principal_ids["web"]
    api = module.identity.principal_ids["api"]
  }

  tags = merge(local.common_tags, { DataClassification = "Internal" })

  # depends_on = [module.identity]
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | `centralindia` / `cin` | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `unique_suffix` | Empty or two digits, placed before the region when the name is taken | `string` | `""` | no |
| `sku` | `Basic`, `Standard` or `Premium` | `string` | `"Premium"` | no |
| `public_network_access_enabled` | `false` needs Premium (a precondition) | `bool` | `false` | no |
| `allowed_ip_addresses` | IPs or CIDRs allowed in while public access is on (Premium only; ignored while it is off); with entries everything else is denied. Sensitive; `TF_VAR_allowed_ip_addresses`. IP rules are ignored after creation (`ignore_changes`), so portal edits stay | `list(string)` | `[]` | no |
| `pull_principal_ids` | Map of fixed label to principal id (managed identity or service principal) given `AcrPull` | `map(string)` | `{}` | no |
| `tags` | Caller tags: all 12 required keys, no `@` in values; `Environment` must equal `environment` | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the registry |
| `name` | Name of the registry |
| `login_server` | `<name>.azurecr.io` |

## Security

- Network exposure: public access off by default; images are then reached only through a private endpoint (sub-resource `registry`, zone `privatelink.azurecr.io`). With public access on, sign-in is still required.
- Identity and access: roles the person testing needs beyond Contributor on `rg-lira-dev-cin`:
  - none with `pull_principal_ids = {}`;
  - `Role Based Access Control Administrator` (or `User Access Administrator` or `Owner`) on the resource group, only if `pull_principal_ids` is used.
- Encryption and TLS: encrypted at rest by the service; HTTPS only.
- Secrets: none. The admin user is off.

## Dependencies

The resource group. The identities in `pull_principal_ids` (`identity` module). A private endpoint and DNS zone when public access is off.

## Environment differences

| Setting | Dev / test | Prod |
|---|---|---|
| `sku` | `Basic` for a module test | `Premium` |
| `public_network_access_enabled` | `true` for a module test | `false` |

## Tested

Not yet applied.

## Cost

A daily charge that depends on the SKU (Premium is the most expensive), plus storage above the included amount and outbound data.

## Known issues and open questions

- azurerm 5.x registers no resource providers by default. The subscription owner must register `Microsoft.ContainerRegistry` once, otherwise `apply` fails with `MissingSubscriptionRegistration` (a guest with Contributor on one resource group cannot register it).
- With public access off, a pipeline or laptop outside the VNet cannot push images: the build agent must be in the VNet (or the build must run elsewhere with public access on).
- Image retention, geo-replication and zone redundancy are not configured.
- The registry uses the default role mode, in which `AcrPull` applies. Do not switch it to repository-permission (ABAC) mode without changing the role.
