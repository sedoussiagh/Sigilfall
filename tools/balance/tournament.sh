#!/usr/bin/env bash
# Every hero and style against every other, at the 3 levels of the computer, then a report page to balance the game.
# Usage: tools/balance/tournament.sh [options]
#   -n <matches>   per duel and per pair of levels (default 6: both sides on the 3 maps; use a multiple of 6)
#   -l <levels>    "all" (default: each level against itself and the others), "same" (the 3 levels against themselves),
#                  or pairs like "master:master,apprentice:master"
#   -h <heroes>    only the duels of these heroes, like "pyra,kael:breaker" (default: all)
#   -s <seed>      first seed (default 1)
#   -t <changes>   measure other numbers first, without changing the game (see try.sh), like tools/balance/proposal.json
#   -o <name>      name of the files in game/build/balance/ (default: tournament)
#   -m             also each hero against itself, to compare the levels without the gaps between heroes
# Result: game/build/balance/<name>.html (the report) and <name>.jsonl (the matches).
# About 6 s per match and per processor; 6 matches and all levels: about 40 minutes on 7 processors. WORKERS = processes.
# GODOT = path to the Godot console executable.
set -euo pipefail
cd "$(dirname "$0")/../.."
matches=6; levels=all; heroes=all; seed=1; changes=""; name=tournament; mirror=0
while getopts "n:l:h:s:t:o:m" option; do
  case "$option" in
    n) matches="$OPTARG" ;; l) levels="$OPTARG" ;; h) heroes="$OPTARG" ;; s) seed="$OPTARG" ;;
    t) changes="$OPTARG" ;; o) name="$OPTARG" ;; m) mirror=1 ;; *) sed -n 2,15p "$0"; exit 1 ;;
  esac
done
[ "$levels" = same ] && levels="apprentice:apprentice,duelist:duelist,master:master"
command -v "${GODOT:-godot}" >/dev/null 2>&1 || { echo "Godot not found: set GODOT to the Godot console executable."; exit 2; }
mkdir -p game/build/balance; touch game/build/.gdignore
out="game/build/balance/$name.jsonl"; page="game/build/balance/$name.html"

# Duels: every pair of heroes once, or only those with the heroes given. Pairs of levels: both ways when they differ.
count=$(node -e '
  const fs = require("fs"), [heroes, levels] = process.argv.slice(1);
  const keys = fs.readdirSync("game/data/classes").flatMap((f) => { const c = JSON.parse(fs.readFileSync("game/data/classes/" + f));
    return [c.id, ...(c.styles ?? []).slice(1).map((s) => c.id + ":" + s)]; });
  const only = heroes === "all" ? [] : heroes.split(",");
  let duels = 0;
  keys.forEach((a, i) => keys.slice(i + 1).forEach((b) => { if (!only.length || only.includes(a) || only.includes(b)) duels++; }));
  const pairs = levels === "all" ? 9 : levels.split(",").reduce((t, p) => t + (p.split(":")[0] === p.split(":").pop() ? 1 : 2), 0);
  console.log(duels * pairs);' "$heroes" "$levels" 2>/dev/null || echo "?")
total=$([ "$count" = "?" ] && echo "?" || echo $((count * matches)))
minutes=$([ "$total" = "?" ] && echo "?" || echo $(((total * 6) / (60 * ${WORKERS:-7}) + 1)))
echo "Tournament: $total matches ($matches per duel and pair of levels), levels $levels, heroes $heroes. About $minutes min."
start=$(date +%s)
if [ -n "$changes" ]; then
  echo "With the numbers of $changes (the game doesn't change)."
  tools/balance/try.sh "$changes" "$out" "$heroes" "$matches" "$seed" "$levels" >/dev/null
else
  tools/balance/styles.sh duel "$matches" "$seed" "$heroes" "$out" "$levels" >/dev/null
fi
if [ "$mirror" = 1 ] && [ -z "$changes" ]; then
  tools/balance/styles.sh mirror "$matches" "$seed" "$heroes" "$out.mirror" "$levels" >/dev/null
  cat "$out.mirror" >> "$out"; rm -f "$out.mirror"
fi
echo "Played $(wc -l < "$out") matches in $(( ($(date +%s) - start) / 60 )) min."
# The duels out of 40-60% here; everything in the page, and the console tables in <name>.txt.
node tools/balance/report.mjs --html "$page" "$out" > "game/build/balance/$name.txt"
awk 'NF == 0 { exit } /^Report:/ { next } { print }' "game/build/balance/$name.txt"
echo "Report: $(cd "$(dirname "$page")" && (pwd -W 2>/dev/null || pwd))/$name.html"
[ "${OPEN:-1}" = 1 ] && command -v explorer.exe >/dev/null && explorer.exe "$(cygpath -w "$page")" || true
