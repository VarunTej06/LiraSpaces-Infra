output "id" {
  description = "Resource id of the function app."
  value       = azurerm_linux_function_app.function_app.id
}

output "name" {
  description = "Name of the function app."
  value       = azurerm_linux_function_app.function_app.name
}

output "default_hostname" {
  description = "Default host name of the function app (<name>.azurewebsites.net)."
  value       = azurerm_linux_function_app.function_app.default_hostname
}

output "principal_id" {
  description = "Object id of the app's system-assigned identity. Give it the three storage roles (see the README) and any other role it needs."
  value       = azurerm_linux_function_app.function_app.identity[0].principal_id
}

output "service_plan_id" {
  description = "Id of the App Service plan the app runs on."
  value       = azurerm_linux_function_app.function_app.service_plan_id
}
