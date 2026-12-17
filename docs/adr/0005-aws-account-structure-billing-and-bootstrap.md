# 0005. AWS account structure, billing isolation, and bootstrap order

- Status: accepted
- Date: 2026-12-06

## Context and problem statement

Nothing is applied in AWS yet. An AWS Organization exists with only its management account, which is also the root account. [ADR-0001](0001-aws-organizational-unit-for-loosegrip.md) chose a dedicated `loosegrip` OU. [ADR-0002](0002-terraform-and-remote-state.md) chose S3 remote state but put the state bucket in the management account and said to revisit once a shared account exists.

loosegrip.com is the near-term project, but other unrelated projects will follow. Each should be isolated from the others and from the management account, with its own cost visibility (FinOps). Early stages should cost close to nothing. Because nothing is applied, the structure can be settled before creating anything. This matters because **AWS accounts are effectively permanent**: removing one from Terraform does not close it, and closures are quota-limited (a `CLOSE_ACCOUNT_QUOTA_EXCEEDED` error is documented). The 12-digit account ID is the permanent identifier; the account name is a display label that can be changed (see Naming).

## Decision drivers

- Blast-radius and billing isolation per project and environment.
- Keep the management account nearly empty (only the organization, billing, SCPs, and identity).
- No long-lived credentials; humans use SSO, CI uses OIDC.
- Near-zero cost while getting started; add complexity only for a concrete need.
- Make the bootstrap order explicit, since state needs a home before it can be remote.

## Considered options

1. **AWS Organizations managed by Terraform**, with a shared infrastructure account and one account per project environment.
2. **AWS Control Tower** (landing zone, optionally Account Factory for Terraform).
3. Workloads in the management account, or a single shared workload account for everything.

## Decision outcome

Chosen option: 1.

### Layout

```
root (management account: org, billing, SCPs, Identity Center only)
└── OU loosegrip                       (ADR-0001)
    ├── OU infrastructure
    │   └── account loosegrip-shared-services    Terraform state, GitHub OIDC provider, CI roles
    └── OU <project>                   one OU per project, created when the project starts
        └── account <project>-prod     add -nonprod only when a concrete need exists
```

The first project is the homepage, `loosegrip-web-prod`. The management account has been renamed `loosegrip-management` (manual step in the bootstrap runbook).

### Naming

Account names follow AWS's `<purpose>-<env>` pattern (for example `log-archive-prod`, `network-prod`), in lowercase kebab-case, at most 50 characters:

- Name by purpose and environment. Do not encode attributes that change (team, owner, region, cost center); use tags and OUs for those.
- Names appear flat in billing reports and the SSO account picker, so each must be self-explanatory without its OU path.
- Umbrella-level accounts carry the `loosegrip-` prefix (`loosegrip-shared-services`, `loosegrip-web-prod`). Child-project accounts are `<project>-prod` with no prefix, since their OU already shows ownership.
- `shared-services` is AWS's term for the account in the Infrastructure OU that holds shared tooling.

Names can be changed through the Account Management `PutAccountName` API (management or delegated admin account; all features and trusted access for Account Management required). The Terraform provider treats `name` on `aws_organizations_account` as `ForceNew` in the versions checked, so a rename there would plan to replace the account. Account resources therefore set `lifecycle { ignore_changes = [name] }` and are renamed through the API.

### Billing and FinOps

- Consolidated billing at the organization; one account per project environment gives per-project cost with no tagging dependency. The `Project` tag (already set by provider `default_tags`) is activated as a cost-allocation tag for finer cuts.
- A monthly **organization budget with a USD 10 ceiling** (a variable; the goal is to spend less than this, not at least this) with email alerts at 50% and 100% actual and 100% forecasted. Plain budgets only: they are free, and action-enabled budgets beyond the first two cost USD 0.10 per day each. Per-account budgets are added as accounts appear.
- Do not poll the Cost Explorer API (USD 0.01 per request). Use the console or a scheduled export.
- Do not rely on Free Tier credits for member accounts.

### Identity and access

- IAM Identity Center with an **organization instance** in the management account. No IAM users and no access keys, human or machine. Permission sets grant least privilege per account.
- GitHub Actions authenticates through an OIDC provider in `loosegrip-shared-services`, with roles whose trust policy pins this repository and ref (extends ADR-0003). CI plan roles are read-only; applies stay human-run.
- The management account's root user has MFA and no access keys. Member accounts have no root credentials at all: centralized root access management (IAM `RootCredentialsManagement` and `RootSessions`) removes them and blocks recovery, and privileged root tasks run as short `AssumeRoot` sessions from the management account (amended 2026-12-17).

### Guardrails (initial, attached to the `loosegrip` OU)

A few SCPs, each reviewed for lockout risk: deny leaving the organization, deny creating IAM user access keys, deny use of unused regions, and deny use of long-term root credentials in member accounts (`AssumeRoot` sessions stay allowed). SCPs do not apply to the management account, which is another reason to keep workloads out of it.

### Account emails

