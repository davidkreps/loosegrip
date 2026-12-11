# ADR-0005 guardrails, attached to the loosegrip OU. SCPs do not apply to the management account.
# Two policies, not four: an OU accepts at most five attached SCPs, including FullAWSAccess.

data "aws_iam_policy_document" "baseline" {
  statement {
    sid       = "DenyLeavingOrganization"
    effect    = "Deny"
    actions   = ["organizations:LeaveOrganization"]
    resources = ["*"]
  }

  statement {
    sid       = "DenyIamAccessKeys"
    effect    = "Deny"
    actions   = ["iam:CreateAccessKey"]
    resources = ["*"]
  }

  statement {
    sid       = "DenyRootUser"
    effect    = "Deny"
    actions   = ["*"]
    resources = ["*"]

    condition {
      test     = "StringLike"
      variable = "aws:PrincipalArn"
      values   = ["arn:aws:iam::*:root"]
    }
  }
}

# Global services have no region, or only operate from us-east-1, so they are exempt from the
# region check. Review this list against AWS's documented example before adding regions or services.
data "aws_iam_policy_document" "region_restriction" {
  statement {
    sid    = "DenyUnapprovedRegions"
    effect = "Deny"
    not_actions = [
      "account:*",
      "budgets:*",
      "ce:*",
      "cloudfront:*",
      "cur:*",
      "iam:*",
      "organizations:*",
      "pricing:*",
      "route53:*",
      "route53domains:*",
      "shield:*",
      "sts:*",
      "support:*",
      "trustedadvisor:*",
      "waf:*",
      "wafv2:*",
    ]
    resources = ["*"]

    condition {
      test     = "StringNotEquals"
      variable = "aws:RequestedRegion"
      values   = var.allowed_regions
    }
  }
}

resource "aws_organizations_policy" "baseline" {
  name        = "loosegrip-baseline"
  description = "Deny leaving the organization, IAM access keys, and root user actions."
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.baseline.json
}

resource "aws_organizations_policy" "region_restriction" {
  name        = "loosegrip-region-restriction"
  description = "Deny requests outside the approved regions."
  type        = "SERVICE_CONTROL_POLICY"
  content     = data.aws_iam_policy_document.region_restriction.json
}

resource "aws_organizations_policy_attachment" "baseline" {
  policy_id = aws_organizations_policy.baseline.id
  target_id = aws_organizations_organizational_unit.loosegrip.id
}

resource "aws_organizations_policy_attachment" "region_restriction" {
  policy_id = aws_organizations_policy.region_restriction.id
  target_id = aws_organizations_organizational_unit.loosegrip.id
}
