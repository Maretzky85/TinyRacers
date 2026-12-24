#!/bin/bash
# Redraw art/nature.png and the region table inside games/nature.gd. Needs xvfb; opens no window.
cd "$(dirname "$(readlink -f "$0")")/.."
timeout 170 xvfb-run -a -s "-screen 0 640x480x24" godot --path . --windowed --resolution 640x480 res://tools/bake_nature.tscn 2>&1 | grep -E "BAKED|SCRIPT|ERROR.*bake|Parse|  at: .*bake"
timeout 120 godot --headless --path . --import >/dev/null 2>&1
