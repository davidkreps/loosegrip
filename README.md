# loosegrip

Source for [loosegrip.com](https://loosegrip.com): a personal homepage that will become a jumping-off point for other personal projects.

This project is built in the open. Infrastructure, decisions, and process are all in this repository so the reasoning is as visible as the result.

## Repository layout

```
.
├── .claude/                  # Agent settings (deny rules) and hooks
├── .githooks/                # Local pre-commit secret scan
├── .github/                  # CI workflow and Dependabot
├── docs/
│   ├── adr/                  # Architecture Decision Records (start at docs/adr/README.md)
│   └── harness/              # Inventory of agent tooling and its review dates
└── infrastructure/
    ├── github/
    │   └── loosegrip/        # This repository's settings and `main` ruleset
    ├── loosegrip-shared-services/
    │   └── state-backend/    # S3 bucket for Terraform remote state
    └── management/
        └── organization/     # AWS Organizations: the `loosegrip` OU (and, later, its children)
```

Infrastructure is grouped by the AWS account that owns it (`management/`, later e.g. `prod/`), then by stack. Each stack is an independent Terraform root module with its own state.

## Decisions

All significant decisions are recorded as ADRs in [`docs/adr/`](docs/adr/README.md).

## Getting started

Prerequisites: Terraform >= 1.10, ideally the version in `.terraform-version` that CI uses, and the AWS CLI configured for IAM Identity Center (SSO). Do not use long-lived IAM user access keys.

First-time AWS setup (Identity Center and the SSO profile) is in [`docs/runbooks/aws-bootstrap.md`](docs/runbooks/aws-bootstrap.md). Then:

```sh
aws sso login --profile loosegrip-management
export AWS_PROFILE=loosegrip-management
```

Enable the local secret-scan hook once per clone (requires `gitleaks`; see [ADR-0004](docs/adr/0004-secret-and-leak-prevention-for-a-public-repo.md)):

```sh
brew install gitleaks
git config core.hooksPath .githooks
```

Then follow, in order:

1. [`infrastructure/management/organization/README.md`](infrastructure/management/organization/README.md) (local state; creates the member accounts)
2. [`infrastructure/loosegrip-shared-services/state-backend/README.md`](infrastructure/loosegrip-shared-services/state-backend/README.md) (in the shared-services account)
3. Migrate every stack's state into the bucket, as each stack's README describes ([ADR-0005](docs/adr/0005-aws-account-structure-billing-and-bootstrap.md), bootstrap order)

## Security

Please report vulnerabilities privately; see [SECURITY.md](SECURITY.md).
