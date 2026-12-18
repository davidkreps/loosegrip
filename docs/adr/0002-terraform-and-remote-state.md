# 0002. Terraform with S3 remote state for infrastructure as code

- Status: accepted
- Date: 2026-10-01

## Context and problem statement

All infrastructure should be defined as code, reviewable in pull requests, and reproducible. We need to choose an IaC tool and decide where its state lives. The first stack (the OU, [ADR-0001](0001-aws-organizational-unit-for-loosegrip.md)) must be applied in the management account, so the state location is also a bootstrapping question.

## Decision drivers

- Widely used, well-documented tooling with strong AWS support.
- State that is durable, versioned, encrypted, and not stored on a laptop or in git.
- Minimal moving parts and cost.
- State locking to prevent concurrent applies.

## Considered options

- Terraform (HashiCorp) with an S3 backend
- OpenTofu with an S3 backend
- AWS CDK / CloudFormation
- Terraform with HCP Terraform (hosted state)

## Decision outcome

Chosen option: Terraform (>= 1.10) with an S3 backend using native S3 locking (`use_lockfile = true`, no DynamoDB table).

- Layout: `infrastructure/<account>/<stack>/`; each stack is its own root module with its own state key. The AWS provider is pinned with a pessimistic constraint and `.terraform.lock.hcl` is committed.
- State bucket: created by `infrastructure/loosegrip-shared-services/state-backend`, formerly `infrastructure/bootstrap/state-backend` (location superseded: [ADR-0005](0005-aws-account-structure-billing-and-bootstrap.md) places it in the shared-services account, not the management account), with versioning, default encryption, all public access blocked, TLS-only access, and `prevent_destroy`. That stack starts on local state and then migrates into the bucket it created. This is a one-time manual bootstrap.
- Backend configuration is passed as a partial config (`-backend-config=backend.hcl`) so bucket names and account IDs are not hard-coded into modules.
- Authentication uses IAM Identity Center (SSO) sessions; no long-lived access keys.

### Consequences

- Good, because there is no extra service to run or pay for beyond a small S3 bucket.
- Good, because versioning gives state recovery, and native locking removes the DynamoDB dependency.
- Bad, because the state bucket initially lives in the management account, which we otherwise want to keep nearly empty. Once a dedicated shared-services or infrastructure account exists, state for member accounts should live there, and the organization stack's state can move with a `terraform init -migrate-state`. Revisit then (new ADR).
- Bad, because the bootstrap step is manual and its first apply uses local state.
- Neutral: Terraform's BSL license is a consideration; OpenTofu is a near drop-in alternative if that becomes a concern.

## More information

- Planned follow-ups: CI (fmt, validate, tflint, security scanning, plan on PR), OIDC-based GitHub Actions role instead of human credentials for applies, and branch protection.
