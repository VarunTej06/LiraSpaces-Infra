output "id" {
  description = "Resource id of the function app."
  value       = one(concat(azurerm_linux_function_app.function_app[*].id, azurerm_function_app_flex_consumption.function_app[*].id))
}

output "name" {
  description = "Name of the function app."
  value       = one(concat(azurerm_linux_function_app.function_app[*].name, azurerm_function_app_flex_consumption.function_app[*].name))
}

output "default_hostname" {
  description = "Default host name of the function app (<name>.azurewebsites.net)."
  value       = one(concat(azurerm_linux_function_app.function_app[*].default_hostname, azurerm_function_app_flex_consumption.function_app[*].default_hostname))
}

output "principal_id" {
  description = "Object id of the app's system-assigned identity. Give it the storage roles listed in the README (they differ for the classic and Flex kinds)."
  value       = one(concat(azurerm_linux_function_app.function_app[*].identity[0].principal_id, azurerm_function_app_flex_consumption.function_app[*].identity[0].principal_id))
}

output "service_plan_id" {
  description = "Id of the plan the app runs on."
  value       = local.service_plan_id
}
