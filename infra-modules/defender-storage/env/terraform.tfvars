subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret

# Standalone test values (committed: names and ids only, no secrets).
environment        = "dev"
storage_account_id = "/subscriptions/023085d5-c6b5-4ac4-a9b6-b84306f5ea9f/resourceGroups/rg-lira-dev-cin/providers/Microsoft.Storage/storageAccounts/saliraattachdevcin" # the attachments account (storage-account module)

malware_scanning_on_upload_enabled     = true
malware_scanning_cap_gb_per_month      = 100
scan_results_event_grid_topic_id       = null # set to an Event Grid topic id to receive scan results
sensitive_data_discovery_enabled       = false
override_subscription_settings_enabled = true
