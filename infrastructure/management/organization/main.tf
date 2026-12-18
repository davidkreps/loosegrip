# The organization itself, imported so that its enabled policy types and trusted service access
# are code rather than console state. Destroying this resource would delete the organization.
#
# Terraform disables any trusted service that is live but missing from this list. Before changing
# it, compare with `aws organizations list-aws-service-access-for-organization`.
#   sso:     IAM Identity Center (enabled by the bootstrap runbook)
#   iam:     centralized root access for member accounts (root_access.tf)
#   account: account renames through PutAccountName (ADR-0005, Naming)
import {
  to = aws_organizations_organization.this
  id = var.organization_id
}

resource "aws_organizations_organization" "this" {
  feature_set          = "ALL"
  enabled_policy_types = ["SERVICE_CONTROL_POLICY"]
  aws_service_access_principals = [
    "account.amazonaws.com",
    "iam.amazonaws.com",
    "sso.amazonaws.com",
  ]

  lifecycle {
    prevent_destroy = true
  }
}

locals {
  root_id = aws_organizations_organization.this.roots[0].id
}

# ADR-0001: a dedicated OU for all loosegrip accounts, directly under the root.
resource "aws_organizations_organizational_unit" "loosegrip" {
  name      = var.ou_name
  parent_id = local.root_id
}
