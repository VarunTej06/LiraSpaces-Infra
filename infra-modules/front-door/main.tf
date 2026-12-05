# The Front Door profile: the global service that holds everything below.
resource "azurerm_cdn_frontdoor_profile" "frontdoor_profile" {
  name                = local.profile_name
  resource_group_name = var.resource_group_name
  sku_name            = var.sku_name
  tags                = local.tags

  lifecycle {
    precondition {
      condition     = var.tags["Environment"] == var.environment
      error_message = "tags[\"Environment\"] must equal var.environment."
    }

    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }
}

# The public entry point. Azure gives it a host name ending in azurefd.net.
resource "azurerm_cdn_frontdoor_endpoint" "frontdoor_endpoint" {
  name                     = local.endpoint_name
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.frontdoor_profile.id
  tags                     = local.tags

  lifecycle {
    # CreatedDate comes from timestamp(); ignoring it keeps later plans clean.
    ignore_changes = [tags["CreatedDate"]]
  }

  depends_on = [azurerm_cdn_frontdoor_profile.frontdoor_profile]
}

# A group of back ends plus the rules for checking their health and sharing traffic between them.
resource "azurerm_cdn_frontdoor_origin_group" "origin_group" {
  name                     = local.origin_group_name
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.frontdoor_profile.id

  # Do not pin a visitor to one back end: the site keeps no session on a particular server.
  session_affinity_enabled = false

  # Empty block: Azure's default sampling (the block is required, even with defaults).
  load_balancing {}

  health_probe {
    protocol            = "Https" # traffic to the origin is HTTPS only, so the check is too
    path                = var.health_probe.path
    request_type        = var.health_probe.request_type
    interval_in_seconds = var.health_probe.interval_in_seconds
  }

  depends_on = [azurerm_cdn_frontdoor_profile.frontdoor_profile]
}

# One back end per entry of var.origins.
resource "azurerm_cdn_frontdoor_origin" "origin" {
  for_each = var.origins

  name                          = local.origin_names[each.key]
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.origin_group.id
  host_name                     = each.value.host_name
  origin_host_header            = coalesce(each.value.origin_host_header, each.value.host_name)
  priority                      = each.value.priority
  weight                        = each.value.weight
  enabled                       = each.value.enabled

  # Front Door checks that the back end's TLS certificate matches its host name.
  certificate_name_check_enabled = true

  depends_on = [azurerm_cdn_frontdoor_origin_group.origin_group]
}

# The route: which requests on the endpoint go to which origin group, and over which protocol.
resource "azurerm_cdn_frontdoor_route" "route" {
  name                          = local.route_name
  cdn_frontdoor_endpoint_id     = azurerm_cdn_frontdoor_endpoint.frontdoor_endpoint.id
  cdn_frontdoor_origin_group_id = azurerm_cdn_frontdoor_origin_group.origin_group.id
  cdn_frontdoor_origin_ids      = [for origin in azurerm_cdn_frontdoor_origin.origin : origin.id] # used by Terraform for ordering

  patterns_to_match      = ["/*"]            # every path
  supported_protocols    = ["Http", "Https"] # Http is accepted only so that it can be redirected
  https_redirect_enabled = true              # visitors using http:// are sent to https://
  forwarding_protocol    = "HttpsOnly"       # Front Door always talks HTTPS to the back end
  link_to_default_domain = true              # serve on the azurefd.net host name

  # No cache block: caching stays off, so per-user pages are never stored at the edge.

  depends_on = [
    azurerm_cdn_frontdoor_endpoint.frontdoor_endpoint,
    azurerm_cdn_frontdoor_origin.origin,
  ]
}

# Attaches the WAF policy to the endpoint. Created only when var.enable_waf is true.
resource "azurerm_cdn_frontdoor_security_policy" "security_policy" {
  count = var.enable_waf ? 1 : 0

  name                     = local.security_policy_name
  cdn_frontdoor_profile_id = azurerm_cdn_frontdoor_profile.frontdoor_profile.id

  security_policies {
    firewall {
      cdn_frontdoor_firewall_policy_id = var.waf_policy_id

      association {
        patterns_to_match = ["/*"] # the only value Azure accepts

        domain {
          cdn_frontdoor_domain_id = azurerm_cdn_frontdoor_endpoint.frontdoor_endpoint.id
        }
      }
    }
  }

  lifecycle {
    # Asking for a WAF without saying which one must stop at plan, not leave the site unprotected.
    precondition {
      condition     = var.waf_policy_id != null
      error_message = "enable_waf is true, so waf_policy_id must be set."
    }
  }

  depends_on = [azurerm_cdn_frontdoor_endpoint.frontdoor_endpoint]
}
