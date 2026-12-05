# Public IP of a public load balancer. Not created for an internal one (the default).
resource "azurerm_public_ip" "public_ip" {
  count = var.internal ? 0 : 1

  name                = local.pip_name
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard" # must match the load balancer's SKU
  tags                = local.tags

  lifecycle {
    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# The load balancer (Standard SKU) with one frontend: a private address or the public IP.
resource "azurerm_lb" "load_balancer" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  sku                 = "Standard"
  tags                = local.tags

  frontend_ip_configuration {
    name = local.frontend_name

    # Internal: an address from the subnet.
    subnet_id                     = var.internal ? var.subnet_id : null
    private_ip_address_allocation = var.internal ? "Dynamic" : null

    # Public: the public IP above. one() gives null when there is none.
    public_ip_address_id = one(azurerm_public_ip.public_ip[*].id)
  }

  depends_on = [azurerm_public_ip.public_ip]

  lifecycle {
    precondition {
      condition     = var.internal ? var.subnet_id != null : var.subnet_id == null
      error_message = "An internal load balancer needs subnet_id; a public one (internal = false) must leave subnet_id null."
    }

    # The Environment tag must agree with the environment in the name, so a wrong tag is caught at plan.
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# The pool of backends that share the traffic.
resource "azurerm_lb_backend_address_pool" "backend_address_pool" {
  name            = local.backend_pool_name
  loadbalancer_id = azurerm_lb.load_balancer.id

  depends_on = [azurerm_lb.load_balancer]
}

# One health probe per entry of var.probes.
resource "azurerm_lb_probe" "probe" {
  for_each = var.probes

  name                = each.key
  loadbalancer_id     = azurerm_lb.load_balancer.id
  protocol            = each.value.protocol
  port                = each.value.port
  request_path        = each.value.request_path # null for Tcp
  interval_in_seconds = each.value.interval_in_seconds
  number_of_probes    = each.value.number_of_probes

  depends_on = [azurerm_lb.load_balancer]
}

# One load balancing rule per entry of var.rules.
resource "azurerm_lb_rule" "load_balancing_rule" {
  for_each = var.rules

  name                           = each.key
  loadbalancer_id                = azurerm_lb.load_balancer.id
  frontend_ip_configuration_name = local.frontend_name
  protocol                       = each.value.protocol
  frontend_port                  = each.value.frontend_port
  backend_port                   = each.value.backend_port
  idle_timeout_in_minutes        = each.value.idle_timeout_in_minutes
  backend_address_pool_ids       = [azurerm_lb_backend_address_pool.backend_address_pool.id]
  # try() leaves a wrong probe_key to the precondition below, which explains it better.
  probe_id = try(azurerm_lb_probe.probe[each.value.probe_key].id, null)

  depends_on = [azurerm_lb_backend_address_pool.backend_address_pool, azurerm_lb_probe.probe]

  lifecycle {
    precondition {
      condition     = contains(keys(var.probes), each.value.probe_key)
      error_message = "The probe_key of rule '${each.key}' is not a key of var.probes."
    }
  }
}

# Puts each given network card into the backend pool.
resource "azurerm_network_interface_backend_address_pool_association" "backend_pool_association" {
  for_each = var.backend_network_interfaces

  network_interface_id    = each.value.network_interface_id
  ip_configuration_name   = each.value.ip_configuration_name
  backend_address_pool_id = azurerm_lb_backend_address_pool.backend_address_pool.id

  depends_on = [azurerm_lb_backend_address_pool.backend_address_pool]
}
