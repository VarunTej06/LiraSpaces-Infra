locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "private-endpoint"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by every name below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  name     = "pep-lira-${var.role}-${local.suffix}"    # the endpoint
  nic_name = "nic-lira-pep${var.role}-${local.suffix}" # its network card
  psc_name = "psc-lira-${var.role}-${local.suffix}"    # the private service connection
  zg_name  = "pdzg-lira-${var.role}-${local.suffix}"   # the DNS zone group

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
