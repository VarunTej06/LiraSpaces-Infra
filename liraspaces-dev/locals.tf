locals {
  # The resource group liraspaces-foundation made for this environment.
  resource_group_name = "rg-lira-${var.environment}-${var.location_short}"

  # Tags every module call needs: the base tags plus the two this root decides.
  common_tags = merge(var.tags, {
    Environment   = var.environment
    TerraformRoot = "liraspaces-dev"
  })
}
