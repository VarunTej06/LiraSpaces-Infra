# load-balancer

Creates a Standard load balancer, internal (default) or public, with a backend pool, health probes and rules. It spreads TCP or UDP traffic over virtual machines.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_lb.load_balancer` | `lb-lira-<role>-<env>-cin` | Standard SKU; frontend `fe-lira-lb<role>-<env>-cin` |
| `azurerm_public_ip.public_ip` | `pip-lira-lb<role>-<env>-cin` | Only when `internal = false`; Standard, static |
| `azurerm_lb_backend_address_pool.backend_address_pool` | `bep-lira-lb<role>-<env>-cin` | |
| `azurerm_lb_probe.probe` | the key in `probes` | One per probe |
| `azurerm_lb_rule.load_balancing_rule` | the key in `rules` | One per rule |
| `azurerm_network_interface_backend_address_pool_association.backend_pool_association` | none | One per entry of `backend_network_interfaces` |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The test tfvars make an internal load balancer with an empty pool. To test with a backend, apply the `virtual-machine` module first and uncomment the entry in `env/terraform.tfvars`; destroy this module before the VM.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root (an environment folder passes names and ids in; the module has no data blocks):

```hcl
module "web_load_balancer" {
  source = "../infra-modules/load-balancer"

  subscription_id     = var.subscription_id
  environment         = var.environment
  role                = "web"
  resource_group_name = data.azurerm_resource_group.resource_group.name
  subnet_id           = data.azurerm_subnet.vm.id # internal = true is the default

  probes = { http = { protocol = "Http", port = 80, request_path = "/" } }
  rules  = { http = { frontend_port = 80, backend_port = 80, probe_key = "http" } }

  backend_network_interfaces = {
    web = {
      network_interface_id  = module.web_vm.network_interface_id
      ip_configuration_name = module.web_vm.ip_configuration_name
    }
  }

  tags = merge(local.common_tags, { DataClassification = "Internal" })

  # Uncommented once the module provider blocks are removed.
  # depends_on = [module.web_vm]
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `role` | What the load balancer serves, e.g. `web` | `string` | none | yes |
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | defaults | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `internal` | `true`: private frontend. `false`: public IP | `bool` | `true` | no |
| `subnet_id` | Frontend subnet; required when internal, null when public (a precondition) | `string` | `null` | no |
| `probes` | Map by name: `protocol` ("Tcp"), `port`, `request_path`, `interval_in_seconds` (15), `number_of_probes` (2) | `map(object)` | `{}` | no |
| `rules` | Map by name: `protocol` ("Tcp"), `frontend_port`, `backend_port`, `probe_key`, `idle_timeout_in_minutes` (4) | `map(object)` | `{}` | no |
| `backend_network_interfaces` | Map by a fixed name: `network_interface_id`, `ip_configuration_name` | `map(object)` | `{}` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the load balancer |
| `name` | Name of the load balancer |
| `backend_address_pool_id` | Id of the backend pool |
| `private_ip_address` | Private frontend IP (internal), else null |
| `public_ip_address` | Public frontend IP (public), else null |

## Security

- Network exposure: internal by default. A public load balancer (`internal = false`) is reachable from the internet only where the backends' NSG allows the backend port; the foundation's `vm` NSG denies internet traffic until a rule is added.
- Identity and access: no Azure role beyond `Contributor` on `rg-lira-dev-cin` is needed. No roles assigned.
- Encryption and TLS: a load balancer works at the TCP/UDP level and does not terminate TLS; the backends must do that.
- Secrets: none.

## Dependencies

For an internal one, a subnet (`liraspaces-foundation`). For backends, network cards in the same VNet (`virtual-machine`). The test rule checks port 22.

## Environment differences

None.

## Tested

Not yet applied.

## Cost

A Standard load balancer is charged by the number of rules per hour and the data processed; a public one also pays for its public IP.

## Known issues and open questions

- azurerm 5.x registers no resource providers by default. The subscription owner must register `Microsoft.Network` once, otherwise `apply` fails with `MissingSubscriptionRegistration` (a guest with Contributor on one resource group cannot register it).
- A VM in the backend pool of an internal Standard load balancer may lose Azure's default outbound internet access. Check this on the first test with a VM; a NAT gateway (not yet decided) is the usual fix.
- The public load balancer keeps the provider default for outbound SNAT through its rules; no separate outbound rules are created.
- An internal frontend can only be tested from a machine inside the VNet. In the portal, check the backend pool and the health probe status (metrics).
- Gateway SKU, HA ports (`All` protocol), inbound NAT rules and outbound rules are not supported by this module.
- Liraspaces' services table (DESIGN.md section 1) does not list a load balancer; the ticket and its use are still to be assigned.
