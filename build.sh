#!/usr/bin/env bash
# Builds two single files: Linux / Steam Deck and Windows.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
mkdir -p build
touch build/.gdignore
OUT="$PWD/build/TinyRacers.x86_64"
WIN="$PWD/build/TinyRacers.exe"
rm -f "$OUT" "$WIN"
timeout 120 godot --headless --path . --import
timeout 300 godot --headless --path . --export-release "Linux" "$OUT"
[ -s "$OUT" ] || { echo "Export failed: no binary" >&2; exit 1; }
chmod +x "$OUT"
timeout 300 godot --headless --path . --export-release "Windows" "$WIN"
[ -s "$WIN" ] || { echo "Windows export failed: no binary" >&2; exit 1; }
echo "$OUT"
echo "$WIN"
