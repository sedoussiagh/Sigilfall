#!/usr/bin/env bash
# Builds the game to share: game/build/Sigilfall-<version>-windows.zip and Sigilfall-<version>-macos.zip
# Usage: tools/export.sh [windows|mac]   (default: both)
# GODOT = path to the Godot console executable (default: godot), with the export templates of the same version installed
# (windows_release_x86_64.exe for Windows, macos.zip for Mac).
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-godot}"
version="$(sed -n 's/^config\/version="\(.*\)"/\1/p' game/project.godot)"
here="$(pwd -W 2>/dev/null || pwd)"
mkdir -p game/build
touch game/build/.gdignore

export_godot() { # preset, path in game/
	"$godot" --headless --path game --export-release "$1" "$2" 2>&1 | grep -E "ERROR|WARNING" | grep -v "Unreferenced static string" || true
}

licenses() { # output file
	"$godot" --headless -s tools/export/licenses.gd -- "$here/$1" >/dev/null 2>&1 || true
	test -s "$1"
}

windows() {
	local name="Sigilfall-$version-windows" out="game/build/Sigilfall-$version-windows"
	rm -rf "$out" "$out.zip"
	mkdir -p "$out"
	export_godot Windows "build/$name/Sigilfall.exe"
	test -s "$out/Sigilfall.exe"
	sed 's/$/\r/' tools/export/LISEZ-MOI.txt > "$out/LISEZ-MOI.txt"
	licenses "$out/LICENSES.txt"
	if command -v zip >/dev/null; then (cd game/build && zip -qr "$name.zip" "$name")
	else /c/Windows/System32/tar.exe -a -cf "$out.zip" -C game/build "$name"; fi
	ls -lh "$out.zip"
}

# Godot writes the zip itself, so the app keeps its executable bits; it is ad-hoc signed, not notarized.
mac() {
	local zip="game/build/Sigilfall-$version-macos.zip" extra="game/build/macos-extra"
	rm -rf "$zip" "$extra"
	mkdir -p "$extra"
	export_godot macOS "build/Sigilfall-$version-macos.zip"
	test -s "$zip"
	cp tools/export/LISEZ-MOI-MAC.txt "$extra/LISEZ-MOI.txt"
	licenses "$extra/LICENSES.txt"
	"$godot" --headless -s tools/export/add_to_zip.gd -- "$here/$zip" "$here/$extra/LISEZ-MOI.txt" "$here/$extra/LICENSES.txt" >/dev/null 2>&1
	rm -rf "$extra"
	unzip -l "$zip" | grep -E "LISEZ-MOI|MacOS/Sigilfall$"
	ls -lh "$zip"
}

case "${1:-all}" in
	windows) windows ;;
	mac) mac ;;
	all) windows; mac ;;
	*) echo "Usage: tools/export.sh [windows|mac]" >&2; exit 1 ;;
esac
