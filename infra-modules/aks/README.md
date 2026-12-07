# aks

Creates an AKS (Kubernetes) cluster with Azure CNI overlay networking, Microsoft Entra sign-in with Azure RBAC, workload identity, no local accounts and a private API by default. It has one autoscaling system node pool.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_kubernetes_cluster.kubernetes_cluster` | `aks-lira-<env>-cin` | Node resource group `rg-lira-aksnodes-<env>-cin`; system-assigned identity; sku tier Free |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The test tfvars make a public API and let Azure create its own network, so no subnet is needed; pass your address with `TF_VAR_authorized_ip_ranges` (never commit it). One small node is the cheapest test. After the apply, give yourself the role `Azure Kubernetes Service RBAC Cluster Admin` on the cluster to use `kubectl`.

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
  node_subnet_id      = data.azurerm_subnet.aks.id # private_cluster_enabled = true is the default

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
| `sku_tier` | `Free`, `Standard` or `Premium` | `string` | `Free` | no |
| `private_cluster_enabled` | Private API (default) or public | `bool` | `true` | no |
| `authorized_ip_ranges` | Who may reach a public API; only when not private | `list(string)` | `[]` | no |
| `admin_group_object_ids` | Entra groups that administer the cluster | `list(string)` | `[]` | no |
| `log_analytics_workspace_id` | Workspace for container monitoring | `string` | `null` | no |
| `node_subnet_id` | Node subnet; null lets Azure create a network (test only) | `string` | `null` | no |
| `node_vm_size` | Node size | `string` | `Standard_B2s` | no |
| `node_min_count` / `node_max_count` | Autoscale limits | `number` | `1` / `3` | no |
| `zones` | Availability zones | `list(string)` | `[]` | no |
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

- Network exposure: private API by default. A public API (test only) is limited by `authorized_ip_ranges`; pass your address with `TF_VAR_authorized_ip_ranges`.
- Identity and access: `local_account_disabled = true`, so access is by Microsoft Entra and Azure RBAC only. Creating the cluster needs `Contributor`; assigning the cluster roles needs Role Based Access Control Administrator.
- Workload identity and the OIDC issuer are on, so pods need no passwords.
- Secrets: none. No kubeconfig is output.

## Dependencies

`liraspaces-foundation` for the node subnet (`snet-lira-aks`, to be added); `log-analytics` for monitoring; `container-registry` (the kubelet identity needs `AcrPull`). A private cluster is reached from the VNet, for example from the deployment agent.

## Environment differences

Use `Standard` sku tier, more than one node, zones and `private_cluster_enabled = true` in prod.

## Tested

Not yet applied.

## Cost

The Free tier has no management fee; the nodes are ordinary virtual machines charged every hour, plus disks and the load balancer in the node resource group. Destroy after the test.

## Known issues and open questions

- `Microsoft.ContainerService` must be registered before the first apply; it is not on the list checked on 5 Dec.
- Trial subscriptions often have low VM core quota in Central India; `Standard_B2s` may be unavailable. Try another size.
- Not supported: extra node pools, user-assigned or custom DNS for a private cluster, ingress add-ons, Azure Policy, Defender, maintenance windows.
- azurerm 5 requires a `node_provisioning_profile` block; the module sets `mode = "Manual"`. Confirm on the first test.
- Liraspaces runs its apps on Container Apps; this module is for workloads that need Kubernetes.
