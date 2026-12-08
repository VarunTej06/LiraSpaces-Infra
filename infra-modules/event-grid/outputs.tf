output "topic_id" {
  description = "Resource id of the Event Grid topic. Defender for Storage publishes to it."
  value       = azurerm_eventgrid_topic.eventgrid_topic.id
}

output "topic_name" {
  description = "Name of the Event Grid topic."
  value       = azurerm_eventgrid_topic.eventgrid_topic.name
}

output "principal_id" {
  description = "Object id of the topic's system-assigned identity. The calling root gives it the Storage Queue Data Message Sender and Storage Blob Data Contributor roles."
  value       = azurerm_eventgrid_topic.eventgrid_topic.identity[0].principal_id
}

output "queue_names" {
  description = "Names of the queues created (scan results and poison)."
  value       = [for q in azurerm_storage_queue.storage_queue : q.name]
}

output "dead_letter_container_name" {
  description = "Name of the dead-letter container."
  value       = azurerm_storage_container.dead_letter_container.name
}

output "event_subscription_id" {
  description = "Resource id of the event subscription, or null while create_event_subscription is false."
  value       = one(azurerm_eventgrid_event_subscription.event_subscription[*].id)
}
