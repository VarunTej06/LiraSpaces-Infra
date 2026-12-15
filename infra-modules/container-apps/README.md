# container-apps

Creates a Container Apps environment inside our VNet and the container apps that run in it. Liraspaces uses it for the site (`web`) and the API (`api`).

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-16 |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_container_app_environment.container_app_environment` | `cae-lira-<env>-cin` | Workload profiles environment with the `Consumption` profile only, VNet integrated, logs handed to Azure Monitor (`logs_destination = "azure-monitor"`). Azure also creates a managed group `rg-lira-caeinfra-<env>-cin` for it |
| `azurerm_container_app.container_app` | `ca-lira-<key>-<env>-cin` | One per entry of `apps`; single revision mode, HTTPS ingress, optional identities, registry and Key Vault secrets |

## Usage

Not run on its own (decided 9 Dec 2026): this module has no provider block, so it is used from a root only (`liraspaces-dev`, `liraspaces-prod`), whose provider holds the subscription. That lets the root put an active `depends_on` on the call. `env/terraform.tfvars` keeps the test values for reference.

From a root (an environment folder passes names and ids in; the module has no data blocks):

```hcl
module "container_apps" {
  source = "../infra-modules/container-apps"
  environment              = var.environment
  resource_group_name      = data.azurerm_resource_group.resource_group.name
  infrastructure_subnet_id = data.azurerm_subnet.cae.id

  public_network_access_enabled = true # the site has public ingress

  registry_server      = module.container_registry.login_server
  registry_identity_id = module.identity.identity_ids["api"]

  apps = {
    api = {
      image        = "${module.container_registry.login_server}/lira-api:<tag>"
      target_port  = 3000
      identity_ids = [module.identity.identity_ids["api"]]
      secrets = {
        database-password = {
          env_name            = "DATABASE_PASSWORD"
          key_vault_secret_id = module.postgresql.password_secret_id # versionless
          identity_id         = module.identity.identity_ids["api"]
        }
      }
    }
  }

  tags = merge(local.common_tags, { DataClassification = "Internal" })

  # depends_on = [module.container_registry, module.identity, module.postgresql]
}
```

The environment only hands its logs to Azure Monitor. To send them to Log Analytics, the root also adds a `monitor-diagnostics` target for the environment id:

```hcl
module "diagnostics" {
  source = "../infra-modules/monitor-diagnostics"
  environment                = var.environment
  log_analytics_workspace_id = module.log_analytics.id

  targets = {
    cae = {
      target_resource_id  = module.container_apps.environment_id
      log_category_groups = ["allLogs"]
    }
  }

  tags = local.common_tags

  # depends_on = [module.log_analytics, module.container_apps]
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | defaults | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `infrastructure_subnet_id` | The delegated `cae` subnet id (/27 or larger) | `string` | none | yes |
| `public_network_access_enabled` | `false`: internal environment. `true`: public ingress possible. Changing it replaces the environment | `bool` | `false` | no |
| `registry_server` | `<name>.azurecr.io`, or null for public images | `string` | `null` | no |
| `registry_identity_id` | User-assigned identity that pulls images; set with `registry_server` | `string` | `null` | no |
| `apps` | Map by app key: `image`, `cpu` (0.25), `memory` ("0.5Gi"), `min_replicas` (0), `max_replicas` (1), `target_port`, `external_ingress` (false), `identity_ids`, `env`, `secrets` (map of `env_name`, `key_vault_secret_id`, `identity_id`) | `map(object)` | none | yes |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `environment_id` | Resource id of the environment |
| `environment_name` | Name of the environment |
| `default_domain` | Domain of the environment |
| `custom_domain_verification_id` | Value of the TXT record `asuid.<host name>` for a custom domain |
| `static_ip_address` | IP address of the environment |
| `app_ids` | App ids, keyed by app key |
| `app_fqdns` | Ingress host names, keyed by app key |

## Security

- Network exposure: private by default (internal load balancer, public network access `Disabled`). With `public_network_access_enabled = true`, only apps with `external_ingress = true` are reachable from the internet. Plain HTTP is not accepted.
- Identity and access: the test needs no Azure role beyond `Contributor` on `rg-lira-dev-cin`. Resource provider registration: see Known issues. For a private image or Key Vault secrets, the apps' identity needs `AcrPull` on the registry and `Key Vault Secrets User` on the vault before the app is created; whoever creates those role assignments needs `Role Based Access Control Administrator` (or `Owner`) on that scope. This module assigns no roles.
- Encryption and TLS: HTTPS ingress with the Azure-managed certificate of the environment domain.
- Secrets: the module takes only Key Vault secret ids; the values are read by the app and never reach Terraform state. `env` is plain text: never put a secret in it. Terraform state does hold what the provider reads from the environment and apps, so protect it. No workspace shared key is used for logs.

## Dependencies

- The VNet and the `cae` subnet delegated to `Microsoft.App/environments` (`liraspaces-foundation`). One environment per subnet.
- To keep logs: a Log Analytics workspace (`log-analytics`) and a `monitor-diagnostics` target for the environment id, both added by the root.
- For private images or secrets: `container-registry`, `identity`, `key-vault` and the role assignments above.

## Environment differences

Dev can scale to zero (`min_replicas = 0`). Prod should keep at least one replica and allow more (`max_replicas`).

## Tested

Not yet applied.

## Cost

The Consumption profile charges for the vCPU, memory and requests that replicas use, so `cpu`, `memory` and the replica counts drive it. The environment also uses a load balancer and public IPs in its managed resource group, and, when a diagnostic setting sends logs to Log Analytics, the log volume is charged there. Destroy the test environment when you finish.

## Known issues and open questions

- azurerm 5.x registers no resource providers by default. The subscription owner must register `Microsoft.App` once, `Microsoft.Insights` for the diagnostic setting that carries the logs, and `Microsoft.OperationalInsights` for the workspace. `Microsoft.ContainerService` may be needed too (Microsoft's guide for an environment in your own VNet registers it). A guest with Contributor on one resource group cannot register them.
- Without a diagnostic setting on the environment, no logs are stored. Not verified by deploying: that the `allLogs` group delivers both console and system logs to the workspace.
- Front Door (Standard) needs a publicly reachable origin, so an internal environment (`public_network_access_enabled = false`) cannot be its origin. With a public environment, the app does not yet check the `X-Azure-FDID` header, so visitors can go around Front Door and its WAF (owner decision pending).
- The environment name has no role, so the dev root creates `cae-lira-dev-cin`; the module is used from a root only.
- `rg-lira-caeinfra-<env>-cin` is created and owned by Azure. A person with rights only on `rg-lira-dev-cin` may not see inside it. Do not edit it. Check on the first apply that Azure accepts the name and that a second `plan` is clean.
- An internal environment is reachable by name only with a private DNS zone named like `default_domain` pointing at `static_ip_address`, linked to the VNet. This module does not create it.
- The `cae` NSG has only Azure's default rules. According to Microsoft's NSG guidance for workload profiles environments, public ingress does not pass through the subnet, so no inbound rule is needed for it; this is not yet confirmed by a test.
- Container health probes are not configurable here (so `/ready` is not wired to a probe). Add them when the API image exists.
- Terraform manages the image tag. If a pipeline later deploys images another way, the next apply would put the old tag back: the owner needs to decide which one deploys.
- With `min_replicas = 0` the first request after an idle period is slow.
