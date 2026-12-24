#!/bin/bash
# Rebuild every shipped real-road track; repeats those whose map details didn't download (answers are cached).
cd "$(dirname "$0")/.."
for try in 1 2 3 4; do
  bad=0
  while IFS='|' read -r file name src; do
    [ -e ".mapcache/$file.done" ] && continue
    out=$(timeout 280 tools/import_road.py "$name" "$src" 2>&1 </dev/null); echo "$out" | tail -3
    if echo "$out" | grep -q '^OK' && ! echo "$out" | grep -q 'no map details'; then touch ".mapcache/$file.done"; else bad=1; fi
    sleep 3
  done <<'L'
warszawa-centrum|Warszawa: Centrum|52.2300,21.0110;52.2355,21.0085;52.2445,21.0010;52.2330,20.9880;52.2255,20.9990
krakow-aleje|Kraków: Aleje|50.0660,19.9400;50.0640,19.9235;50.0565,19.9270;50.0510,19.9420;50.0590,19.9450
poznan-centrum|Poznań: Centrum|52.4120,16.9220;52.4065,16.9180;52.4030,16.9280;52.4080,16.9390
warszawa-mosty|Warszawa: Mosty|52.2379,21.0330;52.2430,21.0480;52.2410,21.0560;52.2330,21.0400;52.2320,21.0215
krakow-kazimierz|Kraków: Kazimierz|50.0545,19.9370;50.0500,19.9400;50.0480,19.9500;50.0530,19.9550;50.0590,19.9440
tor-poznan|Tor Poznań|circuit:Tor Poznań
spa|Spa|circuit:Circuit de Spa Francorchamps
monza|Monza|circuit:Autodromo Nazionale di Monza
hungaroring|Hungaroring|circuit:Hungaroring
L
  [ $bad = 0 ] && break; sleep 20
done
[ -e roads/warszawa-mosty.json ] && rm -f roads/warszawa-bridges.json
echo ALL DONE bad=$bad
