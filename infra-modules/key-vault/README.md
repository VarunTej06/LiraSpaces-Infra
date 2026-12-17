# key-vault

Creates the Key Vault that holds Liraspaces secrets (database password, OAuth client secret, token encryption key, connection strings). Access is by Azure roles only; public network access is off by default.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-11 |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_key_vault.key_vault` | `kv-lira-<env>-cin` (`kv-lira-<env>-01-cin` with `unique_suffix`) | RBAC authorization, firewall default Deny, purge protection on by default |
| `azurerm_role_assignment.role_assignment` | (Azure generates a GUID) | One per entry of `role_assignments`, scoped to the vault |

## Usage

Not run on its own (decided 9 Dec 2026): this module has no provider block, so it is used from a root only (`liraspaces-dev`, `liraspaces-prod`), whose provider holds the subscription. That lets the root put an active `depends_on` on the call. `env/terraform.tfvars` keeps the test values for reference.

From a root (an environment folder passes names and ids in; the module has no data blocks):

```hcl
module "key_vault" {
  source              = "../infra-modules/key-vault"
  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  tenant_id           = data.azurerm_client_config.current.tenant_id

  public_network_access_enabled = false
  purge_protection_enabled      = var.environment == "prod"

  role_assignments = {
    "deployer-secrets" = {
      principal_id         = data.azurerm_client_config.current.object_id
      role_definition_name = "Key Vault Secrets Officer"
    }
  }

  tags = merge(local.common_tags, { DataClassification = "Confidential" })

  # depends_on = [module.virtual_network]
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
| `tenant_id` | Microsoft Entra tenant id | `string` | none | yes |
| `sku_name` | `standard` or `premium` | `string` | `"standard"` | no |
| `purge_protection_enabled` | Must be `true` in prod (a precondition); cannot be turned off once on | `bool` | `true` | no |
| `soft_delete_retention_days` | 7 to 90; cannot be changed later | `number` | `90` | no |
| `public_network_access_enabled` | Reach the vault over the internet, through the firewall | `bool` | `false` | no |
| `network_default_action` | `Deny` (default) or `Allow`: with public access on, `Allow` lets any address reach the vault (Entra token and role still needed). Dev only, never prod (a precondition) | `string` | `Deny` | no |
| `allowed_ip_addresses` | Sensitive; set with `TF_VAR_allowed_ip_addresses`. Needed when public access is on (a precondition) | `list(string)` | `[]` | no |
| `role_assignments` | Map of `{ principal_id, role_definition_name, principal_type (optional) }`; Key Vault roles only | `map(object)` | `{}` | no |
| `tags` | Caller tags: all 12 required keys, no `@` in values; `Environment` must equal `environment` | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the vault |
| `name` | Name of the vault |
| `vault_uri` | `https://<name>.vault.azure.net/` |

## Security

- Network exposure: public access off by default. When on, the firewall denies everything except `allowed_ip_addresses` and trusted Azure services. `network_default_action = "Allow"` (dev only, DESIGN.md 17 Dec 2026, to save the endpoint's cost) opens the firewall to any address; every request still needs an Entra token and an RBAC role, and prod refuses it. With public access off, secrets can only be read or written from inside the VNet through a private endpoint (`private-endpoint` module).
- Identity and access: roles the person testing needs beyond Contributor on `rg-lira-dev-cin`:
  - none to create the vault with `role_assignments = {}`;
  - `Role Based Access Control Administrator` (or `User Access Administrator` or `Owner`) on the resource group, only if `role_assignments` is used;
  - `Key Vault Secrets Officer` on the vault, only to read or write secrets (Contributor cannot);
  - to purge the deleted test vault on `destroy`: the permission `Microsoft.KeyVault/locations/deletedVaults/purge/action` at subscription scope (see Known issues).
- Encryption and TLS: secrets are encrypted at rest by the service; the endpoint is HTTPS only.
- Secrets: the module stores none. `allowed_ip_addresses` is sensitive (it is still recorded in state).

## Dependencies

The resource group. A private endpoint and the `privatelink.vaultcore.azure.net` zone when public access is off and something must reach the secrets.

## Environment differences

| Setting | Dev / test | Prod |
|---|---|---|
| `purge_protection_enabled` | `false` while testing | `true` (required) |
| `soft_delete_retention_days` | `7` | `90` |
| `public_network_access_enabled` | `true` only while testing | `false` |

A prod root that wants `prevent_destroy` or a delete lock sets it with the resource-group lock.

## Tested

Not yet applied.

## Cost

Charged per secret operation. `premium` adds a charge for hardware-protected keys.

## Known issues and open questions

- azurerm 5.x registers no resource providers by default. The subscription owner must register `Microsoft.KeyVault` once, otherwise `apply` fails with `MissingSubscriptionRegistration` (a guest with Contributor on one resource group cannot register it).
- `terraform destroy` with purge protection off also purges the vault (provider default). A guest with Contributor on the resource group only is expected to be refused (403) at that step, because purging is a subscription-level permission. The vault is then soft-deleted and the owner purges it: `az keyvault purge --name <name>`. Not confirmed by deploying.
- Creating a vault whose name is still soft-deleted makes the provider recover the old one (with its old secrets). Not confirmed how this behaves for a guest without subscription read access.
- Azure may report single IP addresses back with `/32`; if a later plan keeps showing a change to `ip_rules`, write them with `/32`.
- Subnet (service endpoint) firewall rules are not an input; private endpoints are the intended route.
