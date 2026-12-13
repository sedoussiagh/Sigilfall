#!/usr/bin/env bash
# The 8 heroes (4 classes, 2 styles) against each other with CarefulBot, on all the maps, on several processors.
# Usage: tools/balance/styles.sh <duel|ban|bots|mirror> [matches per pair = 24] [first seed = 1] [heroes = all] [output] [levels = master:master]
# levels (duel and mirror): pairs of apprentice, duelist, master, like "master:master,apprentice:master", or "all"
# About 7 s per match and per processor. Then: node tools/balance/report.mjs <output>
# GODOT = path to the Godot console executable (default: godot), WORKERS = processes (default 7)
set -uo pipefail
cd "$(dirname "$0")/../.."
mode="$1"; matches="${2:-24}"; seed="${3:-1}"; heroes="${4:-all}"; out="${5:-game/build/balance-$mode.jsonl}"; levels="${6:-master:master}"
workers="${WORKERS:-7}"
parts="$(dirname "$out")/.parts-$(basename "$out")"
rm -rf "$parts"; mkdir -p "$parts"
abs="$(cd "$parts" && (pwd -W 2>/dev/null || pwd))"
"${GODOT:-godot}" --headless --path game --import >/dev/null 2>&1
for ((i = 0; i < workers; i++)); do
  "${GODOT:-godot}" --headless --path game -s ai/style_sim.gd -- "$abs/$i.jsonl" "$matches" "$seed" "$i" "$workers" "$mode" "$heroes" "$levels" 2>&1 \
    | grep -E "ERROR" &
done
wait
cat "$parts"/*.jsonl > "$out"; rm -rf "$parts"
wc -l "$out"
