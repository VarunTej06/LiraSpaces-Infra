output "diagnostic_setting_ids" {
  description = "Ids of the diagnostic settings, keyed like var.targets."
  value       = { for key, setting in azurerm_monitor_diagnostic_setting.diagnostic_setting : key => setting.id }
}
