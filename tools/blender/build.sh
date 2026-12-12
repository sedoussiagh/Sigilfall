#!/usr/bin/env bash
# Rebuilds 3D models from their script. Usage: tools/blender/build.sh <temple|frost|ash|living|heroes> [preview.png]
# Needs Blender (BLENDER = path to the executable if it isn't found).
set -euo pipefail
cd "$(dirname "$0")/../.."
blender="${BLENDER:-$(command -v blender || ls -d "/c/Program Files/Blender Foundation/"*/blender.exe 2>/dev/null | tail -1)}"
[ -n "$blender" ] || { echo "Blender not found: set BLENDER."; exit 2; }
"$blender" --background --factory-startup --python-exit-code 1 --python "tools/blender/build_$1.py" -- "${@:2}" 2>&1 \
  | grep -vE "INFO|WARNING|^(Blender|$)|Fra:|Saved:|Time:|Draco|quit" || true
