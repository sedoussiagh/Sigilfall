#!/usr/bin/env bash
# Rebuilds the heroes and takes a picture of one. Usage: tools/blender/look.sh <name> [options of `tools/shot.sh <name> figure`]
set -uo pipefail
cd "$(dirname "$0")/../.."
tools/blender/build.sh heroes | grep -iE "error|line [0-9]|body_a|outfit_pyra"
"$GODOT" --headless --path game --import 2>&1 | grep -iE "error|parse" | head -5
tools/shot.sh "$1" figure "${@:2}"
