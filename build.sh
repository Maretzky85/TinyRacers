#!/usr/bin/env bash
# Builds the single-file Linux / Steam Deck binary.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
mkdir -p build
touch build/.gdignore
OUT="$PWD/build/TinyRacers.x86_64"
rm -f "$OUT"
timeout 120 godot --headless --path . --import
timeout 300 godot --headless --path . --export-release "Linux" "$OUT"
[ -s "$OUT" ] || { echo "Export failed: no binary" >&2; exit 1; }
chmod +x "$OUT"
echo "$OUT"
