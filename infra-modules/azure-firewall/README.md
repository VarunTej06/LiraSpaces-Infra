# azure-firewall

The default SKU is Premium (TLS inspection and intrusion detection are available); Standard by variable. Basic is not offered. Threat intelligence blocks bad traffic by default.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_firewall.firewall` | `afw-lira-<env>-cin` | `AZFW_VNet`; IP configurations `ipconfig-lira-afw-<env>-cin` and `ipconfig-lira-afwmgmt-<env>-cin` |
| `azurerm_firewall_policy.firewall_policy` | `afwp-lira-<env>-cin` | Same tier as the firewall; threat intelligence mode; optional DNS proxy |
| `azurerm_firewall_policy_rule_collection_group.rule_collection_group` | `rcg-lira-<key>-<env>-cin` | One per entry of `rule_collection_groups` |
| `azurerm_public_ip.firewall_public_ip` | `pip-lira-afw-<env>-cin` | Standard, static |
| `azurerm_public_ip.management_public_ip` | `pip-lira-afwmgmt-<env>-cin` | Only when `management_subnet_id` is set (forced tunnelling) |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The firewall subnet must exist first: the owner adds `AzureFirewallSubnet` (at least /26) to the foundation (DESIGN.md section 11, decision 3). A firewall costs money every hour it exists: destroy right after the test.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root:

```hcl
module "firewall" {
  source = "../infra-modules/azure-firewall"

  subscription_id      = var.subscription_id
  environment          = var.environment
  resource_group_name  = data.azurerm_resource_group.resource_group.name
  firewall_subnet_id   = data.azurerm_subnet.firewall.id
  management_subnet_id = data.azurerm_subnet.firewall_management.id

  tags = merge(local.common_tags, { DataClassification = "Internal" })

  # Uncommented once the module provider blocks are removed.
  # depends_on = [module.virtual_network]
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | defaults | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `firewall_subnet_id` | Id of the subnet named exactly `AzureFirewallSubnet` | `string` | none | yes |
| `management_subnet_id` | Id of the subnet named exactly `AzureFirewallManagementSubnet`; only for forced tunnelling | `string` | `null` | no |
| `zones` | Availability zones, subset of `1`, `2`, `3` | `list(string)` | `[]` | no |
| `sku_tier` | `Standard` or `Premium` (Basic is not offered) | `string` | `Premium` | no |
| `threat_intelligence_mode` | `Deny`, `Alert` or `Off` | `string` | `Deny` | no |
| `dns_proxy_enabled` | Firewall answers DNS for the VNet | `bool` | `false` | no |
| `rule_collection_groups` | Map by key: `priority` (100 to 65000), `network_rule_collections`, `application_rule_collections` (each with `priority`, `action` Allow or Deny, `rules`) | `map(object)` | `{}` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the firewall |
| `name` | Name of the firewall |
| `firewall_policy_id` | Resource id of the firewall policy |
| `private_ip_address` | Private address in the VNet (next hop for a route table) |
| `public_ip_address` | Public address of the firewall |

## Security

- Network exposure: the firewall has a public IP for outbound traffic of the VNet (source address translation); nothing listens on it unless a rule says so. With no rules it denies all traffic that is routed through it.
- Identity and access: no Azure role beyond `Contributor` on `rg-lira-dev-cin` is needed; no roles assigned. The subnets are in the same VNet, so the caller needs `Microsoft.Network/virtualNetworks/subnets/join/action`, which Contributor includes.
- Threat intelligence is `Deny` by default: known bad addresses are blocked, not only logged.
- Secrets: none.

## Dependencies

`liraspaces-foundation` (resource group, VNet and the firewall subnet, once added).

## Environment differences

None.

## Tested

Not yet applied.

## Cost

A firewall is charged every hour it exists, plus data processed, and the Premium tier costs more than Standard. It is among the most expensive modules here. The trial subscription has limited credit: destroy straight after the test.

## Known issues and open questions

- The foundation does not create the firewall subnet yet (DESIGN.md section 11, decision 3).
- azurerm 5.x registers no resource providers by default. `Microsoft.Network` must be registered (it is, as checked on 5 Dec).
- Not supported by this module: NAT rule collections, IP groups, virtual hub firewalls, route tables, diagnostic settings (use `monitor-diagnostics`).
- TLS inspection and intrusion detection (IDPS) settings are not exposed yet: the policy gets the tier only. Add them when a workload needs them.
- Liraspaces' apps do not need a firewall today; the ticket and its use are still to be assigned.
