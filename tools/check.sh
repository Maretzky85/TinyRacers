#!/bin/bash
# Bots race every track, plus the mix and an "all extras off" run. Prints problems only, then OK or FAILED.
# usage: tools/check.sh [extra demo arguments, e.g. on=night]
cd "$(dirname "$0")/.." || exit 1
timeout 60 godot --headless --path . --import 2>&1 | grep -E 'SCRIPT|gd:'
D=$(mktemp -d); J=${JOBS:-7}
N=$((9 + $(ls roads/*.json | wc -l) - 1))
{ for t in $(seq 0 $N); do echo "game=racers track=$t rounds=2 charm=3"; done
  echo "game=racers track=4 rounds=2 alloff=1"; echo "game=sumo"; echo "game=football"; echo "game=football teams=0"; echo "game=sumo teams=1"; echo "game=balloons";  echo "game=racers track=9 rounds=2 princess=3"; for g in sumo football balloons bombtag; do echo "game=$g princess=1"; done; echo "game=balloons teams=1"; echo "game=racers track=3 rounds=2 teams=1"; echo "game=bombtag"; } > "$D/jobs"
run() { timeout 90 godot --headless --path . res://tools/demo.tscn -- $1 speed=30 seed=$RANDOM $2 > "$3/$(echo "$1" | tr ' =' '__').txt" 2>&1; }
export -f run
xargs -P "$J" -d '\n' -I{} bash -c "run '{}' '$*' '$D'" < "$D/jobs"
timeout 60 godot --headless --path . res://tools/mixtest.tscn > "$D/mix.txt" 2>&1 &
timeout 60 godot --headless --path . res://tools/mixtest.tscn -- gp > "$D/gp.txt" 2>&1 &
timeout 60 godot --headless --path . res://tools/padtest.tscn > "$D/pads.txt" 2>&1 &
timeout 60 godot --headless --path . res://tools/againtest.tscn > "$D/again.txt" 2>&1 &
timeout 60 godot --headless --path . res://tools/swaptest.tscn > "$D/swap.txt" 2>&1 &
timeout 60 godot --headless --path . res://tools/ruletest.tscn > "$D/rules.txt" 2>&1 &
timeout 60 godot --headless --path . res://tools/matchtest.tscn > "$D/match.txt" 2>&1 &
timeout 60 godot --headless --path . res://tools/lobbytest.tscn > "$D/lobby.txt" 2>&1 &
timeout 60 godot --headless --path . res://tools/phototest.tscn > "$D/photo.txt" 2>&1 &
for k in blob eight; do timeout 90 godot --headless --path . res://tools/buildtest.tscn -- kind=$k seed=3 out="$D/built-$k" > "$D/build-$k.txt" 2>&1 & done
tools/updater.sh > "$D/updater.txt" 2>&1 &
wait
bad=0
for f in "$D"/*.txt; do
  if ! grep -qE 'FINISHED|MIX DONE|PADTEST OK|AGAINTEST OK|SWAPTEST OK|RULETEST OK|MATCHTEST OK|LOBBYTEST OK|PHOTOTEST OK|BUILT |updater ok' "$f" || grep -qE 'SCRIPT ERROR|updater FAILED|ERROR: .*(triangul|polygon)' "$f"; then
    bad=1; echo "--- $(basename "$f")"; grep -E 'ERROR|TIMEOUT|WRONG|FAIL|at:' "$f" | sort | uniq -c | head -8
  fi
done
echo "$(ls "$D"/*.txt | wc -l) runs"; [ $bad = 0 ] && echo OK || echo FAILED
rm -rf "$D"; exit $bad
