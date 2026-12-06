# 0003. CI with GitHub Actions and repository settings as code

- Status: accepted
- Date: 2026-12-06

## Context and problem statement

`main` currently has no protection and nothing checks pull requests. CLAUDE.md requires that repo settings and policy be defined in the repo (principle 1), that changes arrive by reviewed pull request (principle 4), and that rules which must always hold be enforced deterministically. This is public-repo-with-zero-secrets territory, so CI itself is part of the attack surface (compromised third-party actions, over-broad tokens).

We need to decide: (a) where CI runs and what it checks, (b) how branch rules and repository settings are defined, and (c) how CI authenticates to AWS.

## Decision drivers

- Settings and branch rules reviewable in git, not clicked in a console.
- No long-lived credentials anywhere; least-privilege, short-lived tokens.
- Resistant to supply-chain attacks via third-party actions.
- Few moving parts and no cost; this is a personal project with one maintainer.
- Reusable by child projects (open item 1) with minimal change.

## Considered options

1. Terraform (`integrations/github` provider) managing the repository and a branch **ruleset**; GitHub Actions for CI.
2. Terraform managing classic **branch protection rules** instead of rulesets.
3. A settings-sync app (e.g. Probot Settings, `.github/settings.yml`) plus GitHub Actions.
4. Configure in the GitHub UI and document it.

## Decision outcome

Chosen option: 1, Terraform-managed repository settings and rulesets, with GitHub Actions for CI.

- **Rulesets, not classic branch protection.** Rulesets layer, can be previewed in `evaluate` mode before enforcement, and are GitHub's current direction. Classic rules remain supported but offer no advantage here.
- **Initial ruleset on the default branch:** require a pull request (0 required approvals, since a solo maintainer cannot approve their own PR; revisit when there is a second reviewer or an automated review gate), require the CI status checks, require linear history, block force pushes and deletions, require branches to be up to date. The bypass list is empty; a needed exception is made by changing the ruleset through a reviewed PR.
- **Repo settings in code:** squash-merge only, delete branches on merge, disable wikis/projects, enable secret scanning with push protection and Dependabot security updates where the plan allows.
- **Stack location:** `infrastructure/github/loosegrip/`, its own root module and state key, using the same S3 backend as ADR-0002. Applies are run by David locally (a human, with confirmation per CLAUDE.md), using a short-lived `gh` token with admin scope on this repo only. CI never applies.
- **CI (GitHub Actions)**, running on pull requests and pushes to `main`:
  - Terraform: `fmt -check`, `validate`, `tflint`, and a security scan (Trivy config or Checkov).
  - Repo hygiene: secret scanning of the diff (gitleaks), markdown and link checks, and an ADR-index check.
  - Workflow linting (actionlint, zizmor) since workflows are code too.
  - A read-only `terraform plan` on PRs, added once the AWS OIDC role below exists.
- **Workflow hardening:** every third-party action pinned to a full 40-character commit SHA with a version comment; Dependabot (or Renovate) keeps pins current; `permissions: {}` at workflow level with per-job grants; `persist-credentials: false` on checkout; no `pull_request_target` with untrusted code; repo setting to restrict allowed actions.
- **AWS authentication from CI:** GitHub OIDC federation to a dedicated, read-only plan role whose trust policy pins `sub` to this repository and ref/environment. Defined in Terraform in a later change. No stored AWS keys.

### Consequences

- Good, because rules and settings are reviewed, versioned and reproducible, satisfying principle 1.
- Good, because SHA-pinned actions and least-privilege tokens limit CI supply-chain exposure.
- Good, because this is free for a public repo and reusable by child projects as a module or template.
- Bad, because the first apply is a manual bootstrap (the ruleset cannot protect itself until it exists) and depends on the ADR-0002 state backend being applied. If it is not yet applied, the first apply could use local state, as ADR-0002 does.
- Bad, because with zero required approvals the PR requirement is process, not review. The mitigation is the required status checks, and the automated review loop is deferred to a follow-up ADR.
- Bad, because SHA pinning adds update churn, handled by Dependabot.
- Neutral: the GitHub Terraform provider has had breaking changes between major versions; pin it with a pessimistic constraint and commit the lock file.

## Pros and cons of the options

### 1. Terraform with rulesets

- Good, because one tool and one state model for AWS and GitHub; diffs show up in `plan`.
- Bad, because needs an admin credential at apply time and a bootstrap step.

### 2. Terraform with classic branch protection

- Good, because mature and widely documented.
- Bad, because a single rule per branch, no evaluate mode, and the older mechanism.

### 3. Settings-sync app

- Good, because simple YAML and no state.
- Bad, because it adds a third-party app with write access to repo settings, which conflicts with our supply-chain posture, and it covers fewer settings.

### 4. UI configuration

- Good, because zero effort.
- Bad, because it violates principle 1 and cannot be reviewed or reproduced.

## More information

Verified against current docs on 2026-12-06 (web search of official sources, not a full read):

- [About rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets): rulesets layer and support an evaluate mode.
- [`github_repository_ruleset`](https://registry.terraform.io/providers/integrations/github/latest/docs/resources/repository_ruleset): resource exists; latest provider reported as 6.13.0.
- [Configuring OIDC in AWS](https://docs.github.com/en/actions/how-tos/secure-your-work/security-harden-deployments/oidc-in-aws): `id-token: write` and trust-policy `sub` conditions.

Unverified: which secret-scanning and push-protection features are available on this account's plan for a public repo, and the exact ruleset rule names in the current provider version. Confirm when writing the Terraform.

Follow-ups, each its own ADR if non-trivial: the automated review loop (open item 3), the OIDC plan role, and how child projects inherit this stack (open item 1). Revisit if a second maintainer joins (require approvals) or if apply moves into CI.
