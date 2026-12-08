locals {
  # Tags every module call needs: the base tags plus the two the root decides (both come from variables).
  common_tags = merge(var.tags, {
    Environment   = var.environment
    TerraformRoot = var.terraform_root
  })
}
