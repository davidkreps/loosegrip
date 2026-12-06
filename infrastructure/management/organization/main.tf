data "aws_organizations_organization" "current" {}

locals {
  root_id = data.aws_organizations_organization.current.roots[0].id
}

# ADR-0001: a dedicated OU for all loosegrip accounts, directly under the root.
resource "aws_organizations_organizational_unit" "loosegrip" {
  name      = var.ou_name
  parent_id = local.root_id
}
