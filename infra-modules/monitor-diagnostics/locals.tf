locals {
  # diag-lira-<key>-<env>-<region> for every target key.
  names = {
    for key in keys(var.targets) :
    key => join("-", ["diag", "lira", key, var.environment, var.location_short])
  }
}
