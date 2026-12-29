#!/usr/bin/env bash
# Builds build/mac/TinyRacers.zip: one app for Apple and Intel Macs. Not signed by Apple (that needs a paid account), so every Mac asks before the first start.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"
mkdir -p build/mac
touch build/.gdignore
NEW="$PWD/build/mac/new.zip"; OUT="$PWD/build/mac/TinyRacers.zip"
rm -f "$NEW"
timeout 300 godot --headless --path . --import
timeout 300 godot --headless --path . --export-release "Mac" "$NEW"
[ -s "$NEW" ] || { echo "Export failed: no zip" >&2; exit 1; }
mv -f "$NEW" "$OUT"
echo "$OUT"