Each account needs a unique root email. Use `+` aliases of one address, kept **out of the repository** in an untracked variable file (`*.auto.tfvars` is git-ignored). The budget alert address is handled the same way.

### Bootstrap order

1. **Manual, documented, one-time** (cannot be Terraform before an org exists with identity): enable IAM Identity Center and create the human user and permission set; set root MFA and remove root access keys; enable cost-allocation tags. Each is recorded in [`docs/runbooks/aws-bootstrap.md`](../runbooks/aws-bootstrap.md) with a plan to shrink it. The Identity Center region is chosen once (it cannot be changed without deleting the instance): `us-east-1`.
2. `management/organization` (local state): sub-OUs, accounts, SCPs, budget. Accounts are created with `close_on_deletion = false` and `prevent_destroy`.
3. `loosegrip-shared-services/state-backend` (local state, via SSO): the S3 state bucket, replacing the management-account location in ADR-0002.
4. Migrate every stack's state (`management/organization`, the state backend, and `github/loosegrip`) into the bucket with `terraform init -migrate-state`, then delete local state.
5. Add the GitHub OIDC provider and read-only plan role, then plan-on-PR and a scheduled drift check.

### Consequences

- Good, because isolation, billing, and blast radius are per project, and the management account holds almost nothing.
- Good, because state moves out of the management account before it is ever created there.
- Good, because everything is free or near-free: Organizations, accounts, IAM, Identity Center, and plain budgets cost nothing, and the state bucket costs cents.
- Bad, because accounts are hard to remove. Names can be corrected through the API, but only if Terraform ignores `name` changes, otherwise a rename replaces the account.
- Bad, because steps 3 and 4 involve temporary local state and a migration, and step 1 is manual. Both are documented and time-boxed.
- Bad, because Terraform plus our own SCPs is more hands-on than Control Tower. Accepted deliberately; see below.
- Neutral: this partly supersedes ADR-0002's state location, to be recorded as an ADR-0002 status note when this ADR is accepted.

## Pros and cons of the options

### 1. Organizations with Terraform

- Good, because full control, no extra services, no baseline charges, easy to reason about for a small estate.
- Bad, because guardrails, logging, and account baselines are ours to build and maintain.

### 2. Control Tower

- Good, because it provides a landing zone, guardrails, and an account vending flow out of the box. Control Tower itself has no charge, but it enables services such as AWS Config, CloudTrail, and Service Catalog that do, so costs are not zero.
- Bad, because it is heavier than needed for one maintainer, imposes its own structure and home region, and is harder to unwind. Revisit if the number of projects or accounts grows substantially.

### 3. Single or management-account workloads

- Good, because the cheapest in effort.
- Bad, because no isolation or per-project billing, SCPs cannot protect the management account, and it contradicts ADR-0001's drivers.

## More information

Checked 2026-12-06 against AWS and provider docs (search of official sources, not a full read):
[Organizations pricing](https://docs.aws.amazon.com/organizations/latest/userguide/pricing.html): no additional charge.
[AWS Budgets pricing](https://aws.amazon.com/aws-cost-management/aws-budgets/pricing/) and [Cost Explorer pricing](https://aws.amazon.com/aws-cost-management/aws-cost-explorer/pricing/): figures above.
[IAM Identity Center instances](https://docs.aws.amazon.com/singlesignon/latest/userguide/identity-center-instances.html): organization instance recommended.
[`aws_organizations_account`](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/organizations_account): `close_on_deletion` defaults to false; closure is quota-limited; `name` is `ForceNew` in the versions seen (an in-place-rename request is open, status not confirmed).
[`PutAccountName`](https://docs.aws.amazon.com/accounts/latest/APIReference/API_PutAccountName.html): in-place rename, 1 to 50 characters.
[Organizing your AWS environment](https://docs.aws.amazon.com/whitepapers/latest/organizing-your-aws-environment/organizing-your-aws-environment.html): the `<purpose>-<env>` naming examples.
[AWS Control Tower pricing](https://aws.amazon.com/controltower/pricing/): no charge, but enabled services are billed.

Verified read-only on 2026-12-11: all features enabled with SCPs available, account quota 10, Identity Center enabled as a single-Region organization instance in us-east-1, and the management account already renamed `loosegrip-management`. Not checked in this session: Route 53 and domain pricing, which arrive with the homepage.

Amended 2026-12-17: checked against the [`aws:AssumedRoot` condition key](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_condition-keys.html) docs and AWS's [announcement of centralized root access](https://aws.amazon.com/blogs/aws/centrally-managing-root-access-for-customers-using-aws-organizations/). The management account is on the paid plan: a free-plan account upgrades automatically when it joins an organization ([free plan docs](https://docs.aws.amazon.com/awsaccountbilling/latest/aboutv2/free-tier-plans.html)).

Follow-ups: the automated PR review loop on Bedrock with OIDC (open item 3), and `scripts/status`. Revisit this ADR if a project needs more than prod and nonprod, or if Control Tower becomes attractive.
