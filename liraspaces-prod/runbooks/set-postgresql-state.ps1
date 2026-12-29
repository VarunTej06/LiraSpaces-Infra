<#
  Starts or stops one Azure Database for PostgreSQL Flexible Server.
  Run by the Automation account aa-lira-ops-<env>-cin on a schedule (DESIGN.md, 17 Dec 2026).

  - It signs in with the account's managed identity: no password or key anywhere.
  - It calls the management REST API directly (Invoke-AzRestMethod, part of Az.Accounts), so no
    other PowerShell module is needed.
  - It acts only when the server is in the state the action expects, so a repeated run or a
    run on a server someone already started or stopped changes nothing.
#>
param(
    # Full resource id of the server: /subscriptions/<id>/resourceGroups/<rg>/providers/Microsoft.DBforPostgreSQL/flexibleServers/<name>
    [Parameter(Mandatory = $true)]
    [string] $ServerResourceId,

    # Start a Stopped server, or Stop a Ready one.
    [Parameter(Mandatory = $true)]
    [ValidateSet("Start", "Stop")]
    [string] $Action
)

$ErrorActionPreference = "Stop"
$apiVersion = "2024-08-01"

# The identity may hold a role on one server only, so name the subscription instead of letting
# Connect-AzAccount search for one.
$subscriptionId = $ServerResourceId.Split("/")[2]
Connect-AzAccount -Identity -Subscription $subscriptionId | Out-Null

# Read the current state. 'Ready' means running, 'Stopped' means stopped; anything else
# ('Starting', 'Stopping', 'Updating') is a change already in progress.
$get = Invoke-AzRestMethod -Method GET -Path "$ServerResourceId`?api-version=$apiVersion"
if ($get.StatusCode -ne 200) {
    throw "Could not read the server (HTTP $($get.StatusCode)): $($get.Content)"
}
$state = ($get.Content | ConvertFrom-Json).properties.state
Write-Output "Server state: $state. Requested action: $Action."

$wanted = if ($Action -eq "Start") { "Stopped" } else { "Ready" }
if ($state -ne $wanted) {
    Write-Output "Nothing to do: the server is '$state', and $Action needs '$wanted'."
    return
}

$verb = $Action.ToLower()
$post = Invoke-AzRestMethod -Method POST -Path "$ServerResourceId/$verb`?api-version=$apiVersion"
# 200 = done, 202 = accepted (Azure finishes it in the background).
if ($post.StatusCode -notin 200, 202) {
    throw "The $verb request failed (HTTP $($post.StatusCode)): $($post.Content)"
}
Write-Output "The $verb request was accepted (HTTP $($post.StatusCode))."
