# The dev environment: calls the service modules, using what data.tf read from the foundation.
# More modules are added here later (Key Vault, registry, PostgreSQL, Container Apps ...).

# saliraattachdevcin: private blob storage for ticket attachments.
module "attachments_storage" {
  source          = "../infra-modules/storage-account"
  subscription_id = var.subscription_id

  environment         = var.environment
  role                = "attach"
  resource_group_name = data.azurerm_resource_group.resource_group.name
  containers          = ["attachments"]

  # CORS only for the site address(es) given; empty means no rule.
  cors_allowed_origins = var.cors_allowed_origins

  # Secure defaults stay: no shared keys, TLS 1.2, firewall Deny.
  public_network_access = var.attachments_public_network_access
  allowed_ip_addresses  = var.allowed_ip_addresses

  tags = merge(local.common_tags, { DataClassification = "Confidential" })

  # Explicit order (owner's rule). Terraform forbids depends_on on a module call while the module has its own
  # provider block: uncomment this when those provider blocks are deleted.
  # depends_on = [data.azurerm_resource_group.resource_group]
}
