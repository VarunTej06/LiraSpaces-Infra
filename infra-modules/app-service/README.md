# app-service

Creates a Linux web app on a Premium v3 App Service plan (its own, or one passed in). It runs a container image or a language runtime. The app is private by default: public access is off, outbound traffic goes through a VNet integration subnet, and a private endpoint is needed to reach it. For module tests only, `public_network_access_enabled = true` opens it to the internet without any subnet; production never sets it (DESIGN.md rule 27).

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_linux_web_app.web_app` | `app-lira-<role>-<env>-cin` | HTTPS only, TLS 1.2, FTPS off, publishing passwords off; the name is a public host name |
| `azurerm_service_plan.service_plan` | `asp-lira-<role>-<env>-cin` | Only when `service_plan_id` is null; Linux |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The test tfvars use a P1v3 plan, a Node runtime and `public_network_access_enabled = true` (test only; the default is private), so no subnet is needed and the app answers from the internet. For a private test or real use, remove that line and set `virtual_network_subnet_id` to `snet-lira-app-<env>-cin` from the foundation; the app then answers only inside the VNet or through a private endpoint. The app name must be unique in all of Azure: change `role` if it is taken.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root:

```hcl
module "web_app" {
  source = "../infra-modules/app-service"

  subscription_id     = var.subscription_id
  environment         = var.environment
  role                = "web"
  resource_group_name = data.azurerm_resource_group.resource_group.name

  application_stack = {
    docker_image_name   = "web:1.0"
    docker_registry_url = "https://acrliradevcin.azurecr.io"
  }
  identity_ids                          = [module.identity.identity_ids["web"]]
  container_registry_identity_client_id = module.identity.client_ids["web"]
  virtual_network_subnet_id             = data.azurerm_subnet.app.id

  tags = merge(local.common_tags, { DataClassification = "Internal" })

  # Uncommented once the module provider blocks are removed.
  # depends_on = [module.identity]
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `role` | What it does, e.g. `web`; part of every name | `string` | none | yes |
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | defaults | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `service_plan_id` | Existing plan; null creates one | `string` | `null` | no |
| `sku_name` | `P1v3` to `P3v3`, `P1mv3` to `P5mv3` (Premium v3; Free, Basic and Standard are not offered) | `string` | `P1v3` | no |
| `public_network_access_enabled` | TEST ONLY: reachable from the internet when true; off in prod | `bool` | `false` | no |
| `virtual_network_subnet_id` | Outbound VNet integration subnet (`snet-lira-app-<env>-cin`, delegated to `Microsoft.Web/serverFarms`); required while public access is off | `string` | `null` | no (yes when private) |
| `identity_ids` | User-assigned identity ids | `list(string)` | `[]` | no |
| `app_settings` | Plain settings; no secrets (use Key Vault references) | `map(string)` | `{}` | no |
| `health_check_path` | Health check path, e.g. `/ready` | `string` | `null` | no |
| `application_stack` | A container (`docker_image_name`, `docker_registry_url`) or one language version | `object` | Node `20-lts` | no |
| `container_registry_identity_client_id` | Client id of the identity that pulls the image | `string` | `null` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the web app |
| `name` | Name of the web app |
| `default_hostname` | `<name>.azurewebsites.net` |
| `service_plan_id` | Id of the plan the app runs on |

## Security

- Network exposure: private by default. Public access is off and, with a subnet, all outbound traffic goes through the VNet integration subnet; reach the app with a private endpoint. `public_network_access_enabled = true` is for module tests only and is never set in prod. A precondition fails the plan when the app is private and has no subnet.
- Identity and access: no role beyond `Contributor` on `rg-lira-dev-cin` is needed. Pulling an image needs `AcrPull` for the identity.
- Encryption and TLS: HTTPS only, TLS 1.2, FTPS disabled, FTP and web deploy publishing passwords disabled.
- Secrets: none in the module. Put secrets in Key Vault and reference them from `app_settings`.

## Dependencies

`liraspaces-foundation` for the integration subnet (`snet-lira-app`, to be added). For a container: `container-registry` and `identity`. For access: `private-endpoint` and the `privatelink.azurewebsites.net` zone (not in the foundation yet).

## Environment differences

Use a larger `sku_name` in prod, and a plan with at least two instances for zone redundancy.

## Tested

Not yet applied.

## Cost

A Premium v3 plan is charged every hour it exists, whatever the app does, and costs well above a Basic plan. Destroy after the test.

## Known issues and open questions

- `Microsoft.Web` must be registered before the first apply; it is not on the list checked on 5 Dec.
- Trial subscriptions often have no quota for App Service plans in a region. The first apply may fail on quota; try another SKU.
- The module always sets `always_on`. Slots, custom domains, certificates, authentication and backups are not supported.
- A test with `public_network_access_enabled = true` exposes the app to the internet; destroy it after the test.
- Liraspaces runs its apps on Container Apps; this module is for other needs.
