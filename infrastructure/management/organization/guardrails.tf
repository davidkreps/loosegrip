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

    # Denies long-term root credentials only. AssumeRoot sessions (root_access.tf) carry
    # aws:AssumedRoot and stay usable, as in AWS's example for this key.
    condition {
      test     = "ArnLike"
      variable = "aws:PrincipalArn"
      values   = ["arn:aws:iam::*:root"]
    }

    condition {
      test     = "Null"
      variable = "aws:AssumedRoot"
      values   = ["true"]
    }
  }
}

# Global services have no region, or are hosted in us-east-1, so they are exempt from the region
# check. Based on AWS's published example (aws-samples/service-control-policy-examples,
# Region-controls/Deny-access-to-AWS-based-on-the-requested-AWS-region.json), minus services this
# organization does not use. acm, kms and config are left out on purpose: they are regional, and
# exempting them would allow them in every region. They work in us-east-1, which is allowed.
# Re-check this list against the upstream example before adding regions or services.
data "aws_iam_policy_document" "region_restriction" {
  statement {
    sid    = "DenyUnapprovedRegions"
    effect = "Deny"
    not_actions = [
      "account:*",
      "aws-portal:*",
      "budgets:*",
      "ce:*",
      "cloudfront:*",
      "cur:*",
      "ec2:DescribeRegions",
      "globalaccelerator:*",
      "health:*",
      "iam:*",
      "organizations:*",
      "pricing:*",
      "route53:*",
      "route53domains:*",
      "s3:GetAccountPublic*",
      "s3:ListAllMyBuckets",
      "s3:PutAccountPublic*",
      "shield:*",
      "sts:*",
      "support:*",
      "trustedadvisor:*",
      "waf:*",
      "waf-regional:*",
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
  description = "Deny leaving the organization, IAM access keys, and long-term root credentials."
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
