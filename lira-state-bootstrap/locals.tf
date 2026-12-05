locals {
  # Tags every module call needs: the base tags plus the two the root decides.
  common_tags = merge(var.tags, {
    Environment   = "shared"
    TerraformRoot = "lira-state-bootstrap"
  })
}
