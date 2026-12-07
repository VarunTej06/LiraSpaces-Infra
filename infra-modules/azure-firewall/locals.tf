locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "azure-firewall"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by every name below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  name            = "afw-lira-${local.suffix}"              # the firewall
  policy_name     = "afwp-lira-${local.suffix}"             # the firewall policy that holds the rules
  pip_name        = "pip-lira-afw-${local.suffix}"          # public IP for traffic
  mgmt_pip_name   = "pip-lira-afwmgmt-${local.suffix}"      # public IP for Azure's management traffic
  ipconfig_name   = "ipconfig-lira-afw-${local.suffix}"     # traffic IP configuration
  mgmt_ipconfig   = "ipconfig-lira-afwmgmt-${local.suffix}" # management IP configuration
  has_mgmt_subnet = var.management_subnet_id != null

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
