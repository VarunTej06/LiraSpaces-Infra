locals {
  # Account name = last part of the resource id; used only for the environment check in main.tf.
  # No tags are built: azurerm_security_center_storage_defender has no tags argument.
  storage_account_name = element(split("/", var.storage_account_id), length(split("/", var.storage_account_id)) - 1)
}
