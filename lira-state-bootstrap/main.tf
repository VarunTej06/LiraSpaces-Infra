# Run ONCE by the owner. Creates the state resource group, the state storage account and its
# containers (plus the owner's data-plane role on the account, see the last resource).
# State is local at first; after the first apply, backend.tf is enabled and
# `terraform init -migrate-state` moves it into the account created here.

# The caller (owner) identity. A data block is allowed here: this is a root, not a module.
data "azurerm_client_config" "current" {}

# rg-lira-tfstate-shared-cin. A CanNotDelete lock (so nobody deletes the state by accident) is added when
# resource_group_lock_enabled is true; it is false while testing.
module "state_resource_group" {
  source          = "../infra-modules/resource-group"
  subscription_id = var.subscription_id

  environment                 = "shared"
  role                        = "tfstate"
  location                    = var.location
  location_short              = var.location_short
  resource_group_lock_enabled = var.resource_group_lock_enabled
  lock_level                  = "CanNotDelete"
  tags                        = local.common_tags
}

# saliratfstatesharedcin: Entra-only (no shared keys), firewall Deny with the owner's IP allowed,
# versioning, 30-day soft delete, TLS 1.2 (defaults of the module).
module "state_storage" {
  source          = "../infra-modules/storage-account"
  subscription_id = var.subscription_id

  environment         = "shared"
  role                = "tfstate"
  location            = var.location
  location_short      = var.location_short
  resource_group_name = module.state_resource_group.name
  replication_type    = var.replication_type
  containers          = var.state_containers

  # The public endpoint is kept because laptops and pipeline agents must reach it;
  # the firewall (default Deny) limits it to the allowed IPs.
  public_network_access     = "Enabled"
  allowed_ip_addresses      = var.allowed_ip_addresses
  shared_access_key_enabled = false

  tags = merge(local.common_tags, { DataClassification = "Confidential" })

  # Explicit order (owner's rule). Terraform forbids depends_on on a module call while the module has its own
  # provider block: uncomment this when those provider blocks are deleted.
  # depends_on = [module.state_resource_group]
}

# With shared keys off, reading and writing state needs a data-plane role.
# Without it the owner could create the account but not migrate state into it.
# A role assignment can take a few minutes to take effect.
resource "azurerm_role_assignment" "owner_state_access" {
  scope                = module.state_storage.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = data.azurerm_client_config.current.object_id

  # Explicit order: the account first, even though scope already references it.
  depends_on = [module.state_storage]
}
