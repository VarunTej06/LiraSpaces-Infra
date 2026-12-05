# Optional public IP, only when create_public_ip is true (off by default).
resource "azurerm_public_ip" "public_ip" {
  count = var.create_public_ip ? 1 : 0

  name                = local.pip_name
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard" # inbound traffic is blocked unless an NSG rule allows it
  tags                = local.tags

  lifecycle {
    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# The VM's network card in the given subnet. The subnet's NSG controls what can reach it.
resource "azurerm_network_interface" "network_interface" {
  name                = local.nic_name
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags

  ip_configuration {
    name                          = local.ip_configuration_name
    subnet_id                     = var.subnet_id
    private_ip_address_allocation = "Dynamic" # Azure picks a free address in the subnet
    # one() gives the public IP's id, or null when no public IP was created.
    public_ip_address_id = one(azurerm_public_ip.public_ip[*].id)
  }

  depends_on = [azurerm_public_ip.public_ip]

  lifecycle {
    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# The Ubuntu virtual machine. Sign-in is by SSH key only.
resource "azurerm_linux_virtual_machine" "linux_virtual_machine" {
  name                  = local.name
  location              = var.location
  resource_group_name   = var.resource_group_name
  size                  = var.size
  network_interface_ids = [azurerm_network_interface.network_interface.id]
  tags                  = local.tags

  admin_username                  = var.admin_username
  disable_password_authentication = true # no password exists, so none can be guessed or leaked

  admin_ssh_key {
    username   = var.admin_username
    public_key = trimspace(var.admin_ssh_public_key) # a .pub file ends with a newline
  }

  # Trusted launch: only signed boot software runs, with a virtual TPM.
  secure_boot_enabled = true
  vtpm_enabled        = true

  # Azure wants cloud-init text in Base64.
  custom_data = var.custom_data == null ? null : base64encode(var.custom_data)

  # A system-assigned identity, so software on the VM can get Azure access through role assignments.
  identity {
    type = "SystemAssigned"
  }

  os_disk {
    name                 = local.os_disk_name
    caching              = "ReadWrite"
    storage_account_type = "StandardSSD_LRS" # encrypted at rest by Azure
  }

  source_image_reference {
    publisher = local.image.publisher
    offer     = local.image.offer
    sku       = local.image.sku
    version   = local.image.version
  }

  depends_on = [azurerm_network_interface.network_interface]

  lifecycle {
    # The Environment tag must agree with the environment in the name, so a wrong tag is caught at plan.
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}
