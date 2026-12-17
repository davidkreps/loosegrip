# github/loosegrip

Repository settings and the `main` branch ruleset for `davidkreps/loosegrip`, as code ([ADR-0003](../../../docs/adr/0003-ci-and-repository-settings-as-code.md), [ADR-0004](../../../docs/adr/0004-secret-and-leak-prevention-for-a-public-repo.md)).

Manages: the repository (adopted via `import`), secret scanning and push protection, Dependabot alerts and security updates, the Actions allowlist with SHA pinning enforced, default workflow permissions, and the `main` ruleset (PR required, squash-only, linear history, no force-push or deletion, `ci` check required from the GitHub Actions app, no bypass actors).

## First apply

**The first apply makes the repository public.** That is deliberate, irreversible in practice, and the last step of the leak-prevention plan. Before you run it, check that the PRs for ADR-0004 are merged and CI is green on `main`.

Applies are run by a human (agents are denied `terraform apply`). Needs a GitHub token with admin on the repository; see "Token" below.

Secret scanning cannot be enabled while the repository is private (GitHub returns `422 Secret scanning is not available for this repository`), so the first apply is in two passes:

```sh
export GITHUB_TOKEN=$(gh auth token)   # see "Token" below
terraform init

# Pass 1: make the repo public, create the ruleset and the other settings
terraform plan  -var enable_secret_scanning=false -out=tfplan
terraform apply tfplan

# Pass 2: now public, enable secret scanning and push protection
terraform plan  -out=tfplan
terraform apply tfplan
```

Review each plan: pass 1 shows `visibility private -> public`; pass 2 adds only the `security_and_analysis` block. Later applies need no flags.

State is local (`terraform.tfstate`, git-ignored) until the S3 backend exists; it holds no secrets, only repository and ruleset IDs. When the bucket exists, add a `backend.tf` with a partial `backend "s3"` block (key `github/loosegrip/terraform.tfstate`, as in [`loosegrip-shared-services/state-backend`](../../loosegrip-shared-services/state-backend/README.md)) and run `terraform init -backend-config=backend.hcl -migrate-state`. Never commit the bucket name.

If an apply errors partway, re-run `plan` and `apply`; state reflects whatever succeeded.

## Token

The apply needs administration rights on this one repository. A `gh auth login` token works but is **not** short-lived and reaches all your repositories. Prefer a fine-grained personal access token limited to `davidkreps/loosegrip` with Administration (read and write) and Metadata (read), a 1-day expiry, passed only through `GITHUB_TOKEN` for that terminal session and deleted afterwards. Creating it is an unavoidable manual step in the GitHub UI. Exact permission names per endpoint are unverified; a 403 on one resource means a permission is missing.

## Settings with no Terraform resource

These cannot be set through the provider (checked against provider v6.13.0) and only work once the repository is public. Run once, after the apply:

```sh
# Private vulnerability reporting (SECURITY.md relies on this)
gh api -X PUT repos/davidkreps/loosegrip/private-vulnerability-reporting

# Require approval before workflows run for first-time outside contributors
gh api -X PUT repos/davidkreps/loosegrip/actions/permissions/fork-pr-contributor-approval \
  -f approval_policy=first_time_contributors
```

These are unavoidable manual steps. Replace them with Terraform when the provider adds resources for them.

## Notes

- Rulesets on a personal account have no `evaluate` mode (it is organization-only), so enforcement is `active` immediately. ADR-0003 assumed a preview; this is the correction.
- With no bypass actors, a broken `ci` job would block merging. Recovery: an admin edits or disables the ruleset through the API, then fixes CI through a normal PR.
- The `import` block is idempotent; leave it in place.
