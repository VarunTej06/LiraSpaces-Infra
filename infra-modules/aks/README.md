# aks

Creates an AKS (Kubernetes) cluster on the Standard tier (financially backed SLA) with Azure CNI overlay networking, Microsoft Entra sign-in with Azure RBAC, workload identity, no local accounts and a private API by default. For module tests only, `private_cluster_enabled = false` gives a public API (limit it with `authorized_ip_ranges`); production never sets it (DESIGN.md rule 27). It has one autoscaling system node pool of 4-core nodes spread over three zones, in a subnet of the VNet.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_kubernetes_cluster.kubernetes_cluster` | `aks-lira-<env>-cin` | Node resource group `rg-lira-aksnodes-<env>-cin`; system-assigned identity; sku tier Standard |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The test tfvars set `private_cluster_enabled = false` (test only; the default is private), leave `node_subnet_id` null (Azure then creates its own node network) and use one `Standard_D4ds_v5` node (4 cores, saves quota; the three zones stay in the config). Put your own address in `TF_VAR_authorized_ip_ranges` (for example `["x.x.x.x/32"]`), never in a file. For a private test or real use, remove `private_cluster_enabled`, set `node_subnet_id` to `snet-lira-aks-<env>-cin` from the foundation (three nodes, one per zone, need 12 cores of quota), and run `terraform` and `kubectl` from a machine in the VNet (the agents subnet). After the apply, give yourself the role `Azure Kubernetes Service RBAC Cluster Admin` on the cluster to use `kubectl`.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root:

```hcl
module "aks" {
  source = "../infra-modules/aks"

  subscription_id     = var.subscription_id
  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  node_subnet_id      = data.azurerm_subnet.aks.id # private cluster by default

  log_analytics_workspace_id = module.log_analytics.id

  tags = merge(local.common_tags, { DataClassification = "Internal" })

  # Uncommented once the module provider blocks are removed.
  # depends_on = [module.log_analytics]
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
| `kubernetes_version` | e.g. `1.31`; null uses Azure's recommended version | `string` | `null` | no |
| `sku_tier` | `Standard` or `Premium` (Free is not offered) | `string` | `Standard` | no |
| `outbound_type` | `loadBalancer` or `userDefinedRouting` (route table to the firewall) | `string` | `loadBalancer` | no |
| `admin_group_object_ids` | Entra groups that administer the cluster | `list(string)` | `[]` | no |
| `log_analytics_workspace_id` | Workspace for container monitoring | `string` | `null` | no |
| `private_cluster_enabled` | `true`: the API has no public address. `false` is TEST ONLY; off in prod | `bool` | `true` | no |
| `authorized_ip_ranges` | CIDRs allowed to reach a public API; only with `private_cluster_enabled = false`; set with `TF_VAR_authorized_ip_ranges` | `list(string)` | `[]` | no |
| `node_subnet_id` | Node subnet (`snet-lira-aks-<env>-cin`); required for a private cluster; null lets Azure create its network (test only) | `string` | `null` | no (yes when private) |
| `node_vm_size` | Node size (D, E or F series; burstable B is not accepted) | `string` | `Standard_D4ds_v5` | no |
| `node_min_count` / `node_max_count` | Autoscale limits | `number` | `3` / `5` | no |
| `zones` | Availability zones | `list(string)` | `["1","2","3"]` | no |
| `pod_cidr` / `service_cidr` | Pod and service ranges; must not overlap the VNets | `string` | `10.244.0.0/16` / `10.250.0.0/16` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the cluster |
| `name` | Name of the cluster |
| `node_resource_group_name` | The group Azure fills with nodes and disks |
| `oidc_issuer_url` | Issuer for workload identity |
| `principal_id` | Object id of the cluster identity |
| `kubelet_object_id` | Kubelet identity; give it `AcrPull` on the registry |

## Security

- Network exposure: private by default: the API has no public address or public FQDN (`private_cluster_public_fqdn_enabled` stays false). `private_cluster_enabled = false` is for module tests only and is never set in prod; limit a public API with `authorized_ip_ranges`. Preconditions fail the plan when a private cluster has no `node_subnet_id` or when `authorized_ip_ranges` is set on a private one. Outbound traffic leaves by the cluster's load balancer (`loadBalancer`) or through your firewall (`userDefinedRouting`); the second is the stricter choice, once the route table exists.
- Identity and access: `local_account_disabled = true`, so access is by Microsoft Entra and Azure RBAC only. Creating the cluster needs `Contributor`; assigning the cluster roles needs Role Based Access Control Administrator.
- Workload identity and the OIDC issuer are on, so pods need no passwords.
- Secrets: none. No kubeconfig is output.

## Dependencies

`liraspaces-foundation` for the node subnet (`snet-lira-aks`, to be added); `log-analytics` for monitoring; `container-registry` (the kubelet identity needs `AcrPull`). A private cluster is reached from the VNet, for example from the deployment agent.

## Environment differences

Use the `Premium` tier and `userDefinedRouting` through the firewall in prod; add more nodes if the load needs them.

## Tested

Not yet applied.

## Cost

The Standard tier has a per-cluster management fee; the three 4-core nodes are ordinary virtual machines charged every hour, plus disks and the load balancer in the node resource group. Destroy after the test.

## Known issues and open questions

- `Microsoft.ContainerService` must be registered before the first apply; it is not on the list checked on 5 Dec.
- Trial subscriptions often have low VM core quota in Central India; `Standard_D4ds_v5` x 3 needs 12 cores. Try a smaller D size or fewer nodes if the quota is short.
- Not supported: extra node pools, user-assigned or custom DNS for a private cluster, ingress add-ons, Azure Policy, Defender, maintenance windows.
- azurerm 5 requires a `node_provisioning_profile` block; the module sets `mode = "Manual"`. Confirm on the first test.
- A test with a public API exposes it to the internet (empty `authorized_ip_ranges` allows everyone); destroy the cluster after the test. A test with a null `node_subnet_id` uses an Azure-made network; confirm the overlay settings on the first test.
- Liraspaces runs its apps on Container Apps; this module is for workloads that need Kubernetes.
