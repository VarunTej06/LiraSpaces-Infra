locals {
  # Tags the module sets itself (owner's rule 13).
  module_tags = {
    Module       = "virtual-machine"
    ModuleAuthor = "Varun Tej"
  }

  # Suffix shared by every name below: <env>-<region>.
  suffix = "${var.environment}-${var.location_short}"

  name         = "vm-lira-${var.role}-${local.suffix}"       # the virtual machine (also its host name)
  nic_name     = "nic-lira-vm${var.role}-${local.suffix}"    # its network card
  os_disk_name = "osdisk-lira-vm${var.role}-${local.suffix}" # its operating system disk
  pip_name     = "pip-lira-vm${var.role}-${local.suffix}"    # its public IP, only if create_public_ip

  # Name of the one IP configuration on the network card; a load balancer backend refers to it.
  ip_configuration_name = "ipconfig-lira-vm${var.role}-${local.suffix}"

  # Ubuntu Server 24.04 LTS (generation 2), newest patch level at creation time.
  image = {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  # Caller tags + module tags + the created date.
  tags = merge(var.tags, local.module_tags, {
    CreatedDate = formatdate("YYYY-MM-DD", timestamp())
  })
}
