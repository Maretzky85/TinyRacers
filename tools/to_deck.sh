#!/usr/bin/env bash
# Copies the game to a Steam Deck over ssh.   tools/to_deck.sh deck@ADDRESS
# Once on the Deck (desktop mode, Konsole):  passwd   then   sudo systemctl enable --now sshd
# After the first copy: Steam > Add a Non-Steam Game > Browse > /home/deck/TinyRacers/TinyRacers.x86_64
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
to="${1:?usage: tools/to_deck.sh deck@ADDRESS}"
bin=$(ls build/release/*-linux.AppImage 2>/dev/null | head -1)   # the AppImage, because only that can update itself; it keeps the old name for Steam
[ -s "$bin" ] || { echo "No build yet: run tools/package.sh first" >&2; exit 1; }
if [ -n "$(find . -path ./build -prune -o -path ./.git -prune -o -path ./.godot -prune -o -path ./tools -prune -o -type f -newer "$bin" -not -name '*.md' -print -quit)" ]; then
	echo "Note: the game changed since this build; tools/package.sh makes a new one." >&2
fi
ssh "$to" 'mkdir -p ~/TinyRacers'
# Copy next to the old one, then swap, so a broken copy never replaces a working game.
scp "$bin" "$to:TinyRacers/new.x86_64"
ssh "$to" 'chmod +x ~/TinyRacers/new.x86_64 && mv ~/TinyRacers/new.x86_64 ~/TinyRacers/TinyRacers.x86_64'
echo "Done: ~/TinyRacers/TinyRacers.x86_64 on $to"
