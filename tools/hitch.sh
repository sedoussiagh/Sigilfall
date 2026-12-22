#!/usr/bin/env bash
# Hitches while a match plays at real speed: frames over 33 ms and the longest, on each map, then the 3D picture's
# longest time on the graphics chip and its frames over 16 ms there (tools/view/hitch.gd).
# Usage: tools/hitch.sh [seconds=40] [commands=80] [map=graybox_01] [times=2] [heroes=pyra,kael]
set -uo pipefail
cd "$(dirname "$0")/.."
root="$(pwd -W 2>/dev/null || pwd)"
timeout 400 "${GODOT:-godot}" --path game --resolution 1920x1080 -s "$root/tools/view/hitch.gd" -- "$@" 2>&1 | grep -E "^HITCH|SCRIPT ERROR|   at:"
