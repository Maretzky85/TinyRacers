#!/usr/bin/env bash
# Builds what goes on sikoramarek.com: build/release/tiny-racers-<version>-{windows.exe,linux.AppImage,mac.zip} + SHA256SUMS.
# The version comes from project.godot. Uploading is by hand: the admin panel -> Releases (README of homelab-iac, "homepage").
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
[[ $version =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] || { echo "config/version in project.godot must be like 0.47 or 1.2.3, it is '$version'" >&2; exit 1; }

out=build/release name=tiny-racers-$version tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
rm -rf "$out"          # first, so that a failed build leaves no old files that look new
./build.sh; ./build_mac.sh

mkdir -p "$out"
cp build/TinyRacers.exe "$out/$name-windows.exe"
cp build/mac/TinyRacers.zip "$out/$name-mac.zip"
cp build/TinyRacers.x86_64 "$tmp/AppRun"
tools/appimage.sh "$tmp" "$out/$name-linux.AppImage"

cd "$out"
for f in "$name"-{windows.exe,linux.AppImage,mac.zip}; do
  size=$(stat -c %s "$f")
  [ "$size" -ge 20000000 ] || { echo "$f is far too small, something is missing in it" >&2; exit 1; }
  [ "$size" -lt 1000000000 ] || { echo "$f is over 1 GB, too big for the homepage" >&2; exit 1; }
done
sha256sum "$name"-* | tee SHA256SUMS
