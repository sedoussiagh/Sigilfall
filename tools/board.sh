#!/usr/bin/env bash
# Moves cards on the GitHub project board.
# Usage: tools/board.sh "<status>" <issue number>...   e.g. tools/board.sh "In progress" 5 6
# Statuses: Backlog, Ready, In progress, In review (committed, not pushed), Done (set by GitHub on push).
set -euo pipefail
OWNER="${OWNER:-sedoussiagh}"; PROJECT="${PROJECT:-5}"
command -v gh >/dev/null || PATH="/c/Program Files/GitHub CLI:$PATH"
# The Claude app hides AppData, where gh keeps its settings: use a visible copy if there is one.
[ -d "$HOME/.config/gh" ] && export GH_CONFIG_DIR="${GH_CONFIG_DIR:-$(cygpath -m "$HOME/.config/gh" 2>/dev/null || echo "$HOME/.config/gh")}"
status="$1"; shift
project_id="$(gh project view "$PROJECT" --owner "$OWNER" --format json --jq .id)"
read -r field option < <(gh project field-list "$PROJECT" --owner "$OWNER" --format json \
  --jq ".fields[] | select(.name==\"Status\") | \"\(.id) \(.options[] | select(.name==\"$status\") | .id)\"")
[ -n "${option:-}" ] || { echo "Unknown status: $status"; exit 2; }
items="$(gh project item-list "$PROJECT" --owner "$OWNER" --limit 200 --format json --jq '.items[] | "\(.content.number) \(.id)"')"
for issue in "$@"; do
  item="$(awk -v n="$issue" '$1==n{print $2}' <<<"$items")"
  [ -n "$item" ] || { echo "#$issue is not on the board"; exit 1; }
  gh project item-edit --project-id "$project_id" --id "$item" --field-id "$field" --single-select-option-id "$option" >/dev/null
  echo "#$issue -> $status"
done
