# liraspaces-foundation

One set of code, three environments. For each environment it creates `rg-lira-<env>-cin`, `vnet-lira-<env>-cin` and ten subnets (four base subnets, five for the private-only modules, and `AzureFirewallSubnet`). It reuses the `resource-group`, `network-security-group` and `virtual-network` modules. Each environment has its own state in its own container of `saliratfstatesharedcin`.

## Network plan

| | dev | prod |
|---|---|---|
| VNet | 10.10.0.0/16 | 10.30.0.0/16 |
| `snet-lira-pe-<env>-cin` | 10.10.0.0/27 | 10.30.0.0/27 |
| `snet-lira-vm-<env>-cin` | 10.10.0.32/27 | 10.30.0.32/27 |
| `snet-lira-agents-<env>-cin` | 10.10.0.64/27 | 10.30.0.64/27 |
| `snet-lira-cae-<env>-cin` (delegated to `Microsoft.App/environments`) | 10.10.0.128/26 | 10.30.0.128/26 |
| `AzureFirewallSubnet` (fixed name; no delegation, no NSG) | 10.10.1.0/26 | 10.30.1.0/26 |
| `snet-lira-agw-<env>-cin` (Application Gateway v2; own subnet, no delegation) | 10.10.1.64/26 | 10.30.1.64/26 |
| `snet-lira-aci-<env>-cin` (delegated to `Microsoft.ContainerInstance/containerGroups`) | 10.10.1.128/27 | 10.30.1.128/27 |
| `snet-lira-app-<env>-cin` (delegated to `Microsoft.Web/serverFarms`; shared by App Service, Function App and Logic App) | 10.10.1.192/26 | 10.30.1.192/26 |
| `snet-lira-func-<env>-cin` (delegated to `Microsoft.App/environments`; Flex Consumption function app) | 10.10.2.0/26 | 10.30.2.0/26 |
| `snet-lira-aks-<env>-cin` (AKS nodes; Azure CNI overlay) | 10.10.2.64/26 | 10.30.2.64/26 |

Each subnet except `AzureFirewallSubnet` has its own NSG (`nsg-lira-<key>-<env>-cin`) with Azure's default rules for now; Azure allows no NSG on `AzureFirewallSubnet`, so it is made as a separate resource in `main.tf` (its name is fixed, so the `virtual-network` module cannot build it) and is not in the `subnets` map. The `agw` NSG also carries the two inbound rules Application Gateway v2 needs (`GatewayManager` on 65200-65535, and Internet on 80 and 443). `AzureFirewallManagementSubnet` (forced tunnelling only) is not created. `pe` uses `private_endpoint_network_policies = "NetworkSecurityGroupEnabled"` (its NSG applies to private endpoints) and `default_outbound_access_enabled = false` (no internet needed); `vm`, `agents` and `cae` keep default outbound access until a NAT gateway is decided.

The new subnets sit in 10.x.1.0 to 10.x.2.127; the /16 VNet space was large enough, so it is unchanged. 10.0.0.0/16 is reserved for a hub. Azure's smallest subnet is /29; Container Apps with workload profiles needs at least /27, so `cae` gets a /26.

## Run it

`lira-state-bootstrap` must have run first. Choose the environment at `init` and in `-var-file` (they must match):

```
az login
terraform init -reconfigure -backend-config="container_name=tfstate-dev"
terraform plan  -var-file=env/dev.tfvars
terraform apply -var-file=env/dev.tfvars
```

Use `container_name=tfstate-prod` with `env/prod.tfvars`. Re-run `init -reconfigure` whenever you switch environment. A `check` block warns at plan if `var.environment` and the resource group disagree: read the plan before applying.

After the first apply, copy `terraform output` into the dev table in `CONTRIBUTING.md`.

## Inputs

| Name | Description |
|---|---|
| `environment` | `dev` or `prod` |
| `address_space` | VNet CIDR blocks |
| `subnets` | Map keyed by `pe`, `cae`, `vm`, `agents`, `agw`, `aci`, `app`, `func`, `aks` (see the `virtual-network` module) |
| `special_subnets` | Subnets whose name Azure fixes, keyed by that name: `AzureFirewallSubnet`, `AzureFirewallManagementSubnet`, `AzureBastionSubnet`, `GatewaySubnet`, `RouteServerSubnet`; `address_prefix` /26 or larger (/27 for the last two); no NSG |
| `subscription_id` | Subscription id (not a secret), in each env tfvars |
| `network_security_groups` | NSGs keyed by subnet key (not for `AzureFirewallSubnet`), each with optional `rules` (see the `network-security-group` module) |
| `resource_group_lock_enabled` | Lock on the resource group; `false` while testing |
| `tags` | Base tags: Application, Owner, CostCenter (`CC-Foundation`), CostCenterEnvironment (`CC-Foundation-<Env>`), ManagedBy, Repository, Purpose, BusinessContact, SupportContact, Criticality |
| `location`, `location_short` | Only `centralindia`, `cin` |

## Outputs

`resource_group_name`, `vnet_name`, `vnet_id`, `subnet_ids` (keyed by `pe`, `cae`, `vm`, `agents`, `agw`, `aci`, `app`, `func`, `aks`) and `special_subnet_ids`, `firewall_subnet_id` (`AzureFirewallSubnet`).

## Later

The agent VM and the private DNS zones for each environment are added here (DESIGN.md section 2).
