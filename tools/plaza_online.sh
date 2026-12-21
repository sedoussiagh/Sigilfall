#!/usr/bin/env bash
# Two games meet on the plaza of a relay; one challenges the other and both must print "started" (docs/09 §11).
# Usage: tools/plaza_online.sh [relay address, default: network/relay_url of project.godot]
# Without the plaza online yet: run a relay here, then tools/plaza_online.sh ws://127.0.0.1:8787
set -uo pipefail
cd "$(dirname "$0")/.."
root="$(pwd -W 2>/dev/null || pwd)"
relay="${1:-$(grep -oP '^relay_url="\K[^"]+' game/project.godot)}"
version="check_$(date +%s)"
side() { timeout 60 "${GODOT:-godot}" --headless --path game -s "$root/tools/view/plaza_online.gd" -- "$1" "$relay" "$2" "$version" 2>&1 | grep -E "^(a|b):|SCRIPT ERROR|ERROR:"; }
side a pyra & sleep 1; side b kael & wait
