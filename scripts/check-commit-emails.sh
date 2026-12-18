#!/usr/bin/env bash
# Fails if a commit's author or committer email is not a no-reply address.
# Commit metadata is published with a public repo, and gitleaks scans file
# content, not commit headers, so this is checked separately (ADR-0004).
#
#   check-commit-emails.sh               the identity the next commit will use
#   check-commit-emails.sh <rev-range>   every commit in a range, e.g. base..head
#
# Fix a refusal with your GitHub no-reply address, from
# https://github.com/settings/emails:
#   git config user.email "<id>+<login>@users.noreply.github.com"
# Offending addresses are never printed, because CI logs are public.
set -euo pipefail

allowed='^[^@]+@users\.noreply\.github\.com$|^noreply@github\.com$|^noreply@anthropic\.com$'

if [ $# -eq 0 ]; then
  entries=$(for who in GIT_AUTHOR_IDENT GIT_COMMITTER_IDENT; do
    printf '%s %s\n' "$who" "$(git var "$who" | sed -E 's/.*<([^>]*)>.*/\1/')"
  done)
else
  entries=$(git log --format='%h-author %ae%n%h-committer %ce' "$1")
fi

bad=""
while read -r id email; do
  [ -z "$id" ] && continue
  grep -qE "$allowed" <<<"$email" || bad+="  $id"$'\n'
done <<<"$entries"

if [ -n "$bad" ]; then
  echo "Refused: these identities use an email that is not a no-reply address (ADR-0004):" >&2
  printf '%s' "$bad" >&2
  echo "Use your GitHub no-reply address; see the header of scripts/check-commit-emails.sh." >&2
  exit 1
fi
