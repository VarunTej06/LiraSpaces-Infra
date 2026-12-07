locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "application-gateway"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by every name below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  name               = "agw-lira-${local.suffix}"          # the gateway
  waf_policy_name    = "wafp-lira-agw-${local.suffix}"     # its WAF policy
  pip_name           = "pip-lira-agw-${local.suffix}"      # its public IP
  frontend_name      = "fe-lira-agw-${local.suffix}"       # the public frontend
  gateway_ipconfig   = "ipconfig-lira-agw-${local.suffix}" # the gateway's place in the subnet
  frontend_port_name = { for port in local.listener_ports : port => "feport-lira-${port}-${local.suffix}" }

  # The distinct ports the listeners use, one frontend port each.
  listener_ports = toset([for listener in values(var.listeners) : listener.port])

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
