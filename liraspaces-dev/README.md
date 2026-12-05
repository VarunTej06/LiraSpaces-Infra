# liraspaces-dev

The dev environment. Its own code and its own state (`tfstate-dev` container, `liraspaces.tfstate`). It reads the resource group made by `liraspaces-foundation` with a data block and calls the service modules. Today it holds one module call: the attachments storage account `saliraattachdevcin`.

## Order

1. `lira-state-bootstrap` applied (the state account exists).
2. `liraspaces-foundation` applied for dev (`rg-lira-dev-cin` exists).
3. This folder.

## Run it

```
az login
terraform init
terraform plan  -var-file=env/terraform.tfvars
terraform apply -var-file=env/terraform.tfvars
```

`backend.tf` holds every backend value, so `init` needs no arguments.

## What is here

| Item | Created by | Notes |
|---|---|---|
| `data.azurerm_resource_group.resource_group` | data block | `rg-lira-dev-cin` from the foundation |
| `module.attachments_storage` | `infra-modules/storage-account` | `saliraattachdevcin`, container `attachments`, private, Entra-only |

Data blocks for the VNet, subnets and client config are added with the first module that needs them.

## Inputs

| Name | Description | Default |
|---|---|---|
| `environment` | Always `dev` | `dev` |
| `cors_allowed_origins` | Site addresses for storage CORS | `[]` |
| `attachments_public_network_access` | `Enabled` or `Disabled` | `Disabled` |
| `allowed_ip_addresses` | Firewall IPs, passed as `TF_VAR_allowed_ip_addresses` (never committed) | `[]` |
| `subscription_id` | Subscription id (not a secret) | in `env/terraform.tfvars` |
| `tags` | Base tags (cost centre `CC-Dev`, purpose, contacts, criticality) | in `env/terraform.tfvars` |

## Outputs

`attachments_storage_account_name`, `attachments_storage_account_id`.
