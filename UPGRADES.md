# Upgrades
One upgrade = one commit. Each has a switch in the EXTRAS menu where possible (`opt.gd`).
Check with `tools/check.sh [on=id]`, then look at screenshots before committing.

## Open
3. Coins on the road: collect ten for a present of your choice


## Done
- 2 v 2: who is with whom, on the cars screen, before the start, and as a sun or moon on every car
- All screens on the breakfast table (menus/, one file per screen, drawn with menu_art.gd); buttons are drawn as pictures that follow every pad's own buttons (hint.gd); version number in the menu. Look at them with tools/uikeys (PADS=2 for pretend pads)
- New main menu and race menu (menus/home.gd, menus/race.gd): photos of the games on the breakfast table, painted by the games' own drawing code; every track shows its real picture
- Updater, `updater.gd` (as in Final Invoice): reads latest.json of the site, asks in the menu only, fetches while you play, swaps its own file and restarts. Finished builds only; EXTRAS: NEW VERSIONS. Test: tools/updater.sh. Never rename the files or latest.json on the site without changing `Updater.read()`: every version out there depends on them.
- CONTROLLERS screen: every pad has its own buttons, saved per controller (menus/pads.gd, Players.keys)
- Only the first player works the menus; the next one if that controller is off
- Driving style PRINCESS: flies over holes and steers easily in Racers; wings once per match in Sumo, aimed shots in Football
- BIG: Balloon battle: needle in front, three balloons behind; nobody is ever out
- Football presents: magnet, big boot, giant, closed goal, frozen ball, tornado (setup screen: PRESENTS)
- Rematch from the result screen: again, change the rules first, or menu
- Sumo: 2 v 2, and four more arenas (ice floe, record player, tilting tray, frying pan)
- Setup screen per game (Opt.SETUP): who plays whom, weather, night, ball, length; 2 v 2 teams are picked in the lobby
- Football all for all: four goals, a goal costs its owner a point
- Controller lost: its place in the lobby is freed, in a game a bot drives until it is back (tools/padtest.gd)
- Menu order: game and track first, then who plays and the cars
- Speed signs (flames, timer rings, wind), softer turbo, catch-up in proportion to the gap
- Swaps: blinking rings and a dotted line first, then the cars fly over; sizes survive jumps; winners brake
- Fast table: scenery is painted once into textures (games/tiles.gd); measure with tools/demo.gd perf=1
- Barrier in front of shortcuts for the leader; smoother catch-up help
- BIG: Practice alone with lap times and your own ghost
- Crazy rounds: ice, huge, tiny, rockets, turbo (moon jumps are gone: Maro found them annoying)
- Shortcuts: narrow trails, closed to the leader
- BIG: car football, 2 v 2, four kinds of ball
- UFO and police events, both after the leader
- Ten hats, and a crown for the leader
- Photo finish: slow motion and a snapshot when a round is won
- Reverse tracks: one race in four runs the other way round
- tools/to_deck.sh copies the game to the Steam Deck (never tried on a real Deck)
- Remove an own track from the menu (moved to tracks/removed); tidier menus
- Lighter graphics mode and frame counter (both off by default)
- Music and effects volume on the pause screen
- Present names and a guide on the pause screen
- Two themes: BATHROOM and POOL TABLE, also for own tracks
- Win counter in the lobby
- Teams 2 v 2 (off by default)
- Santa event: a sleigh drops presents on the road
- Five more songs (ten in all; nobody has listened yet)
- Bees: players who are out fly on and drop honey
- Horn; drift boost (off by default, because it helps the best driver)
- Engine and tyre sounds (nobody has listened yet)
- BIG: Grand Prix of 3, 5 or 7 races; the last player picks the next track; podium with trophy
- BIG: Drive your own track: lay the road by driving, one bridge allowed, saved in user://tracks
- More presents: giant, bubble shield, grappling hook
- Weather: rain with thunder, snow with tyre tracks
- Night races: headlights, street lamps, lanterns (one race in four)
- Car handling: small differences per body
- Car models: ten bodies, picked in the lobby
