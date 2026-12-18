# 0004. Layered secret and leak prevention for a public repository

- Status: accepted
- Date: 2026-12-06

## Context and problem statement

The repository is being made public (see [ADR-0003](0003-ci-and-repository-settings-as-code.md)). Once public, anything ever committed should be assumed compromised, and deleting it later does not recall forks or scrapers. Two actors can leak: David, and AI agents that read local credentials, write config, and run commands. We want leaks to be structurally hard, with each layer assuming the one before it failed.

What counts as sensitive here: credentials and keys; Terraform state and `backend.hcl`; AWS account IDs and ARNs containing them (not secret per AWS, but they aid targeting); personal data.

## Decision drivers

- Deterministic enforcement over prose rules (CLAUDE.md).
- Defense in depth: a skipped local hook must not be the last line.
- Low cost, few third-party dependencies (supply-chain posture, ADR-0003).
- Works for humans and agents.

## Considered options

1. Rely on GitHub secret scanning and push protection alone.
2. Layered: agent permissions and hook, local pre-commit, CI history scan, GitHub secret scanning.
3. Add a heavier platform (e.g. a hosted secrets-scanning service).

## Decision outcome

Chosen option: 2, with gitleaks as the single scanner so rules are written once.

1. **Agent layer** (`.claude/settings.json`): deny rules for reading `.env*`, keys, state, `backend.hcl`, `*.tfvars`, `~/.aws`, `~/.ssh`, `~/.config/gh`, and for destructive or outward commands (`git push --force`, `terraform apply/destroy`, `gh repo edit/delete`). A `PreToolUse` hook on `Write|Edit` blocks content that matches secret, account-ID or email patterns (`onFailure: "block"`).
2. **Local git layer** (`.githooks/pre-commit`, enabled with `git config core.hooksPath .githooks`): `gitleaks git --staged`, plus a check that the author and committer emails are no-reply addresses; refuses to commit if gitleaks is not installed.
3. **CI layer** (required `ci` check): `gitleaks` over full history and tree on every PR and push, pinned and checksum-verified, and the no-reply email check over the new commits. This is the authoritative gate because local layers can be bypassed.
4. **GitHub layer** (in the ruleset stack): secret scanning, push protection, private vulnerability reporting, and restricted fork-PR workflow approval.
5. **Project rules** in `.gitleaks.toml`: default rules plus AWS account-ID and email-address rules. Only GitHub and Anthropic no-reply addresses and the reserved example domains are allowed. Account IDs and other identifiers live in SSO config and untracked files.
6. **Order of operations:** these layers merge and are verified before the repository's visibility changes.

### Consequences

- Good, because one leak must beat four independent layers, and CI cannot be skipped by a local bypass.
- Good, because the same rule file drives local and CI scanning.
- Bad, because Bash deny rules and Read denies are best-effort, not a sandbox (verified in the Claude Code docs: they match command forms Claude usually writes). OS-level sandbox `denyRead` is stronger and is a follow-up once its side effects on the workflow are understood.
- Bad, because the hook's regexes can miss novel secret formats or false-positive. CI and gitleaks are the backstop; tune on evidence.
- Bad, because the pre-commit hook needs a one-time per-clone setup and a local gitleaks install.
- Neutral: the denies stop agents applying Terraform, so applies are run by David (consistent with CLAUDE.md authority boundaries).

### Amendment 2026-12-18: email addresses

An audit found a personal email in one place: the author field of the 2021 root commit, made in the GitHub web UI. No file content contained one, and no layer checked for emails or for commit metadata. Two checks were added:

- An `email-address` gitleaks rule, mirrored in the agent hook, for file content.
- `scripts/check-commit-emails.sh` for author and committer emails, which gitleaks does not scan. It runs in the pre-commit hook and in CI over the commits a PR or push adds. It never prints the offending address, because CI logs are public.

The root commit is left as it is. Rewriting it would change every commit hash, needs a force-push that the `main` ruleset forbids, and would not remove it from GitHub, which keeps the old commits reachable through pull request refs. The address has been public since 2021. Keeping "Block command line pushes that expose my email" on in GitHub account settings is the account-side layer; it is a personal setting, not in this repo.

## Pros and cons of the options

### 1. GitHub scanning only

- Good, because zero maintenance.
- Bad, because it reacts after content exists in a commit or push, covers fewer patterns, and offers nothing for AWS account IDs.

### 2. Layered

- Good, because independent layers, mostly free.
- Bad, because more files to maintain (tracked in `docs/harness/INVENTORY.md`).

### 3. Hosted platform

- Good, because richer detection.
- Bad, because cost, another vendor with repo access, and no concrete need.

## More information

Verified 2026-12-06 against code.claude.com docs (permissions, hooks, sandboxing): deny rule syntax and path anchors (`**/`, `~/`, `//abs`, and `/path` is project-relative), deny-before-ask-before-allow evaluation, hook `onFailure`, exit code 2 blocking, and that a PreToolUse hook cannot override a deny rule. gitleaks v8.30.1 release checksum verified locally.

Unverified: the effect of enabling the Claude Code sandbox for this workflow. Revisit if a leak occurs (add a rule and a test), when child projects inherit this setup (open item 1), or if scanning noise becomes costly.
