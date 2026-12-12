#!/usr/bin/env bash
# Two windows play a whole match against each other through the real relay (about 5 minutes).
# Both must print the same number of commands and the same state.
# Usage: tools/online.sh [hero] [hero] [exported Sigilfall.exe, to test a build before publishing it]
set -uo pipefail
cd "$(dirname "$0")/.."
root="$(pwd -W 2>/dev/null || pwd)"; code="$root/game/build/code.txt"
mkdir -p game/build; touch game/build/.gdignore; rm -f "$code"
from=(--path game); [ $# -gt 2 ] && from=(--main-pack "$3")
side() { timeout 440 "${GODOT:-godot}" "${from[@]}" --resolution 640x360 -s "$root/tools/view/online.gd" -- "$1" "$code" "$2" 2>&1 | grep -E "^(host|join):|CLOSED|NO MATCH|SCRIPT ERROR"; }
side host "${1:-pyra}" & side join "${2:-kael}" & wait
rm -f "$code"
