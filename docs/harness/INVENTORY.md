# Harness inventory

Everything that shapes how agents (and humans) work in this repo. Review periodically; propose removals first.

| Item | Kind | Purpose | Owner | Last reviewed |
|------|------|---------|-------|---------------|
| `CLAUDE.md` | instructions | Project rules and role, loaded every session | ours | 2026-12-06 |
| `.claude/settings.json` | settings | Deny rules for secret paths and destructive commands; registers the hook | ours | 2026-12-06 |
| `.claude/hooks/block-secrets.sh` | hook (PreToolUse Write\|Edit) | Blocks writes containing secret patterns, any standalone 12-digit number (AWS account ID), or a non-no-reply email address (ADR-0004). Does not see Bash writes | ours | 2026-12-18 |
| `.githooks/pre-commit` | git hook | Blocks commits with secrets via gitleaks, and commits whose author or committer email is not no-reply | ours | 2026-12-18 |
| `.gitleaks.toml` | config | Shared gitleaks rules for local and CI scans; flags any standalone 12-digit number and any non-no-reply email address | ours | 2026-12-18 |
| `scripts/check-commit-emails.sh` | script (pre-commit and CI) | Refuses author or committer emails that are not no-reply; gitleaks does not scan commit metadata | ours | 2026-12-18 |
| `.github/workflows/ci.yml` | CI | Terraform checks, workflow audit (zizmor), secret scan, commit email check | ours (uses third-party actions, SHA-pinned) | 2026-12-18 |
| `.github/dependabot.yml` | CI | Keeps action pins current | ours | 2026-12-06 |
| `main` ruleset and repo settings | GitHub config (as code, `infrastructure/github/loosegrip`) | Requires PR and the `ci` check, squash-only, linear history; secret scanning and push protection; SHA-pinned, allowlisted actions | ours | 2026-12-06 |

No skills, subagents, or MCP servers are defined in this repo yet. Third-party tools in use: gitleaks (binary, checksum-verified), zizmor, tflint, and the pinned actions listed in `ci.yml`.
