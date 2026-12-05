# private-dns-zone

Creates `privatelink.*` private DNS zones and links each to its VNets, so private endpoint names resolve to private addresses inside the VNet.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-24 |
| Status | Drafted: `fmt` and `validate` pass; not yet applied |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_private_dns_zone.private_dns_zone["<zone>"]` | The zone name fixed by Azure, e.g. `privatelink.vaultcore.azure.net` | One per entry of `zones` |
| `azurerm_private_dns_zone_virtual_network_link.vnet_link` | `vnetlink-lira-<role>[-<n>]-<env>-cin` | One per zone and VNet; no auto-registration |

## Usage

Standalone: put the real dev VNet id in `env/terraform.tfvars` first (the committed value is a placeholder).

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root:

```hcl
module "private_dns" {
  source              = "../infra-modules/private-dns-zone"
  environment         = var.environment
  resource_group_name = module.resource_group.name
  zones = {
    "privatelink.vaultcore.azure.net" = { role = "vault", vnet_ids = [module.virtual_network.vnet_id] }
  }
  tags = local.common_tags
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `location_short` | Only `cin`; used in link names (zones are global) | `string` | `"cin"` | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `zones` | Map keyed by zone name: `role` (for the link name) and `vnet_ids` | `map(object)` | none | yes |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `zone_ids` | Map of zone name to zone id; pass these to the private-endpoint module |
| `zone_names` | Names of the zones created |

## Security

- Network exposure: private zones are only visible to the linked VNets.
- Identity and access: none. Secrets: none.

## Dependencies

An existing resource group and VNet (the ids come from `liraspaces-foundation`).

## Environment differences

One VNet cannot link two zones of the same name, so dev and prod each have their own zones in their own groups.

## Tested

Not yet applied. Fill this in after the first `apply` and `destroy`.

## Cost

Each private DNS zone has a small monthly charge plus a per-query charge.

## Known issues and open questions

None.
