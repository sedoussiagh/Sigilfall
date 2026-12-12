#!/usr/bin/env bash
# Builds the Windows game to share: game/build/Sigilfall-<version>-windows.zip
# GODOT = path to the Godot console executable (default: godot), with the export templates of the same version installed.
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"
version="$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot)"
name="Sigilfall-$version-windows"
out="game/build/$name"
rm -rf "$out" "$out.zip"
mkdir -p "$out"
touch game/build/.gdignore
"$godot" --headless --path game --export-release Windows "build/$name/Sigilfall.exe" 2>&1 | grep -E "ERROR|WARNING" | grep -v "Unreferenced static string" || true
test -s "$out/Sigilfall.exe"
sed 's/$/\r/' tools/export/LISEZ-MOI.txt > "$out/LISEZ-MOI.txt"
"$godot" --headless -s tools/export/licenses.gd -- "$(pwd -W 2>/dev/null || pwd)/$out/LICENSES.txt" >/dev/null 2>&1 || true
test -s "$out/LICENSES.txt"
if command -v zip >/dev/null; then (cd game/build && zip -qr "$name.zip" "$name")
else /c/Windows/System32/tar.exe -a -cf "$out.zip" -C game/build "$name"; fi
ls -lh "$out.zip" "$out"
