#!/usr/bin/env bash
# Creates GitHub issues from docs/16 and 17 (M0 and M2 tasks) and docs/13 (later milestones) and adds them to the project board.
# Usage: tools/github_tasks.sh            preview, changes nothing
#        tools/github_tasks.sh --apply    create what is missing (safe to run again)
# Needs the GitHub CLI, signed in with: gh auth login -s project
set -euo pipefail
cd "$(dirname "$0")/.."
OWNER="${OWNER:-sedoussiagh}"; REPO="${REPO:-$OWNER/Sigilfall}"; PROJECT="${PROJECT:-5}"
DOCS="https://github.com/$REPO/blob/main/docs"
command -v gh >/dev/null || PATH="/c/Program Files/GitHub CLI:$PATH"
# The Claude app hides AppData, where gh keeps its settings: use a visible copy if there is one.
[ -d "$HOME/.config/gh" ] && export GH_CONFIG_DIR="${GH_CONFIG_DIR:-$(cygpath -m "$HOME/.config/gh" 2>/dev/null || echo "$HOME/.config/gh")}"
apply=false; [ "${1:-}" = "--apply" ] && apply=true

# One line per issue: id, milestone label, title, body (tab separated, \n escaped in the body)
list() {
  perl -CSD -Mutf8 -ne '
    if (/^- \[( |x)\] \*\*(M\d-\d+) ([^*]+?)\.?\*\*(.*)/) { flush_task(); ($done,$id,$t,$d)=($1,$2,$3,$4); ($file = $ARGV) =~ s,docs/,,; $d =~ s/^\s+//; $r=$a=""; }
    elsif (/^\s+- Read: (.*)/)   { $r=$1 }
    elsif (/^\s+- Accept: (.*)/) { $a=$1 }
    sub flush_task {
      return unless $id; my $b=$d ? "$d\\n\\n" : "";
      $b.="**Read:** $r\\n\\n" if $r; $b.="**Accept:** $a\\n\\n" if $a;
      $b.="Spec: [tasks]('"$DOCS"'/$file). Build it with `/next-task $id`.";
      print join("\t",$id,substr($id,0,2),"$id $t",$b),"\n" if $done eq " "; $id="";
    }
    END { flush_task() }' docs/16-m0-tasks.md docs/17-m2-tasks.md
  perl -CSD -Mutf8 -F'\|' -ane '
    next unless $F[1] && $F[1] =~ /\*\*(M[1-9]) — ([^*]+)\*\*(.*)/; my ($id,$t,$x)=($1,$2,$3); s/^\s+|\s+$//g for $x,@F[2..4];
    print join("\t",$id,$id,"$id $t".($x?" $x":""),"$F[2]\\n\\n**Gate:** $F[3]\\n\\n**Estimate:** $F[4]\\n\\nSplit into tasks when the previous gate passes. Spec: [roadmap]('"$DOCS"'/13-roadmap.md)."),"\n"' docs/13-roadmap.md
}

if ! $apply; then
  list | cut -f3; echo; echo "$(list | wc -l) issues. Nothing was created; run with --apply to create them in $REPO and project $PROJECT."
  exit 0
fi

command -v gh >/dev/null || { echo "GitHub CLI (gh) not found."; exit 2; }
gh project view "$PROJECT" --owner "$OWNER" >/dev/null || { echo "Can't open the project. Run: gh auth refresh -s project"; exit 2; }
existing="$(gh issue list -R "$REPO" --state all --limit 500 --json title,url --jq '.[] | "\(.title)\t\(.url)"')"
list | cut -f2 | sort -u | while read -r label; do gh label create "$label" -R "$REPO" --color 4FB3E8 --force >/dev/null </dev/null; done
list | while IFS=$'\t' read -r id label title body; do
  url="$(printf '%s\n' "$existing" | awk -F'\t' -v id="$id" 'index($1, id " ") == 1 { print $2; exit }')"
  if [ -z "$url" ]; then
    url="$(printf '%b' "$body" | gh issue create -R "$REPO" --title "$title" --label "$label" --body-file -)"; state=created
  else state=exists; fi
  gh project item-add "$PROJECT" --owner "$OWNER" --url "$url" >/dev/null </dev/null
  echo "$state  $title  $url"
done
