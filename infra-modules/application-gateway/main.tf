# Public IP of the gateway. Application Gateway v2 needs Standard SKU and a static address.
resource "azurerm_public_ip" "gateway_public_ip" {
  name                = local.pip_name
  location            = var.location
  resource_group_name = var.resource_group_name
  allocation_method   = "Static"
  sku                 = "Standard"
  zones               = var.zones
  tags                = local.tags

  lifecycle {
    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# The WAF policy: the rules the gateway uses to inspect each web request.
resource "azurerm_web_application_firewall_policy" "waf_policy" {
  name                = local.waf_policy_name
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = local.tags

  policy_settings {
    enabled                     = true
    mode                        = var.waf_mode
    request_body_check          = true
    max_request_body_size_in_kb = 128
    file_upload_limit_in_mb     = 100
  }

  # One custom rule per entry of var.custom_rules.
  dynamic "custom_rules" {
    for_each = var.custom_rules

    content {
      name                 = custom_rules.key
      priority             = custom_rules.value.priority
      rule_type            = custom_rules.value.rule_type
      action               = custom_rules.value.action
      enabled              = custom_rules.value.enabled
      rate_limit_duration  = custom_rules.value.rate_limit_duration
      rate_limit_threshold = custom_rules.value.rate_limit_threshold

      # All conditions of a rule must match for its action to apply.
      dynamic "match_conditions" {
        for_each = custom_rules.value.match_conditions

        content {
          operator           = match_conditions.value.operator
          match_values       = match_conditions.value.match_values
          negation_condition = match_conditions.value.negation_condition
          transforms         = match_conditions.value.transforms

          match_variables {
            variable_name = match_conditions.value.variable_name
            selector      = match_conditions.value.selector
          }
        }
      }
    }
  }

  managed_rules {
    # One managed rule set per entry of var.managed_rule_sets (OWASP 3.2 by default).
    dynamic "managed_rule_set" {
      for_each = var.managed_rule_sets

      content {
        type    = managed_rule_set.key
        version = managed_rule_set.value
      }
    }
  }

  lifecycle {
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    ignore_changes = [tags["CreatedDate"]]
  }
}

# The Application Gateway (WAF_v2) with the WAF policy attached.
resource "azurerm_application_gateway" "application_gateway" {
  name                = local.name
  location            = var.location
  resource_group_name = var.resource_group_name
  firewall_policy_id  = azurerm_web_application_firewall_policy.waf_policy.id
  http2_enabled       = true
  zones               = var.zones
  tags                = local.tags

  # WAF_v2 scales by itself between the two limits, so no fixed capacity is set.
  sku {
    name = "WAF_v2"
    tier = "WAF_v2"
  }

  autoscale_configuration {
    min_capacity = var.min_capacity
    max_capacity = var.max_capacity
  }

  # TLS 1.2 or newer only (owner's rule 7).
  ssl_policy {
    policy_type = "Predefined"
    policy_name = var.ssl_policy_name
  }

  # The gateway's own place in its dedicated subnet.
  gateway_ip_configuration {
    name      = local.gateway_ipconfig
    subnet_id = var.subnet_id
  }

  # The public frontend address.
  frontend_ip_configuration {
    name                 = local.frontend_name
    public_ip_address_id = azurerm_public_ip.gateway_public_ip.id
  }

  # One frontend port per distinct listener port.
  dynamic "frontend_port" {
    for_each = local.frontend_port_name

    content {
      name = frontend_port.value
      port = frontend_port.key
    }
  }

  # A managed identity is only needed to read certificates from Key Vault.
  dynamic "identity" {
    for_each = length(var.identity_ids) > 0 ? [1] : []

    content {
      type         = "UserAssigned"
      identity_ids = var.identity_ids
    }
  }

  # One certificate per entry of var.ssl_certificates, read from Key Vault.
  dynamic "ssl_certificate" {
    for_each = var.ssl_certificates

    content {
      name                = "cert-lira-${ssl_certificate.key}-${local.suffix}"
      key_vault_secret_id = ssl_certificate.value.key_vault_secret_id
    }
  }

  dynamic "backend_address_pool" {
    for_each = var.backend_pools

    content {
      name         = "bep-lira-${backend_address_pool.key}-${local.suffix}"
      fqdns        = backend_address_pool.value.fqdns
      ip_addresses = backend_address_pool.value.ip_addresses
    }
  }

  dynamic "probe" {
    for_each = var.probes

    content {
      name                                      = "probe-lira-${probe.key}-${local.suffix}"
      protocol                                  = probe.value.protocol
      path                                      = probe.value.path
      interval                                  = probe.value.interval
      timeout                                   = probe.value.timeout
      unhealthy_threshold                       = probe.value.unhealthy_threshold
      pick_host_name_from_backend_http_settings = true # the probe asks with the host name the backend setting uses

      match {
        status_code = probe.value.status_codes
      }
    }
  }

  dynamic "backend_http_settings" {
    for_each = var.backend_http_settings

    content {
      name                                = "bhs-lira-${backend_http_settings.key}-${local.suffix}"
      port                                = backend_http_settings.value.port
      protocol                            = backend_http_settings.value.protocol
      request_timeout                     = backend_http_settings.value.request_timeout
      cookie_based_affinity               = backend_http_settings.value.cookie_based_affinity
      pick_host_name_from_backend_address = true # forward the backend's own host name, as web apps expect
      probe_name                          = backend_http_settings.value.probe_key == null ? null : "probe-lira-${backend_http_settings.value.probe_key}-${local.suffix}"
    }
  }

  dynamic "http_listener" {
    for_each = var.listeners

    content {
      name                           = "lis-lira-${http_listener.key}-${local.suffix}"
      frontend_ip_configuration_name = local.frontend_name
      frontend_port_name             = local.frontend_port_name[http_listener.value.port]
      protocol                       = http_listener.value.protocol
      host_names                     = length(http_listener.value.host_names) > 0 ? http_listener.value.host_names : null
      ssl_certificate_name           = http_listener.value.ssl_certificate_key == null ? null : "cert-lira-${http_listener.value.ssl_certificate_key}-${local.suffix}"
    }
  }

  dynamic "request_routing_rule" {
    for_each = var.routing_rules

    content {
      name                       = "rule-lira-${request_routing_rule.key}-${local.suffix}"
      rule_type                  = "Basic"
      priority                   = request_routing_rule.value.priority
      http_listener_name         = "lis-lira-${request_routing_rule.value.listener_key}-${local.suffix}"
      backend_address_pool_name  = "bep-lira-${request_routing_rule.value.backend_pool_key}-${local.suffix}"
      backend_http_settings_name = "bhs-lira-${request_routing_rule.value.backend_http_settings_key}-${local.suffix}"
    }
  }

  depends_on = [azurerm_public_ip.gateway_public_ip, azurerm_web_application_firewall_policy.waf_policy]

  lifecycle {
    precondition {
      condition     = var.min_capacity <= var.max_capacity
      error_message = "min_capacity must not be larger than max_capacity."
    }

    precondition {
      condition = alltrue([
        for r in values(var.routing_rules) :
        contains(keys(var.listeners), r.listener_key) &&
        contains(keys(var.backend_pools), r.backend_pool_key) &&
        contains(keys(var.backend_http_settings), r.backend_http_settings_key)
      ])
      error_message = "Every routing rule must name an existing listener, backend pool and backend_http_settings key."
    }

    precondition {
      condition = alltrue([
        for s in values(var.backend_http_settings) : s.probe_key == null || contains(keys(var.probes), s.probe_key)
      ])
      error_message = "A probe_key in backend_http_settings must be a key of probes."
    }

    precondition {
      condition = alltrue([
        for l in values(var.listeners) :
        l.protocol == "Http" || (l.ssl_certificate_key != null && contains(keys(var.ssl_certificates), coalesce(l.ssl_certificate_key, "none")))
      ])
      error_message = "Every Https listener needs an ssl_certificate_key that is a key of ssl_certificates."
    }

    precondition {
      condition     = length(var.ssl_certificates) == 0 || length(var.identity_ids) > 0
      error_message = "Certificates in Key Vault need identity_ids: a managed identity that can read them."
    }

    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    ignore_changes = [tags["CreatedDate"]]
  }
}
