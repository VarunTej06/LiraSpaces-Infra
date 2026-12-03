locals {
  # Tags every module call needs: the base tags plus the two this root decides.
  common_tags = merge(var.tags, {
    Environment   = var.environment
    TerraformRoot = "liraspaces-foundation"
  })
}
