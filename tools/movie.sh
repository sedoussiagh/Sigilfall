#!/usr/bin/env bash
# The same scene as tools/shot.sh, recorded frame by frame: game/build/movies/<name>/f00000000.png ... (1280x720).
# For what only shows in motion (blur, heat, auras, footsteps). Same options as shot.sh; [fps=20].
# What changes between two frames (x8) and how much in a box, camera at rest:
#   "$GODOT" --headless --path game -s tools/view/frame_diff.gd -- a.png b.png out.png [x,y,w,h]
#   (Inferno: 11x more over the burning line than on calm ground: the heat haze.)
# Usage: tools/movie.sh <name> match hero=pyra spell=inferno cast=1.6 [fps=20]
set -uo pipefail
cd "$(dirname "$0")/.."
name="${1:?name}"; shift
fps=20
for arg in "$@"; do case "$arg" in fps=*) fps="${arg#fps=}";; esac; done
mkdir -p "game/build/movies/$name"; touch game/build/.gdignore
dir="$(cd "game/build/movies/$name" && (pwd -W 2>/dev/null || pwd))"
rm -f "$dir"/*.png
timeout 120 "${GODOT:-godot}" --path game --resolution 1280x720 --write-movie "$dir/f.png" --fixed-fps "$fps" \
	-s "$(pwd -W 2>/dev/null || pwd)/tools/view/shot.gd" -- "out=$dir/last.png" "$@" 2>&1 | grep -E "SCRIPT ERROR" | head -n 10
count=$(ls "$dir" | grep -c "^f.*\.png$")
echo "$dir: $count frames at $fps fps"
