# lira-state-bootstrap

Run **once** by the owner. Creates the Terraform state home: `rg-lira-tfstate-shared-cin` (with a `CanNotDelete` lock when `resource_group_lock_enabled = true`; it is `false` while testing), the storage account `saliratfstatesharedcin` and the containers `tfstate-bootstrap`, `tfstate-dev`, `tfstate-prod`, plus the owner's `Storage Blob Data Contributor` role on the account. It reuses the `resource-group` and `storage-account` modules.

The account is Entra-only (no shared keys), TLS 1.2, versioning on, soft delete 30 days, firewall default Deny with your IP allowed.

## Steps

1. `az login`. The subscription id is `subscription_id` in `env/terraform.tfvars`.
2. Give your public IP to the firewall (never committed): `$env:TF_VAR_allowed_ip_addresses = '["<your-public-ip>"]'`.
3. First apply, with local state:
   ```
   terraform init
   terraform plan -var-file=env/terraform.tfvars
   terraform apply -var-file=env/terraform.tfvars
   ```
4. Wait a few minutes for the role assignment to take effect.
5. In `backend.tf`, remove the leading `# ` from every line, then move the state into the account:
   ```
   terraform init -migrate-state
   ```
   Answer `yes`. Delete the local `terraform.tfstate` files afterwards.

## Inputs

| Name | Description | Default |
|---|---|---|
| `allowed_ip_addresses` | Public IPs allowed through the firewall (`TF_VAR_allowed_ip_addresses`) | none (required) |
| `environment` | `dev`, `prod` or `shared` (this root: `shared`); used for the group, the account and the tag | in `env/terraform.tfvars` |
| `role` | Role word in the names (1-12 lowercase letters or digits), e.g. `tfstate`; one value for the group and the account | in `env/terraform.tfvars` |
| `terraform_root` | `TerraformRoot` tag: `lira-state-bootstrap` | in `env/terraform.tfvars` |
| `data_classification` | `Public`, `Internal` or `Confidential` | in `env/terraform.tfvars` |
| `resource_group_lock_enabled` | Lock on the state group: `true` or `false` (`false` while testing) | in `env/terraform.tfvars` |
| `lock_level` | `CanNotDelete` or `ReadOnly` | in `env/terraform.tfvars` |
| `state_containers` | Containers to create (one per state owner) | in `env/terraform.tfvars` |
| `replication_type` | `LRS`, `ZRS`, `GRS` or `RAGRS` | in `env/terraform.tfvars` |
| `versioning_enabled` | Keep old blob versions: `true` or `false` | in `env/terraform.tfvars` |
| `soft_delete_days` | 1 to 365 | in `env/terraform.tfvars` |
| `public_network_access` | `Enabled` (firewall still denies all but the allowed IPs) or `Disabled` | in `env/terraform.tfvars` |
| `shared_access_key_enabled` | `false` (Entra ID only) or `true` | in `env/terraform.tfvars` |
| `owner_role_definition_name` | `Storage Blob Data Contributor` or `Storage Blob Data Owner` | in `env/terraform.tfvars` |
| `location`, `location_short` | Only `centralindia`, `cin` | defaults |
| `subscription_id` | Subscription id (not a secret) | in `env/terraform.tfvars` |
| `tags` | Base tags: Application, Owner, CostCenter, CostCenterEnvironment, ManagedBy, Repository, Purpose, BusinessContact, SupportContact, Criticality | in `env/terraform.tfvars` |

## Outputs

`resource_group_name`, `storage_account_name`, `storage_account_id`, `container_names`.

## Notes

- If your IP changes, update `TF_VAR_allowed_ip_addresses` and apply again, otherwise Terraform cannot reach the state.
- The lock on the group blocks `destroy`: remove the lock first. Never destroy this root while environments use the account.
- The state can hold secrets (DESIGN.md section 7): keep the list of people with access short.
