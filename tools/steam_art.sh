#!/bin/bash
# Paints the pictures for the Steam library and puts them on the Deck. The game must be in Steam already.
#   tools/steam_art.sh deck@steamdeck.local
#   tools/steam_art.sh            (only paints, into build/steam)
set -e
cd "$(dirname "$0")/.."
out=$PWD/build/steam
mkdir -p "$out"
rm -f "$out"/art*.png
timeout 60 xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --audio-driver Dummy res://tools/steam_art.tscn -- "$out" </dev/null
for x in p "" _hero _logo _icon; do [ -s "$out/art$x.png" ] || { echo "art$x.png is missing"; exit 1; }; done
[ -n "$1" ] || { echo "Pictures are in $out"; exit; }
tar -C "$out" -cf - artp.png art.png art_hero.png art_logo.png art_icon.png | timeout 60 ssh -o ConnectTimeout=8 -o BatchMode=yes "$1" '
set -e
new=$(mktemp -d); tar -C "$new" -xf -
python3 - "$new" <<"P"
import glob, os, re, shutil, sys
done = 0
for v in glob.glob(os.path.expanduser("~/.local/share/Steam/userdata/*/config/shortcuts.vdf")):
    b = open(v, "rb").read()   # only read: Steam writes this file itself
    for m in re.finditer(rb"\x02appid\x00(....)\x01AppName\x00[^\x00]*\x00\x01Exe\x00([^\x00]*)\x00", b, re.S | re.I):
        if not m[2].strip(b"\"").endswith(b"/TinyRacers.x86_64"): continue
        app = int.from_bytes(m[1], "little")
        grid = os.path.join(os.path.dirname(v), "grid")
        os.makedirs(grid, exist_ok=True)
        for f in sorted(os.listdir(sys.argv[1])):
            shutil.copyfile(os.path.join(sys.argv[1], f), os.path.join(grid, f.replace("art", str(app), 1)))
            print(os.path.join(grid, f.replace("art", str(app), 1)))
            done += 1
sys.exit(0 if done else "Tiny Racers is not in Steam there")
P
rm -r "$new"'
echo "Restart Steam on the Deck to see them."
