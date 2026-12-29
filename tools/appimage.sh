#!/usr/bin/env bash
# tools/appimage.sh <folder> <file.AppImage>: one Linux file to download and start. <folder>/AppRun is what gets started.
# An AppImage is a small starter program with a compressed disk image behind it. Needs mksquashfs (squashfs-tools) and, the first time, the internet.
set -euo pipefail
version=20251108 sha=2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d
starter=${XDG_CACHE_HOME:-$HOME/.cache}/appimage-runtime-$version
[ $# = 2 ] || { echo "usage: tools/appimage.sh <folder> <file.AppImage>" >&2; exit 1; }
[ -x "$1/AppRun" ] || { echo "$1/AppRun is missing or not executable" >&2; exit 1; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
if ! echo "$sha  $starter" | sha256sum --check --status 2> /dev/null; then
  curl -fsSL --retry 3 --max-time 120 -o "$tmp/starter" "https://github.com/AppImage/type2-runtime/releases/download/$version/runtime-x86_64"
  echo "$sha  $tmp/starter" | sha256sum --check --status || { echo "the AppImage starter is not the expected file" >&2; exit 1; }
  mkdir -p "$(dirname "$starter")"; mv -f "$tmp/starter" "$starter"
fi
chmod 755 "$1"          # a folder from mktemp is closed to others, and the image keeps that
mksquashfs "$1" "$tmp/image" -noappend -root-owned -no-xattrs -comp zstd -quiet -no-progress
cat "$starter" "$tmp/image" > "$2"
chmod 755 "$2"
