#!/usr/bin/env bash
# Runs the GUT tests headless and prints a short result.
# Usage: tools/test.sh [filter]   filter = part of a test file name, e.g. "line_of_sight"
# GODOT = path to the Godot console executable (default: godot)
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"

command -v "$GODOT" >/dev/null 2>&1 || { echo "Godot not found. Set GODOT to the console executable."; exit 2; }
[ -f game/project.godot ] || { echo "game/project.godot is missing: do task M0-01 first."; exit 2; }
[ -f game/addons/gut/gut_cmdln.gd ] || { echo "GUT is missing in game/addons/gut: do task M0-01 first."; exit 2; }

log="$(mktemp)"; trap 'rm -f "$log"' EXIT
"$GODOT" --headless --path game --import >"$log" 2>&1 || { echo "IMPORT FAILED"; tail -n 30 "$log"; exit 1; }

args=(-gdir=res://tests -ginclude_subdirs -gexit)
[ $# -gt 0 ] && args+=("-gselect=$1")
"$GODOT" --headless --path game -s addons/gut/gut_cmdln.gd "${args[@]}" >"$log" 2>&1
code=$?

# A script that does not compile is skipped by GUT, so treat it as a failure.
if grep -qE "SCRIPT ERROR|Parse Error" "$log"; then code=1; fi
if [ $code -ne 0 ]; then
  echo "FAILED"
  grep -nE "SCRIPT ERROR|Parse Error|\[Failed\]|ERROR:|at line" "$log" | head -n 40
fi
tail -n 12 "$log"
exit $code
