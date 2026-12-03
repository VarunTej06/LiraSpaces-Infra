# private-endpoint

Creates a private endpoint that gives a service (storage, Key Vault, PostgreSQL, registry) a private IP in our VNet, and registers it in the private DNS zones.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-25 |
| Status | Drafted: `fmt` and `validate` pass; not yet applied |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_private_endpoint.private_endpoint` | `pep-lira-<role>-<env>-cin` | NIC `nic-lira-pep<role>-<env>-cin`, connection `psc-lira-<role>-<env>-cin`, DNS zone group `pdzg-lira-<role>-<env>-cin` |

## Usage

Standalone: fill the placeholder ids in `env/terraform.tfvars` first (see the comments there); the target must be a resource you created.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root:

```hcl
module "kv_endpoint" {
  source               = "../infra-modules/private-endpoint"
  environment          = var.environment
  role                 = "kv"
  resource_group_name  = data.azurerm_resource_group.resource_group.name
  subnet_id            = data.azurerm_subnet.pe.id
  target_resource_id   = module.key_vault.id
  subresource_names    = ["vault"]
  private_dns_zone_ids = [module.private_dns.zone_ids["privatelink.vaultcore.azure.net"]]
  tags                 = local.common_tags
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `role` | What the endpoint reaches: `kv`, `blob`, `psql`, `acr` | `string` | none | yes |
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | defaults | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `subnet_id` | The `pe` subnet id | `string` | none | yes |
| `target_resource_id` | Id of the service to reach | `string` | none | yes |
| `subresource_names` | Exactly one group id, e.g. `["blob"]`, `["vault"]` | `list(string)` | none | yes |
| `private_dns_zone_ids` | `privatelink.*` zone ids (at least one, a precondition) | `list(string)` | none | yes |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the private endpoint |
| `name` | Name of the private endpoint |
| `private_ip_address` | Private IP the endpoint received |

## Security

- Network exposure: this module is what removes public exposure; the target should then have public access off.
- Identity and access: none. Secrets: none.

## Dependencies

The foundation VNet and `pe` subnet, the target resource, and a private DNS zone (private-dns-zone module).

## Environment differences

None.

## Tested

Not yet applied. Fill this in after the first `apply` and `destroy`.

## Cost

Each private endpoint is charged per hour, plus data processed.

## Known issues and open questions

An endpoint to a resource in another tenant needs manual approval: this module sets `is_manual_connection = false`, which suits the same tenant only.
