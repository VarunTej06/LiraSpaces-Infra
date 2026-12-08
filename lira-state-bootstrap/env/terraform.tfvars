subscription_id = "023085d5-c6b5-4ac4-a9b6-b84306f5ea9f" # an identifier, not a secret (DESIGN.md section 5)

# Committed: no secrets and no IP address.
# The firewall IP is passed outside git:
#   PowerShell:  $env:TF_VAR_allowed_ip_addresses = '["<your-public-ip>"]'
#   bash:        export TF_VAR_allowed_ip_addresses='["<your-public-ip>"]'
tags = {
  Application           = "Lira Spaces"
  Owner                 = "Varun"
  CostCenter            = "CC-Bootstrap"
  CostCenterEnvironment = "CC-Bootstrap"
  ManagedBy             = "Terraform"
  Repository            = "LiraSpaces-Infra"
  Purpose               = "State management - Bootstrap-Resources"
  BusinessContact       = "Y Varun Tej"
  SupportContact        = "T Sumanth; K Naveen"
  Criticality           = "high"
}

# Names: rg-lira-<role>-<environment>-cin and salira<role><environment>cin. One value for the group, the account and the tag.
environment         = "shared"               # allowed: dev, prod, shared
role                = "tfstate"              # 1-12 lowercase letters or digits
terraform_root      = "lira-state-bootstrap" # TerraformRoot tag: the folder name of this root
data_classification = "Confidential"         # allowed: Public, Internal, Confidential

# Management lock on the resource group. Off while testing so destroy works; switch it on when needed.
resource_group_lock_enabled = false          # allowed: true, false
lock_level                  = "CanNotDelete" # allowed: CanNotDelete, ReadOnly

# The state storage account.
state_containers          = ["tfstate-bootstrap", "tfstate-dev", "tfstate-prod"] # one per state owner
replication_type          = "LRS"                                                # allowed: LRS, ZRS, GRS, RAGRS
versioning_enabled        = true                                                 # allowed: true, false
soft_delete_days          = 30                                                   # allowed: 1 to 365
public_network_access     = "Enabled"                                            # allowed: Enabled (firewall Deny except allowed IPs), Disabled
shared_access_key_enabled = false                                                # allowed: false (Entra ID only), true

# Data-plane role for the person who runs this root (so state can be read and written without keys).
owner_role_definition_name = "Storage Blob Data Contributor" # allowed: Storage Blob Data Contributor, Storage Blob Data Owner
