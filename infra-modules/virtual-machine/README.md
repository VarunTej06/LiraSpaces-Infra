# virtual-machine

Creates an Ubuntu 24.04 LTS virtual machine with its network card, sign-in by SSH key only and a system-assigned identity. Liraspaces uses it for the self-hosted deployment agent when resources go private.

| | |
|---|---|
| Author | Varun Tej |
| Ticket | LTF-14 |
| Status | Drafted: fmt, validate pass; not tested by deploying |
| Terraform / azurerm | 1.16.7 / 5.15.0 |

## Resources created

| Resource | Name pattern | Notes |
|---|---|---|
| `azurerm_linux_virtual_machine.linux_virtual_machine` | `vm-lira-<role>-<env>-cin` | Ubuntu 24.04 LTS, password sign-in off, trusted launch, system identity, OS disk `osdisk-lira-vm<role>-<env>-cin` (StandardSSD_LRS) |
| `azurerm_network_interface.network_interface` | `nic-lira-vm<role>-<env>-cin` | Dynamic private IP; IP configuration `ipconfig-lira-vm<role>-<env>-cin` |
| `azurerm_public_ip.public_ip` | `pip-lira-vm<role>-<env>-cin` | Only when `create_public_ip = true`; Standard, static |

## Usage

Standalone, from this folder (local state, in `rg-lira-dev-cin`). Set your SSH **public** key first; it is not committed. If you have no key, make one with `ssh-keygen -t ed25519`.

```powershell
$env:TF_VAR_admin_ssh_public_key = Get-Content "$HOME\.ssh\id_ed25519.pub" -Raw
terraform init
terraform apply -var-file=env/terraform.tfvars
terraform destroy -var-file=env/terraform.tfvars
```

In bash: `export TF_VAR_admin_ssh_public_key="$(cat ~/.ssh/id_ed25519.pub)"`.

From a root (an environment folder passes names and ids in; the module has no data blocks):

```hcl
module "agent_vm" {
  source = "../infra-modules/virtual-machine"

  subscription_id      = var.subscription_id
  environment          = var.environment
  role                 = "agent"
  resource_group_name  = data.azurerm_resource_group.resource_group.name
  subnet_id            = data.azurerm_subnet.agents.id
  size                 = "Standard_B1s"
  admin_ssh_public_key = var.admin_ssh_public_key # set with TF_VAR_admin_ssh_public_key
  tags                 = merge(local.common_tags, { DataClassification = "Internal" })

  # Uncommented once the module provider blocks are removed.
  # depends_on = [data.azurerm_subnet.agents]
}
```

## Inputs

<!-- BEGIN_TF_DOCS -->
| Name | Description | Type | Default | Required |
|---|---|---|---|---|
| `subscription_id` | Subscription id (GUID, not a secret) for the provider | `string` | none | yes |
| `environment` | `dev`, `prod` or `shared` | `string` | none | yes |
| `role` | What the VM does, e.g. `agent` | `string` | none | yes |
| `location` / `location_short` | Only `centralindia` / `cin` | `string` | defaults | no |
| `resource_group_name` | Existing resource group | `string` | none | yes |
| `subnet_id` | Subnet for the network card (`vm` or `agents`) | `string` | none | yes |
| `size` | VM size, e.g. `Standard_B1s` | `string` | none | yes |
| `admin_username` | Administrator account name | `string` | `"azureuser"` | no |
| `admin_ssh_public_key` | SSH public key (`ssh-rsa` or `ssh-ed25519`), set with `TF_VAR_admin_ssh_public_key` | `string` | none | yes |
| `create_public_ip` | Also create a public IP | `bool` | `false` | no |
| `custom_data` | cloud-init text for first boot (sensitive) | `string` | `null` | no |
| `tags` | Caller tags (see resource-group); no `@` in values; all 12 required keys | `map(string)` | none | yes |
<!-- END_TF_DOCS -->

## Outputs

| Name | Description |
|---|---|
| `id` | Resource id of the VM |
| `name` | Name of the VM |
| `private_ip_address` | Private IP of the VM |
| `public_ip_address` | Public IP, null when none was created |
| `network_interface_id` | Network card id (used by `load-balancer`) |
| `ip_configuration_name` | IP configuration name (used by `load-balancer`) |
| `principal_id` | Object id of the system-assigned identity |

## Security

- Network exposure: private IP only by default. With `create_public_ip = true`, inbound traffic still needs an NSG rule; the foundation's `vm` NSG denies traffic from the internet. If you add an SSH rule for testing, limit it to your own address and never commit that address.
- Identity and access: no Azure role beyond `Contributor` on `rg-lira-dev-cin` is needed to test. The module assigns no roles; giving the VM's identity a role later needs `Role Based Access Control Administrator` (or `Owner`) on that scope.
- Encryption and TLS: managed disks are encrypted at rest by Azure; secure boot and vTPM are on.
- Secrets: no password exists. The private SSH key stays on your computer. `custom_data` is `sensitive`, but it is still stored in Terraform state, so avoid putting secrets in it.

## Dependencies

The VNet and the `vm` or `agents` subnet (`liraspaces-foundation`). Your own SSH key pair.

## Environment differences

None in code. Prod may need a larger `size`.

## Tested

Not yet applied.

## Cost

The VM is charged by its size for the time it is allocated, plus the OS disk, plus the public IP if created. Stopping the VM inside Ubuntu does not stop the compute charge: deallocate it or destroy it.

## Known issues and open questions

- azurerm 5.x registers no resource providers by default. The subscription owner must register `Microsoft.Compute` and `Microsoft.Network` once, otherwise `apply` fails with `MissingSubscriptionRegistration` (a guest with Contributor on one resource group cannot register them).
- Not confirmed by a deploy: that `Standard_B1s` is offered in Central India for this subscription, has quota, and accepts trusted launch (secure boot and vTPM) with this image. If Azure refuses, try `Standard_B2ats_v2`.
- The image version is `latest`, taken when the VM is created. Updates afterwards are the VM's own (`apt`).
- Changing `custom_data`, the SSH key or `admin_username` replaces the VM.
- A private VM cannot be reached from your laptop. Check it in the portal (Run command), from another machine in the VNet, or use a temporary public IP with an NSG rule. Bastion and serial console are not set up by this module.
- Outbound internet depends on the subnet's default outbound access, which `vm` and `agents` keep until a NAT gateway is decided.
- The deployment agent software is not installed by this module.
