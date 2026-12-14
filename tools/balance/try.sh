#!/usr/bin/env bash
# Measures other numbers in a copy of the game; the game itself doesn't change.
# Usage: tools/balance/try.sh <changes.json> <output.jsonl> [heroes = all] [matches per pair = 24] [first seed = 1] [levels = master:master]
# changes.json: {"pyra.fireball.0.amount": [28, 36], "nyra.recall.not_after": null, "kael.hp": 310, "nyra.basic.targeting.range": [1, 3]}
#   hero.key, or hero.spell.key, or hero.spell.<number of the effect>.key; null removes the key
set -euo pipefail
changes="$(realpath "$1")"; out="$(realpath -m "$2")"
cd "$(dirname "$0")/../.."
copy="$(mktemp -d)"; trap 'rm -rf "$copy"' EXIT
mkdir -p "$copy/game" "$copy/tools"; cp -r tools/balance "$copy/tools/"
tar cf - -C game --exclude=./build . | tar xf - -C "$copy/game"
node tools/balance/change.mjs "$(cygpath -m "$changes" 2>/dev/null || echo "$changes")" "$(cygpath -m "$copy" 2>/dev/null || echo "$copy")/game/data/classes"
"$copy/tools/balance/styles.sh" duel "${4:-24}" "${5:-1}" "${3:-all}" "$(cygpath -m "$out" 2>/dev/null || echo "$out")" "${6:-master:master}"
