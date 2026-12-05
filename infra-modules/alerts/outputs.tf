output "action_group_id" {
  description = "Id of the action group (other alerts can use it too)."
  value       = azurerm_monitor_action_group.action_group.id
}

output "metric_alert_ids" {
  description = "Ids of the metric alerts, keyed like var.metric_alerts."
  value       = { for key, alert in azurerm_monitor_metric_alert.metric_alert : key => alert.id }
}

output "log_alert_ids" {
  description = "Ids of the log query alerts, keyed like var.log_alerts."
  value       = { for key, alert in azurerm_monitor_scheduled_query_rules_alert_v2.log_alert : key => alert.id }
}
