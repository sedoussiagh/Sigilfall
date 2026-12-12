#!/usr/bin/env bash
# Bot-vs-bot matches with the real engine and the numbers of game/data/.
# Usage: tools/balance/run.sh [matches per pair of classes = 40] [first seed = 1] [class class | all all] [map = graybox_01]
# GODOT = path to the Godot console executable (default: godot)
set -uo pipefail
cd "$(dirname "$0")/../.."
"${GODOT:-godot}" --headless --path game --import >/dev/null 2>&1
"${GODOT:-godot}" --headless --path game -s ai/duel_sim.gd -- "${1:-40}" "${2:-1}" "${@:3}" 2>&1 | grep -vE "^$|^Godot Engine"
