#!/usr/bin/env bash
# PreToolUse hook (Write|Edit): block writes whose new content looks like a
# secret, an AWS account identifier, or an email address. Reads the hook JSON on stdin; exit 2
# blocks and feeds stderr back to Claude. See ADR-0004.
set -euo pipefail

input=$(cat)
text=$(jq -r '[.tool_input.content, .tool_input.new_string] | map(select(. != null)) | join("\n")' <<<"$input")
[ -z "$text" ] && exit 0

patterns=(
  'AKIA[0-9A-Z]{16}'
  'ASIA[0-9A-Z]{16}'
  '-----BEGIN [A-Z ]*PRIVATE KEY-----'
  'gh[pousr]_[A-Za-z0-9]{30,}'
  'github_pat_[A-Za-z0-9_]{30,}'
  'xox[abprs]-[A-Za-z0-9-]{10,}'
  # Any standalone 12-digit number: an AWS account ID alone, in an ARN, or in a
  # name such as a state bucket. Mirrors the aws-account-id rule in .gitleaks.toml,
  # whose comment explains how a human allows a legitimate 12-digit number.
  # This hook has no exceptions, so an agent cannot exempt itself.
  '(^|[^0-9A-Za-z])[0-9]{12}([^0-9A-Za-z]|$)'
  'aws_secret_access_key[[:space:]]*[:=]'
)

for p in "${patterns[@]}"; do
  if grep -qiE -- "$p" <<<"$text"; then
    echo "Blocked: content matches a secret/account-ID pattern ($p). This repo is public (ADR-0004). Use a variable, SSO config, or an untracked file instead. If this is a legitimate 12-digit number that is not an account ID, stop and ask the human; see the aws-account-id rule in .gitleaks.toml." >&2
    exit 2
  fi
done

# Email addresses are personal data (ADR-0004). Mirrors the email-address rule
# in .gitleaks.toml: only no-reply and reserved example addresses pass.
allowed_emails='^[^@]+@users\.noreply\.github\.com$|^noreply@(github|anthropic)\.com$|@example\.(com|org|net)$'
emails=$(grep -oE '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)*\.[A-Za-z]{2,}' <<<"$text" || true)
if [ -n "$emails" ] && grep -viqE "$allowed_emails" <<<"$emails"; then
  echo "Blocked: content contains an email address. This repo is public and email addresses are personal data (ADR-0004). Use a no-reply or example.com address, or stop and ask the human; see the email-address rule in .gitleaks.toml." >&2
  exit 2
fi
