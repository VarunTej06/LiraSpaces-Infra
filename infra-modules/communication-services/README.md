# communication-services

Creates Azure Communication Services with an Email service and an Azure managed sender domain, used for the Liraspaces confirm-your-email and password-reset mail. It can store the connection string in Key Vault.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | to be assigned |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_communication_service.communication_service` | `acs-lira-<env>[-<nn>]-cin` | Data stored in `India` by default |
| `azurerm_email_communication_service.email_service` | `email-lira-<env>[-<nn>]-cin` | Same data location |
| `azurerm_email_communication_service_domain.email_domain` | `AzureManagedDomain` (fixed by Azure) | `AzureManaged`, engagement tracking off |
| `azurerm_communication_service_email_domain_association.email_domain_association` | none | Links the domain to the Communication Service |
| `azurerm_key_vault_secret.connection_string_secret` | `communication-connection-string` | Only when `write_connection_string_secret = true`; write-only value |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). The test values do not write the Key Vault secret.

```bash
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

To also test the Key Vault secret: first apply the `key-vault` module with its test tfvars (it creates `kv-lira-dev-99-cin`, the vault in `key_vault_id`), give yourself `Key Vault Secrets Officer` on it, let your machine through its firewall, then set `write_connection_string_secret = true`. Destroy this module before the vault.

From a root (an environment folder passes names and ids in; the module has no data blocks):

```hcl
module "communication_services" {
  source              = "../infra-modules/communication-services"
  subscription_id     = var.subscription_id
  environment         = var.environment
  resource_group_name = data.azurerm_resource_group.resource_group.name

  write_connection_string_secret = true
  key_vault_id                   = module.key_vault.id

  tags = merge(local.common_tags, { DataClassification = "Internal" })

  # Uncommented once the module provider blocks are removed (DESIGN.md section 2).
  # depends_on = [module.key_vault]
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `unique_suffix` | Two digits added before the region if a name is taken | `string` | `""` | no |
| `location_short` | Only `cin` (used in names; the service is global) | `string` | `cin` | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `data_location` | Geography for data at rest | `string` | `India` | no |
| `write_connection_string_secret` | Store the connection string in Key Vault | `bool` | `false` | no |
| `key_vault_id` | Vault for the secret; needed when the bool is true | `string` | `null` | no |
| `connection_string_secret_version` | Raise to write the secret again | `number` | `1` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the Communication Service |
| `name` | Name of the Communication Service |
| `email_service_id` | Resource id of the Email service |
| `sender_domain` | The `azurecomm.net` domain mail is sent from |
| `connection_string_secret_id` | Versionless id of the Key Vault secret; `null` if not written |

## Security

- Network exposure: a public Azure endpoint; these resources have no public-access switch or firewall in azurerm 5.15.0.
- Identity and access: Contributor on `rg-lira-dev-cin` creates the Communication Services resources. With `write_connection_string_secret = true` you also need **Key Vault Secrets Officer** on the vault (someone with Owner or User Access Administrator assigns it), and the vault's network rules must allow your machine. Resource provider registration: see Known issues.
- Encryption and TLS: Azure's service defaults (HTTPS endpoints); nothing to set.
- Secrets: the connection string and access keys. They are never outputs. The Key Vault secret uses a write-only value, **but `azurerm_communication_service` itself records its keys and connection strings in Terraform state**, so protect the state, and delete local test state after `destroy`. Local key authentication cannot be switched off with this resource.
- The secret carries only the 12 required caller tags and the module's 3: Key Vault allows 15 tags per secret, so `DataClassification` and other extra keys are left off it.

## Dependencies

The resource group. Optional: a Key Vault (key-vault module) for the secret. The apps read the secret with their managed identity (`Key Vault Secrets User`).

## Environment differences

None in the module. Prod should use a custom sender domain once one is available (not supported here yet).

## Tested

Not yet applied.

## Cost

Driven by the number of emails and the data sent; the resources themselves are not the main cost. Key Vault operations are charged separately. Check the Azure pricing page.

## Known issues and open questions

- Not tested by deploying.
- azurerm 5.x registers no resource providers by default. The subscription owner must register `Microsoft.Communication` once (and `Microsoft.KeyVault` for the optional secret), otherwise `apply` fails with `MissingSubscriptionRegistration` (a guest with Contributor on one resource group cannot register it).
- The names must be unique across Azure: set `unique_suffix = "01"` if one is taken.
- Azure managed domains have low sending limits and an unbranded sender address (default sender user name `DoNotReply` at `sender_domain`). A custom domain needs DNS records outside Azure and is not included.
- If the access key is regenerated or the Communication Service is replaced, raise `connection_string_secret_version` and apply, otherwise the old connection string stays in Key Vault.
- Destroying and re-creating the secret depends on Key Vault soft delete: with purge protection on, the deleted secret cannot be purged and its name stays reserved until recovered or expired.
- Open question: the API could send with its managed identity instead of a connection string (DESIGN.md section 7, "no secret at all"). That needs a role assignment on the Communication Service and app support; the exact role is not verified here.
