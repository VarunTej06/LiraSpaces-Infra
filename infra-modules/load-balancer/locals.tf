locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "load-balancer"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by every name below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  name              = "lb-lira-${var.role}-${local.suffix}"    # the load balancer
  pip_name          = "pip-lira-lb${var.role}-${local.suffix}" # its public IP, only when internal = false
  frontend_name     = "fe-lira-lb${var.role}-${local.suffix}"  # the frontend (the address clients call)
  backend_pool_name = "bep-lira-lb${var.role}-${local.suffix}" # the pool of servers behind it

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
