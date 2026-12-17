# Centralized root access (ADR-0005, Identity and access). Member accounts have no root
# credentials and cannot recover them; privileged root tasks run as short AssumeRoot sessions
# from the management account. Requires IAM trusted access on the organization (main.tf).
resource "aws_iam_organizations_features" "this" {
  enabled_features = [
    "RootCredentialsManagement",
    "RootSessions",
  ]

  depends_on = [aws_organizations_organization.this]
}
