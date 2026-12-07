# application-gateway

Creates an Application Gateway (WAF_v2) with its own WAF policy (OWASP 3.2 by default), listeners, backend pools, probes and routing rules. It is a regional web entry point, separate from Front Door and the `waf-policy` module.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_application_gateway.application_gateway` | `agw-lira-<env>-cin` | WAF_v2, autoscale, TLS 1.2 or newer, HTTP/2 |
| `azurerm_web_application_firewall_policy.waf_policy` | `wafp-lira-agw-<env>-cin` | Mode, managed rule sets, optional custom rules |
| `azurerm_public_ip.gateway_public_ip` | `pip-lira-agw-<env>-cin` | Standard, static |

Inside the gateway: frontend `fe-lira-agw-<env>-cin`, gateway IP configuration `ipconfig-lira-agw-<env>-cin`, and per key from the caller `feport-lira-<port>-`, `bep-lira-<key>-`, `bhs-lira-<key>-`, `probe-lira-<key>-`, `lis-lira-<key>-`, `cert-lira-<key>-` and `rule-lira-<key>-`, each ending `<env>-cin`.

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The gateway needs a subnet of its own: the owner adds `snet-lira-agw-dev-cin` to the foundation first (DESIGN.md section 11, decision 3). The test tfvars use an Http listener and a public test backend, so no certificate or server is needed. A gateway costs money every hour: destroy right after the test.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

From a root (an Https listener with a Key Vault certificate):

```hcl
module "application_gateway" {
  source = "../infra-modules/application-gateway"

  subscription_id     = var.subscription_id
  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name
  subnet_id           = data.azurerm_subnet.agw.id
  identity_ids        = [module.identity.identity_ids["agw"]] # needs the Key Vault Secrets User role on the vault

  backend_pools         = { web = { fqdns = [module.container_apps.app_fqdns["web"]] } }
  probes                = { web = { protocol = "Https", path = "/ready" } }
  backend_http_settings = { web = { port = 443, protocol = "Https", probe_key = "web" } }
  ssl_certificates      = { site = { key_vault_secret_id = "https://kv-lira-dev-cin.vault.azure.net/secrets/site-cert" } }
  listeners             = { web = { port = 443, protocol = "Https", ssl_certificate_key = "site" } }
  routing_rules         = { web = { priority = 100, listener_key = "web", backend_pool_key = "web", backend_http_settings_key = "web" } }

  tags = merge(local.common_tags, { DataClassification = "Internal" })

  # Uncommented once the module provider blocks are removed.
  # depends_on = [module.virtual_network, module.identity]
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
| `subnet_id` | A subnet used only by this gateway | `string` | none | yes |
| `zones` | Availability zones, subset of `1`, `2`, `3` | `list(string)` | `[]` | no |
| `min_capacity` / `max_capacity` | Autoscale limits (0 to 125 / 1 to 125) | `number` | `0` / `2` | no |
| `ssl_policy_name` | Predefined TLS policy, TLS 1.2 or newer | `string` | `AppGwSslPolicy20220101` | no |
| `identity_ids` | User-assigned identities that read Key Vault certificates | `list(string)` | `[]` | no |
| `waf_mode` | `Prevention` or `Detection` | `string` | `Prevention` | no |
| `managed_rule_sets` | Rule set type to version, e.g. `{ OWASP = "3.2" }` | `map(string)` | OWASP 3.2 | no |
| `custom_rules` | Map by rule name: `priority`, `rule_type`, `action`, `match_conditions`, rate limit fields | `map(object)` | `{}` | no |
| `backend_pools` | Map by key: `fqdns`, `ip_addresses` | `map(object)` | none | yes |
| `probes` | Map by key: `protocol`, `path`, `interval` (30), `timeout` (30), `unhealthy_threshold` (3), `status_codes` | `map(object)` | `{}` | no |
| `backend_http_settings` | Map by key: `port`, `protocol`, `request_timeout` (30), `cookie_based_affinity`, `probe_key` | `map(object)` | none | yes |
| `ssl_certificates` | Map by key: `key_vault_secret_id` | `map(object)` | `{}` | no |
| `listeners` | Map by key: `port`, `protocol`, `host_names`, `ssl_certificate_key` | `map(object)` | none | yes |
| `routing_rules` | Map by key: `priority`, `listener_key`, `backend_pool_key`, `backend_http_settings_key` | `map(object)` | none | yes |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the gateway |
| `name` | Name of the gateway |
| `waf_policy_id` | Resource id of the WAF policy |
| `public_ip_address` | Public address of the gateway |

## Security

- Network exposure: the gateway is public by design. The WAF policy inspects every request; `Prevention` is the default.
- Identity and access: no Azure role beyond `Contributor` on `rg-lira-dev-cin` is needed to create it. Reading a certificate from Key Vault needs the `Key Vault Secrets User` role for the identity in `identity_ids`; that role is assigned by the `identity` module, not here.
- Encryption and TLS: predefined policy `AppGwSslPolicy20220101` (TLS 1.2 or newer). Certificates stay in Key Vault and never pass through Terraform.
- Secrets: none in this module.

## Dependencies

`liraspaces-foundation` (resource group, VNet and the gateway subnet, once added). For Https: `key-vault` (the certificate) and `identity` (the reading identity). A backend that is reachable from the subnet.

## Environment differences

`waf_mode = "Detection"` and `min_capacity = 0` in the test tfvars; use `Prevention` and a higher minimum in prod.

## Tested

Not yet applied.

## Cost

WAF_v2 is charged for every hour the gateway exists (a fixed part even at zero instances) plus capacity units used and the public IP. It is one of the most expensive modules here: destroy straight after the test.

## Known issues and open questions

- The foundation does not create the gateway subnet yet (DESIGN.md section 11, decision 3).
- `Microsoft.Network` must be registered (it is, as checked on 5 Dec).
- The module supports a public frontend and Basic routing rules only. Path-based rules, redirects, rewrite rules, a private frontend, mutual TLS and a private link are not supported.
- Probes use the backend setting's host name, and backend settings pick the host name from the backend address. This suits Container Apps and web apps; an IP-only backend needs a change.
- A Key Vault certificate needs a versionless secret id and a vault the gateway can reach; if the vault is private, the gateway needs a private route to it (not covered here).
- Liraspaces already plans Front Door with the `waf-policy` module as its entry point; whether the site also needs an Application Gateway is for the owner to decide.
