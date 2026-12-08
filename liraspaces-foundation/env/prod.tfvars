subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret (DESIGN.md section 5)

# prod environment (committed: names and ranges only). 10.30.0.0/16; 10.0.0.0/16 is reserved for a hub.
environment   = "prod"
address_space = ["10.30.0.0/16"]

# Subnets are /27 (27 usable addresses); cae is /26 for scale room (Container Apps needs at least /27).
# The private-only modules (DESIGN.md rule 27, section 11 decision 3) add agw, aci, app, func and aks below; AzureFirewallSubnet is a separate variable (its name is fixed by Azure).
subnets = {
  pe = { # private endpoints
    address_prefix                    = "10.30.0.0/27"
    private_endpoint_network_policies = "NetworkSecurityGroupEnabled" # the pe NSG applies to private endpoints
    default_outbound_access_enabled   = false                         # never needs the internet
  }
  vm     = { address_prefix = "10.30.0.32/27" } # virtual machines
  agents = { address_prefix = "10.30.0.64/27" } # self-hosted deployment agent
  cae = {                                       # Container Apps environment
    address_prefix = "10.30.0.128/26"
    delegation = {
      service_name = "Microsoft.App/environments"
      actions      = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }

  # Application Gateway v2: its own subnet, no delegation (Azure allows nothing else in it).
  agw = { address_prefix = "10.30.1.64/26" }

  # Container Instances group with a private address: delegated, used by nothing else.
  aci = {
    address_prefix = "10.30.1.128/27"
    delegation = {
      service_name = "Microsoft.ContainerInstance/containerGroups"
      actions      = ["Microsoft.Network/virtualNetworks/subnets/action"]
    }
  }

  # VNet integration for App Service, Function App (Elastic Premium) and Logic App Standard (shared by the three).
  app = {
    address_prefix = "10.30.1.192/26"
    delegation = {
      service_name = "Microsoft.Web/serverFarms"
      actions      = ["Microsoft.Network/virtualNetworks/subnets/action"]
    }
  }

  # VNet integration for the Flex Consumption function app (it uses the Container Apps delegation, not serverFarms).
  func = {
    address_prefix = "10.30.2.0/26"
    delegation = {
      service_name = "Microsoft.App/environments"
      actions      = ["Microsoft.Network/virtualNetworks/subnets/join/action"]
    }
  }

  # AKS nodes (Azure CNI overlay: pods do not use VNet addresses).
  aks = { address_prefix = "10.30.2.64/26" }
}

# Subnets whose name Azure fixes, keyed by that exact name (not in the subnets map, whose names are built as
# snet-lira-<key>-<env>-cin). Allowed keys: AzureFirewallSubnet, AzureFirewallManagementSubnet, AzureBastionSubnet,
# GatewaySubnet, RouteServerSubnet. At least /26 (/27 for GatewaySubnet and RouteServerSubnet); no NSG, no delegation.
special_subnets = {
  AzureFirewallSubnet = { address_prefix = "10.30.1.0/26" }
}

# One NSG per subnet key, with no extra rules for now (Azure's defaults: VNet traffic allowed, Internet inbound denied).
# Add rules here as services need them, e.g. the Container Apps rules for cae.
network_security_groups = {
  pe     = {}
  vm     = {}
  agents = {}
  cae    = {}
  aci    = {}
  app    = {}
  func   = {}
  aks    = {}

  # Application Gateway v2 needs these inbound rules on its subnet (Azure's default rules already allow the load balancer).
  agw = {
    rules = {
      allow-gateway-manager = {
        priority                     = 100
        direction                    = "Inbound"
        access                       = "Allow"
        protocol                     = "Tcp"
        destination_port_ranges      = ["65200-65535"] # infrastructure ports for the v2 SKU
        source_address_prefixes      = ["GatewayManager"]
        destination_address_prefixes = ["*"]
        description                  = "Azure management traffic to Application Gateway v2"
      }
      allow-https-http-inbound = {
        priority                     = 110
        direction                    = "Inbound"
        access                       = "Allow"
        protocol                     = "Tcp"
        destination_port_ranges      = ["80", "443"]
        source_address_prefixes      = ["Internet"]
        destination_address_prefixes = ["*"]
        description                  = "Client traffic to the public frontend"
      }
    }
  }
}

tags = {
  Application           = "Lira Spaces"
  Owner                 = "Varun"
  CostCenter            = "CC-Foundation"
  CostCenterEnvironment = "CC-Foundation-Prod"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  Purpose               = "Lira Spaces Foundation-Resources"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "high"
}

# Management lock on the resource group (CanNotDelete). Off while testing so destroy works; switch it on when needed.
resource_group_lock_enabled = false
