#!/bin/sh
# Tests the updater (updater.gd) and its question in the menu against tools/fake_site.py (about half a minute).
cd "$(dirname "$0")/.." || exit 1
D=$(mktemp -d); P=$((41000 + $$ % 9000)); mkdir -p "$D/site/files" "$D/game"
python3 tools/fake_site.py "$P" "$D/site" & F=$!
sleep 1
XDG_DATA_HOME="$D" timeout 90 godot --headless --path . --audio-driver Dummy res://tools/updater.tscn -- "$P" "$D" > "$D/log" 2>&1
grep -E "FAIL|ERROR|gd:|all done" "$D/log"
grep -qE "ERROR|FAIL" "$D/log" || grep "updater ok" "$D/log" || echo "updater FAILED: no result"
[ "$(head -c 8 "$D/game/My Game.AppImage" | tr -d "\0")" = AAAAAAAA ] && echo "installed by quitting" || echo "updater FAILED: quitting did not install the new version"
kill $F; rm -rf "$D"
