#!/usr/bin/env bash
# Builds what goes on sikoramarek.com: build/release/tiny-racers-<version>-{windows.exe,linux.tar.gz,mac.zip} + SHA256SUMS.
# The version comes from project.godot. Uploading is by hand: the admin panel -> Releases (README of homelab-iac, "homepage").
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")/.."
version=$(sed -n 's/^config\/version="\(.*\)"$/\1/p' project.godot)
[ -n "$version" ] || { echo "no config/version in project.godot" >&2; exit 1; }

out=build/release name=tiny-racers-$version tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
./build.sh; ./build_mac.sh

rm -rf "$out"; mkdir -p "$out" "$tmp/tiny-racers"
cp build/TinyRacers.exe "$out/$name-windows.exe"
cp build/mac/TinyRacers.zip "$out/$name-mac.zip"
cp build/TinyRacers.x86_64 "$tmp/tiny-racers/"
tar -C "$tmp" --owner=0 --group=0 -czf "$out/$name-linux.tar.gz" tiny-racers

cd "$out"
for f in "$name"-{windows.exe,linux.tar.gz,mac.zip}; do
  [ "$(stat -c %s "$f")" -gt 20000000 ] || { echo "$f is far too small, something is missing in it" >&2; exit 1; }
done
sha256sum "$name"-* | tee SHA256SUMS
