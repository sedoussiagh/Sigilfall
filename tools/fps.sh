#!/usr/bin/env bash
# Frames per second at 1920x1080 on the three maps, the plaza (far and near) and the launch screen.
# Usage: tools/fps.sh [commit]   with a commit, it is measured just before, to compare in the same minute:
#        this laptop drops from 80 to 40 fps when it is hot, so two measures far apart can't be compared.
set -uo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"; root="$(pwd -W 2>/dev/null || pwd)"
measure() { timeout 120 "$godot" --path "$1" --resolution 1920x1080 -s "$root/tools/view/fps.gd" 2>&1 | grep -E "^FPS|^GPU|SCRIPT ERROR"; }
if [ $# -gt 0 ]; then
  old="$root/game/build/old"; mkdir -p game/build; touch game/build/.gdignore
  git worktree add -q --force --detach "$old" "$1" || exit 1
  trap 'git worktree remove --force "$old"' EXIT
  cp -r game/.godot "$old/game/"; "$godot" --headless --path "$old/game" --import >/dev/null 2>&1
  echo "$1:"; measure "$old/game"
fi
"$godot" --headless --path game --import >/dev/null 2>&1
echo "now:"; measure game
