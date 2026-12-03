# network-security-group

Creates network security groups (NSGs) and their rules, one NSG per entry of a map. Liraspaces uses one NSG per subnet (`pe`, `cae`, `vm`, `agents`); the `virtual-network` module attaches them.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: `fmt` and `validate` pass; plan checked; not yet applied |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_network_security_group.network_security_group["<key>"]` | `nsg-lira-<key>-<env>-cin` | One per entry of `network_security_groups`; tagged |
| `azurerm_network_security_rule.network_security_rule["<key>/<rule>"]` | the rule key | One per rule; separate resources, not inline blocks |

A rule can name several ports and prefixes (lists). A one-element list is sent to Azure as the singular argument, a longer list as the plural one.

With no rules, Azure's default rules apply: VNet traffic allowed, load balancer allowed, Internet inbound denied, outbound allowed.

## Usage

Standalone (test NSG `nsg-lira-test-dev-cin` with one example rule, in `rg-lira-dev-cin`):

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root (the keys are the subnet keys):

```hcl
module "network_security_group" {
  source                  = "../infra-modules/network-security-group"
  subscription_id         = var.subscription_id
  environment             = var.environment
  resource_group_name     = module.resource_group.name
  network_security_groups = var.network_security_groups
  tags                    = local.common_tags
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `location` | Only `centralindia` is accepted | `string` | `"centralindia"` | no |
| `location_short` | Only `cin` is accepted | `string` | `"cin"` | no |
| `resource_group_name` | Existing resource group, `rg-lira-...-cin` | `string` | none | yes |
| `network_security_groups` | Map keyed by role: each has optional `rules`, a map keyed by rule name with `priority` (100 to 4096, unique per direction), `direction`, `access`, `protocol`, `source_port_ranges` (list, default `["*"]`), `destination_port_ranges`, `source_address_prefixes`, `destination_address_prefixes` (all lists, at least one entry; one value or several), `description` | `map(object)` | none | yes |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `network_security_group_ids` | Map of NSG key to NSG id (pass to the `virtual-network` module) |
| `network_security_group_names` | Map of NSG key to NSG name |

## Security

- Network exposure: an NSG only filters traffic; it creates nothing public. Add `Allow` rules narrowly (a specific port and source), never `*` from `Internet` without a reason.
- Validations reject a priority outside 100 to 4096, a duplicate priority in one direction, and a bad direction, access or protocol.
- Secrets: none.

## Dependencies

An existing resource group, passed in by name. The NSG keys should equal the subnet keys so the `virtual-network` module can attach them.

## Environment differences

None in the module. Rules are set per environment in the root's tfvars.

## Tested

Plan checked in `liraspaces-foundation` (4 NSGs, 4 associations). Not yet applied. Fill this in after the first `apply` and `destroy`.

## Cost

NSGs and rules are free. Flow logs, if turned on later, are charged.

## Known issues and open questions

- The Container Apps subnet (`cae`) needs specific rules before the Container Apps environment is created. They are added to the foundation tfvars when that module arrives.
- Application security groups as a rule source or destination are not supported yet; add them when a service needs them.
