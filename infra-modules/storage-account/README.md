# storage-account

Creates a secure blob storage account and its private containers. Liraspaces uses it for ticket attachments, and the same module builds the Terraform state account.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-10 |
| Status | Drafted: `fmt` and `validate` pass; not yet applied |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_storage_account.storage_account` | `sa` + `lira` + role + env + `[01]` + `cin`, no hyphens | StorageV2, Standard, TLS 1.2, HTTPS only, no shared keys, no public blobs, firewall default Deny, versioning and soft delete on |
| `azurerm_storage_container.storage_container["<name>"]` | the name you give | Private |

## Usage

Not run on its own (decided 8 Dec 2026): this module has no provider block, so it is used from a root only (`lira-state-bootstrap`, `liraspaces-foundation`, `liraspaces-dev`), whose provider holds the subscription. That lets the root put `depends_on` on the call. `env/terraform.tfvars` keeps the test values for reference.

From a root:

```hcl
module "attachments_storage" {
  source              = "../infra-modules/storage-account"
  environment         = "dev"
  role                = "attach"
  resource_group_name = module.resource_group.name
  containers          = ["attachments"]
  tags                = merge(local.common_tags, { DataClassification = "Confidential" })
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `role` | What it is for (`attach`, `tfstate`); 1 to 10 lowercase letters or digits | `string` | none | yes |
| `unique_suffix` | `01`, `02` before the region when the name is taken | `string` | `""` | no |
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | defaults | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `account_tier` | `Standard` or `Premium` (Premium: `BlockBlobStorage`, blob only, replication `LRS` or `ZRS`) | `string` | `"Standard"` | no |
| `replication_type` | `LRS`, `ZRS`, `GRS`, `RAGRS` | `string` | `"LRS"` | no |
| `containers` | Private containers to create | `set(string)` | `[]` | no |
| `versioning_enabled` | Blob versioning | `bool` | `true` | no |
| `soft_delete_days` | Soft delete for blobs and containers, 1 to 365 | `number` | `30` | no |
| `cors_allowed_origins` | Site addresses for a CORS rule; `*` is rejected | `list(string)` | `[]` | no |
| `cors_allowed_methods` | Methods the CORS rule allows (needs an origin) | `list(string)` | `["GET", "PUT", "HEAD", "OPTIONS"]` | no |
| `cors_allowed_headers` | Request headers the CORS rule allows; a trailing `*` is a prefix match | `list(string)` | `["*"]` | no |
| `public_network_access` | `Enabled` or `Disabled` | `string` | `"Disabled"` | no |
| `network_default_action` | Firewall default when public access is on: `Deny` (listed IPs and subnets only) or `Allow` (any address; needs `Enabled`; dev attachments only, never prod) | `string` | `"Deny"` | no |
| `allowed_ip_addresses` | Firewall IPs (no `/31` or `/32`: write a single address) | `list(string)` | `[]` | no |
| `allowed_subnet_ids` | Firewall subnets (need the `Microsoft.Storage` endpoint) | `list(string)` | `[]` | no |
| `shared_access_key_enabled` | Allow account keys | `bool` | `false` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `name` | Storage account name |
| `id` | Storage account resource id |
| `container_names` | Names of the containers created |
| `primary_blob_endpoint` | Blob endpoint URL |

## Security

- Defender for Storage adds a resource access rule (`private_link_access`) for its data scanner when malware scanning is on; the module ignores changes to that block so Terraform does not remove it.
- Network exposure: public access is off by default; when on, the firewall denies everything except the listed addresses and subnets (`AzureServices` bypass). `network_default_action = "Allow"` opens it to any address for browsers that use short-lived links (dev attachments only); requests still need an Entra token or a signed link.
- Identity and access: Microsoft Entra ID only (shared keys off, OAuth default). A caller needs a data role such as `Storage Blob Data Contributor` to read or write blobs.
- Encryption and TLS: TLS 1.2 minimum, HTTPS only, no anonymous blob access.
- Secrets: none created or output.

## Dependencies

An existing resource group. For a private endpoint, the private-endpoint and private-dns-zone modules.

## Environment differences

Prod should use a stronger `replication_type` and be protected from deletion (a lock on its group, or `prevent_destroy` in the prod folder: see DESIGN.md section 3).

## Tested

Not yet applied. Fill this in after the first `apply` and `destroy`.

## Cost

Standard LRS blob storage: a few rupees a month for small data; versioning and soft delete add storage for kept copies.

## Known issues and open questions

- The storage name must be unique across Azure; add `unique_suffix = "01"` if it is taken.
- With `public_network_access = "Disabled"` the portal cannot browse blobs; use a private endpoint or enable access with your IP while testing.
