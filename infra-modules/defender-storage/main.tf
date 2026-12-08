# Microsoft Defender for Storage malware scanning for ONE storage account (the attachments account).
# It is set on the account itself, never subscription-wide. The resource has no name and no tags in
# Azure, so there is nothing to name or tag here. Defender's own "soft delete of malicious blobs"
# is not offered by this module on purpose: the app's Function quarantines the blob instead.
resource "azurerm_security_center_storage_defender" "storage_defender" {
  storage_account_id = var.storage_account_id # the one account to protect

  malware_scanning_on_upload_enabled          = var.malware_scanning_on_upload_enabled     # scan each blob when it is uploaded
  malware_scanning_on_upload_cap_gb_per_month = var.malware_scanning_cap_gb_per_month      # monthly GB limit (-1 = no limit), limits the per-GB cost
  scan_results_event_grid_topic_id            = var.scan_results_event_grid_topic_id       # optional topic that receives each scan result
  sensitive_data_discovery_enabled            = var.sensitive_data_discovery_enabled       # optional sensitive data discovery
  override_subscription_settings_enabled      = var.override_subscription_settings_enabled # account settings win over the subscription plan

  lifecycle {
    # Guard against switching on (and paying for) the wrong account: the account name in the id
    # must carry the environment and region, e.g. saliraattachdevcin for dev.
    precondition {
      condition     = endswith(local.storage_account_name, "${var.environment}cin")
      error_message = "The storage account in storage_account_id (${local.storage_account_name}) must end with '${var.environment}cin'. Check the environment and the id."
    }
  }
}
