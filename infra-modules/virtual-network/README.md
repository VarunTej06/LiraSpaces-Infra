# virtual-network

Creates a virtual network and its subnets. Liraspaces uses it for private endpoints, the Container Apps environment, VMs and (later) the deployment agent.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-9 |
| Status | Drafted: `fmt` and `validate` pass; not yet applied |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_virtual_network.virtual_network` | `vnet-lira-[role]-<env>-cin` | Address space from the caller |
| `azurerm_subnet.subnet["<key>"]` | `snet-lira-<key>-<env>-cin` | One per entry of `subnets`; optional delegation and service endpoints |
| `azurerm_subnet_network_security_group_association.network_security_group_association["<key>"]` | none | One per entry of `network_security_group_ids`; attaches the NSG to that subnet |

## Usage

Standalone (test network `vnet-lira-test-dev-cin`, range 10.99.0.0/16, in `rg-lira-dev-cin`):

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root:

```hcl
module "virtual_network" {
  source                     = "../infra-modules/virtual-network"
  subscription_id            = var.subscription_id
  environment                = var.environment
  resource_group_name        = module.resource_group.name
  address_space              = var.address_space
  subnets                    = var.subnets
  network_security_group_ids = module.network_security_group.network_security_group_ids
  tags                       = local.common_tags
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `role` | Optional role word in the VNet name | `string` | `""` | no |
| `location` | Only `centralindia` is accepted | `string` | `"centralindia"` | no |
| `location_short` | Only `cin` is accepted | `string` | `"cin"` | no |
| `resource_group_name` | Existing resource group, `rg-lira-...-cin` | `string` | none | yes |
| `address_space` | CIDR blocks of the VNet | `list(string)` | none | yes |
| `subnets` | Map keyed by role (`pe`, `cae`, `vm`, `agents`): `address_prefix`, optional `delegation` (`service_name`, `actions`), `service_endpoints`, `private_endpoint_network_policies` (whether NSG rules and route tables apply to private endpoints: `Disabled`, `Enabled`, `NetworkSecurityGroupEnabled`, `RouteTableEnabled`), `default_outbound_access_enabled` (default `true`; `false` makes a private subnet) | `map(object)` | none | yes |
| `network_security_group_ids` | NSG ids keyed by subnet key; keys must be subnet keys | `map(string)` | `{}` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `vnet_name` | Name of the VNet |
| `vnet_id` | Resource id of the VNet |
| `subnet_ids` | Map of subnet key to subnet id |
| `subnet_names` | Map of subnet key to subnet name |

## Security

- Network exposure: the module creates no public IPs and no NSGs; it only attaches the NSGs it is given (made by the `network-security-group` module). `default_outbound_access_enabled = false` removes a subnet's implicit internet access.
- Subnets must be /29 or larger (a validation), and must sit inside `address_space` (a precondition on each subnet).
- Secrets: none.

## Dependencies

An existing resource group, passed in by name. For NSGs, the `network-security-group` module (its `network_security_group_ids` output goes into `network_security_group_ids` here, both keyed by subnet key).

## Environment differences

Only the address space and subnet ranges: dev 10.10.0.0/16, prod 10.30.0.0/16 (see `liraspaces-foundation/env/`).

## Tested

Not yet applied. Fill this in after the first `apply` and `destroy`.

## Cost

A VNet and its subnets are free; private endpoints, NAT and peering are charged separately.

## Known issues and open questions

None. The Container Apps subnet is delegated to `Microsoft.App/environments` with the action `Microsoft.Network/virtualNetworks/subnets/join/action`, set in tfvars.
