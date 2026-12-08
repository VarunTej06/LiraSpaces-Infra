locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "event-grid"
    ModuleAuthor = "Varun Tej"
  }

  # Built names: <type>-lira-[role]-<env>-<region>. evgt = Event Grid topic.
  topic_name = "evgt-lira-${var.role}-${var.environment}-${var.location_short}"

  # Name of the event subscription (evgs = Event Grid subscription), same pattern.
  event_subscription_name = "evgs-lira-${var.role}-${var.environment}-${var.location_short}"

  # The queues to create: the delivery queue and the poison queue the Function uses.
  queue_names = toset([var.queue_name, var.poison_queue_name])

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
