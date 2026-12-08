# Run ONCE by the owner. Creates the state resource group, the state storage account and its
# containers (plus the owner's data-plane role on the account, see the last resource).
# State is local at first; after the first apply, backend.tf is enabled and
# `terraform init -migrate-state` moves it into the account created here.

# The caller (owner) identity. A data block is allowed here: this is a root, not a module.
data "azurerm_client_config" "current" {}

# rg-lira-<role>-<environment>-<region> (rg-lira-tfstate-shared-cin). A lock of level var.lock_level (so nobody deletes the
# state by accident) is added when resource_group_lock_enabled is true; set that in the env tfvars file.
module "state_resource_group" {
  source          = "../infra-modules/resource-group"
  subscription_id = var.subscription_id

  environment                 = var.environment
  role                        = var.role
  location                    = var.location
  location_short              = var.location_short
  resource_group_lock_enabled = var.resource_group_lock_enabled
  lock_level                  = var.lock_level
  tags                        = local.common_tags
}

# salira<role><environment>cin (saliratfstatesharedcin): the settings below come from the env tfvars file (shared keys, public
# access, versioning, soft delete); the module keeps TLS 1.2 and the firewall default Deny with the allowed IPs.
module "state_storage" {
  source          = "../infra-modules/storage-account"
  subscription_id = var.subscription_id

  environment         = var.environment
  role                = var.role
  location            = var.location
  location_short      = var.location_short
  resource_group_name = module.state_resource_group.name
  replication_type    = var.replication_type
  versioning_enabled  = var.versioning_enabled
  soft_delete_days    = var.soft_delete_days
  containers          = var.state_containers

  # Laptops and pipeline agents must reach the account, so the public endpoint is normally Enabled;
  # the firewall (default Deny) limits it to the allowed IPs.
  public_network_access     = var.public_network_access
  allowed_ip_addresses      = var.allowed_ip_addresses
  shared_access_key_enabled = var.shared_access_key_enabled

  tags = merge(local.common_tags, { DataClassification = var.data_classification })

  # Explicit order (owner's rule). Terraform forbids depends_on on a module call while the module has its own
  # provider block: uncomment this when those provider blocks are deleted.
  # depends_on = [module.state_resource_group]
}

# With shared keys off, reading and writing state needs a data-plane role (var.owner_role_definition_name).
# Without it the owner could create the account but not migrate state into it.
# A role assignment can take a few minutes to take effect.
resource "azurerm_role_assignment" "owner_state_access" {
  scope                = module.state_storage.id
  role_definition_name = var.owner_role_definition_name
  principal_id         = data.azurerm_client_config.current.object_id

  # Explicit order: the account first, even though scope already references it.
  depends_on = [module.state_storage]
}
