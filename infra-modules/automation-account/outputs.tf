output "id" {
  description = "Id of the Automation account."
  value       = azurerm_automation_account.automation_account.id
}

output "name" {
  description = "Name of the Automation account."
  value       = azurerm_automation_account.automation_account.name
}

output "principal_id" {
  description = "Object id of the account's system-assigned identity (an identifier, not a secret). The caller can give it roles."
  value       = azurerm_automation_account.automation_account.identity[0].principal_id
}

output "runbook_ids" {
  description = "Ids of the runbooks, keyed like var.runbooks."
  value       = { for key, runbook in azurerm_automation_runbook.runbook : key => runbook.id }
}

output "schedule_ids" {
  description = "Ids of the schedules, keyed like var.schedules."
  value       = { for key, schedule in azurerm_automation_schedule.schedule : key => schedule.id }
}
