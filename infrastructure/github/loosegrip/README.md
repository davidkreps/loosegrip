# github/loosegrip

Repository settings and the `main` branch ruleset for `davidkreps/loosegrip`, as code ([ADR-0003](../../../docs/adr/0003-ci-and-repository-settings-as-code.md), [ADR-0004](../../../docs/adr/0004-secret-and-leak-prevention-for-a-public-repo.md)).

Manages: the repository (adopted via `import`), secret scanning and push protection, Dependabot alerts and security updates, the Actions allowlist with SHA pinning enforced, default workflow permissions, and the `main` ruleset (PR required, squash-only, linear history, no force-push or deletion, `ci` check required from the GitHub Actions app, no bypass actors).

## First apply

**The first apply makes the repository public.** That is deliberate, irreversible in practice, and the last step of the leak-prevention plan. Before you run it, check that the PRs for ADR-0004 are merged and CI is green on `main`.

Applies are run by a human (agents are denied `terraform apply`). Needs a GitHub token with admin on the repository; a short-lived `gh` login is enough.

```sh
export GITHUB_TOKEN=$(gh auth token)
terraform init
terraform plan -out=tfplan      # review: visibility private -> public, ruleset created
terraform apply tfplan
```

State is local (`terraform.tfstate`, git-ignored) until the S3 backend exists; it holds no secrets, only repository and ruleset IDs. When ADR-0002's bucket is applied, add a `backend.tf` as described in `bootstrap/state-backend/README.md` and run `terraform init -migrate-state`.

If the apply errors after the visibility change (for example on secret scanning), re-run `plan` and `apply`; the repository is already public by then.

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
