locals {
  # The resource group liraspaces-foundation made for this environment.
  resource_group_name = "rg-lira-${var.environment}-${var.location_short}"

  # Tags every module call needs: the base tags plus the two this root decides.
  common_tags = merge(var.tags, {
    Environment   = var.environment
    TerraformRoot = "liraspaces-dev"
  })

  # Queue names, passed to the event-grid module and used in role scopes and the Function settings.
  scan_queue_name        = "scan-results"
  scan_poison_queue_name = "scan-results-poison"

  # Container names on the attachments account (also made by the storage-account call).
  attachments_containers = ["attachments", "quarantine"]

  # Queue-level and container-level scopes (ids built from the account ids; no data blocks).
  scan_queue_scope        = "${module.function_storage.id}/queueServices/default/queues/${local.scan_queue_name}"
  scan_poison_queue_scope = "${module.function_storage.id}/queueServices/default/queues/${local.scan_poison_queue_name}"
  dead_letter_scope       = "${module.function_storage.id}/blobServices/default/containers/${module.event_grid.dead_letter_container_name}"

  # The Function identity's roles: descriptive key => scope and role.
  function_roles = merge(
    {
      function_storage_blob_owner = { scope = module.function_storage.id, role = "Storage Blob Data Owner" }
      scan_queue_reader           = { scope = local.scan_queue_scope, role = "Storage Queue Data Reader" }
      scan_queue_processor        = { scope = local.scan_queue_scope, role = "Storage Queue Data Message Processor" }
      poison_queue_sender         = { scope = local.scan_poison_queue_scope, role = "Storage Queue Data Message Sender" }
    },
    {
      for c in local.attachments_containers : "attachments_${c}_blob_contributor" => {
        scope = "${module.attachments_storage.id}/blobServices/default/containers/${c}"
        role  = "Storage Blob Data Contributor"
      }
    }
  )

  # The Event Grid topic identity's roles.
  event_grid_roles = {
    scan_queue_sender       = { scope = local.scan_queue_scope, role = "Storage Queue Data Message Sender" }
    dead_letter_contributor = { scope = local.dead_letter_scope, role = "Storage Blob Data Contributor" }
  }
}
