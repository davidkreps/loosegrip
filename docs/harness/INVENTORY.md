# Harness inventory

Everything that shapes how agents (and humans) work in this repo. Review periodically; propose removals first.

| Item | Kind | Purpose | Owner | Last reviewed |
|------|------|---------|-------|---------------|
| `CLAUDE.md` | instructions | Project rules and role, loaded every session | ours | 2026-12-06 |
| `.claude/settings.json` | settings | Deny rules for secret paths and destructive commands; registers the hook | ours | 2026-12-06 |
| `.claude/hooks/block-secrets.sh` | hook (PreToolUse Write\|Edit) | Blocks writes containing secret or AWS account-ID patterns (ADR-0004) | ours | 2026-12-06 |
| `.githooks/pre-commit` | git hook | Blocks commits with secrets via gitleaks | ours | 2026-12-06 |
| `.gitleaks.toml` | config | Shared gitleaks rules for local and CI scans | ours | 2026-12-06 |
| `.github/workflows/ci.yml` | CI | Terraform checks, workflow audit (zizmor), secret scan | ours (uses third-party actions, SHA-pinned) | 2026-12-06 |
| `.github/dependabot.yml` | CI | Keeps action pins current | ours | 2026-12-06 |
| `main` ruleset and repo settings | GitHub config (as code, `infrastructure/github/loosegrip`) | Requires PR and the `ci` check, squash-only, linear history; secret scanning and push protection; SHA-pinned, allowlisted actions | ours | 2026-12-06 |

No skills, subagents, or MCP servers are defined in this repo yet. Third-party tools in use: gitleaks (binary, checksum-verified), zizmor, tflint, and the pinned actions listed in `ci.yml`.
