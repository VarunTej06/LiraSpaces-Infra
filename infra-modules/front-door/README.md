# front-door

Creates an Azure Front Door profile with one endpoint, one origin group, its origins and one route: the single public HTTPS entry point for the Liraspaces site, optionally protected by a WAF policy.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_cdn_frontdoor_profile.frontdoor_profile` | `afd-lira-<env>-cin` | `Standard_AzureFrontDoor` by default |
| `azurerm_cdn_frontdoor_endpoint.frontdoor_endpoint` | `fde-lira-<env>-cin` | Azure adds a hash and `azurefd.net` to form the host name |
| `azurerm_cdn_frontdoor_origin_group.origin_group` | `og-lira-<env>-cin` | HTTPS health probe, session affinity off |
| `azurerm_cdn_frontdoor_origin.origin` | `origin-lira-<key>-<env>-cin` | One per `origins` entry; certificate name check on |
| `azurerm_cdn_frontdoor_route.route` | `route-lira-<env>-cin` | `/*`, HTTP redirected to HTTPS, `HttpsOnly` to the origin, no caching |
| `azurerm_cdn_frontdoor_security_policy.security_policy` | `secp-lira-<env>-cin` | Only when `enable_waf = true` |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The test values create a Standard profile without a WAF.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root (an environment folder passes names and ids in; the module has no data blocks):

```hcl
module "front_door" {
  source              = "../infra-modules/front-door"
  subscription_id     = var.subscription_id
  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name

  origins = {
    web = { host_name = module.container_apps.app_fqdns["web"] }
  }

  enable_waf    = true
  waf_policy_id = module.waf_policy.id

  tags = local.common_tags

  # Uncommented once the module provider blocks are removed (DESIGN.md section 2).
  # depends_on = [module.container_apps, module.waf_policy]
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `location_short` | Only `cin` (used in names; the service is global) | `string` | `cin` | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `sku_name` | `Standard_AzureFrontDoor` or `Premium_AzureFrontDoor` | `string` | `Standard_AzureFrontDoor` | no |
| `origins` | Back ends keyed by role: `host_name`, `origin_host_header` (= host name), `priority` (1), `weight` (500), `enabled` (true) | `map(object)` | none | yes |
| `health_probe` | `path` (`/`), `request_type` (`HEAD` or `GET`), `interval_in_seconds` (100) | `object` | `{}` | no |
| `enable_waf` | Attach the WAF policy to the endpoint | `bool` | `false` | no |
| `waf_policy_id` | WAF policy id; needed when `enable_waf` is true (a precondition) | `string` | `null` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `profile_id` | Resource id of the profile |
| `profile_name` | Name of the profile |
| `endpoint_host_name` | Public `azurefd.net` host name |
| `resource_guid` | Value Front Door sends in the `X-Azure-FDID` header |

## Security

- Network exposure: the endpoint is public by design. The origins must also be reachable publicly (no Private Link in this module). To stop visitors going around Front Door, the back end should accept only requests whose `X-Azure-FDID` header equals `resource_guid` (and, where network rules allow, only the `AzureFrontDoor.Backend` service tag).
- Identity and access: Contributor on `rg-lira-dev-cin` is enough; no other role. Resource provider registration: see Known issues.
- Encryption and TLS: HTTP is redirected to HTTPS; traffic to the origin is HTTPS only with the certificate name checked. The `azurefd.net` host name uses a Microsoft certificate.
- Secrets: none.

## Dependencies

The resource group and a reachable back end with a valid TLS certificate (e.g. the web app from container-apps). With `enable_waf`, the waf-policy module first, with the same `sku_name`.

## Environment differences

Use `Premium_AzureFrontDoor` where WAF managed rule sets are wanted. Prod should run with `enable_waf = true`.

## Tested

Not yet applied.

## Cost

A monthly base fee per profile (Premium much higher than Standard), plus requests and data transferred. The base fee runs as long as the profile exists, so destroy a test the same day. Check the Azure pricing page.

## Known issues and open questions

- azurerm 5.x registers no resource providers by default. The subscription owner must register `Microsoft.Cdn` once, otherwise `apply` fails with `MissingSubscriptionRegistration` (a guest with Contributor on one resource group cannot register it).
- Not tested by deploying. The test origin `www.example.com` is a public example site: expect it to prove the wiring, and possibly an error page from that site. Replace it with a host you own for a real check.
- After `apply`, a new endpoint can take a while (often many minutes) to answer; early `404` responses are expected.
- Azure may refuse Front Door on free trial or student subscriptions (not confirmed for this subscription).
- `sku_name` of the WAF policy cannot be compared here (the module only gets its id): a mismatch fails at `apply`.
- Not included: custom domain and its certificate, caching, rule sets, Private Link origins (Premium; needed if the back end goes private), more than one route.
- The names `og-`, `origin-`, `route-` and `secp-` are new type abbreviations, to be added to the naming table in DESIGN.md section 3.
