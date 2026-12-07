output "id" {
  description = "Resource id of the web app."
  value       = azurerm_linux_web_app.web_app.id
}

output "name" {
  description = "Name of the web app."
  value       = azurerm_linux_web_app.web_app.name
}

output "default_hostname" {
  description = "Default host name of the app (<name>.azurewebsites.net)."
  value       = azurerm_linux_web_app.web_app.default_hostname
}

output "service_plan_id" {
  description = "Id of the App Service plan the app runs on."
  value       = azurerm_linux_web_app.web_app.service_plan_id
}
