subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret (DESIGN.md section 5)

# prod environment (committed: names and ranges only). 10.30.0.0/16; 10.0.0.0/16 is reserved for a hub.
environment   = "prod"
address_space = ["10.30.0.0/16"]

# Subnets are /27 (27 usable addresses); cae is /26 for scale room (Container Apps needs at least /27).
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
}

# One NSG per subnet key, with no extra rules for now (Azure's defaults: VNet traffic allowed, Internet inbound denied).
# Add rules here as services need them, e.g. the Container Apps rules for cae.
network_security_groups = {
  pe     = {}
  vm     = {}
  agents = {}
  cae    = {}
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
