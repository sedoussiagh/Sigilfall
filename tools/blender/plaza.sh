#!/usr/bin/env bash
# The Sanctuary of Sigils (doc 19). Usage: tools/blender/plaza.sh sheet|game
#   sheet: the two pictures of the block-out in docs/plaza
#   game:  game/assets/props/plaza/sanctuary.glb and its walk mask game/data/plaza.map.json
cd "$(dirname "$0")/../.." || exit 2
blender="${BLENDER:-$(command -v blender || ls -d "/c/Program Files/Blender Foundation/"*/blender.exe 2>/dev/null | tail -1)}"
[ -n "$blender" ] || { echo "Blender not found: set BLENDER."; exit 2; }
"$blender" --background --factory-startup --python-exit-code 1 --python tools/blender/plaza_blockout.py -- "${1:-game}" 2>&1 \
  | grep -vE "INFO|WARNING|^(Blender|$)|Fra:|Time:|Draco|quit|vulkan|Vulkan" || true
