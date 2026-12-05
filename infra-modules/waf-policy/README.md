# waf-policy

Creates a Web Application Firewall (WAF) policy for Azure Front Door: your own rules (such as a rate limit) and, on Premium, Microsoft's managed rule sets. It protects the Liraspaces site once the front-door module attaches it.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_cdn_frontdoor_firewall_policy.firewall_policy` | `waflira<env>cin` (no hyphens allowed) | `Standard_AzureFrontDoor` by default, mode `Prevention` |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The test values create one rate-limit rule on Standard.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root (an environment folder passes names and ids in; the module has no data blocks):

```hcl
module "waf_policy" {
  source              = "../infra-modules/waf-policy"
  subscription_id     = var.subscription_id
  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  sku_name            = "Standard_AzureFrontDoor" # same as the front-door module

  custom_rules = {
    ratelimit = {
      priority             = 100
      type                 = "RateLimitRule"
      action               = "Block"
      rate_limit_threshold = 300
      match_conditions     = [{ match_variable = "RequestUri", operator = "Contains", match_values = ["/"] }]
    }
  }

  # Premium only:
  # managed_rules = { Microsoft_DefaultRuleSet = { version = "2.1" } }

  tags = local.common_tags

  # Uncommented once the module provider blocks are removed (DESIGN.md section 2).
  # depends_on = [module.resource_group]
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
| `sku_name` | `Standard_AzureFrontDoor` or `Premium_AzureFrontDoor`; must match Front Door | `string` | `Standard_AzureFrontDoor` | no |
| `mode` | `Prevention` or `Detection` (log only) | `string` | `Prevention` | no |
| `custom_rules` | Rules keyed by name (letters and digits): `priority`, `type` (`MatchRule`, `RateLimitRule`), `action` (`Allow`, `Block`, `Log`), `enabled`, `rate_limit_threshold` (100), `rate_limit_duration_in_minutes` (1 or 5), `match_conditions` (1 to 10) | `map(object)` | `{}` | no |
| `managed_rules` | Rule sets keyed by type, e.g. `Microsoft_DefaultRuleSet`: `version`, `action` (`Block`). Premium only (a precondition) | `map(object)` | `{}` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the policy (front-door input `waf_policy_id`) |
| `name` | Name of the policy |

## Security

- Network exposure: none of its own; it filters the traffic of the Front Door endpoint it is attached to.
- Identity and access: Contributor on `rg-lira-dev-cin` is enough; no other role. Resource provider registration: see Known issues.
- Encryption and TLS: not applicable.
- Secrets: none.

## Dependencies

The resource group. The front-door module consumes `id`. Destroy the Front Door (or set its `enable_waf = false` and apply) before destroying the policy.

## Environment differences

Managed rule sets need `Premium_AzureFrontDoor`, so an environment that wants them runs both modules on Premium. Start a new rule in `Detection` mode if you are unsure it will not block real users (the mode applies to the whole policy).

## Tested

Not yet applied.

## Cost

Driven by the policy, the number of rules and the number of requests inspected; on Standard the custom rules are charged separately, on Premium the WAF is tied to the higher Front Door base fee. Check the Azure pricing page.

## Known issues and open questions

- azurerm 5.x registers no resource providers by default. The subscription owner must register `Microsoft.Network` once, otherwise `apply` fails with `MissingSubscriptionRegistration` (a guest with Contributor on one resource group cannot register it).
- Not tested by deploying.
- No rule overrides or exclusions for managed rule sets. If a managed rule blocks real requests, they have to be added to this module.
- The actions `Redirect`, `JSChallenge` and `CAPTCHA`, and a custom block page, are not offered.
- Rule set versions are checked by Azure, not by this module. The azurerm 5.15.0 documentation lists `Microsoft_DefaultRuleSet` 1.1, 2.0, 2.1 and `Microsoft_BotManagerRuleSet` 1.0, 1.1.
- The rate limit is counted per client IP and is approximate, because Front Door counts at each edge location.
- The name has no role part, so there is one policy per environment and resource group: a standalone test in `rg-lira-dev-cin` uses the same name as the dev root's policy. Do not test while that one exists.
