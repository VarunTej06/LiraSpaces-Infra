locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "container-apps"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by every name below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  environment_name = "cae-lira-${local.suffix}" # the Container Apps environment

  # Azure creates a second, platform-managed resource group for the environment's own load balancer
  # and IPs. Naming it here keeps it recognisable and stops later plans wanting to replace the environment.
  infrastructure_resource_group_name = "rg-lira-caeinfra-${local.suffix}"

  # ca-lira-<key>-<env>-<region> for every app key (web, api ...).
  app_names = { for key in keys(var.apps) : key => "ca-lira-${key}-${local.suffix}" }

  # The pay-per-use workload profile. Azure requires this profile to be named exactly "Consumption".
  consumption_profile = "Consumption"

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
