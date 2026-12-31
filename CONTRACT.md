# Tiny Racers: shared rules for contributors
Godot 4.8, GDScript, 2D, GL Compatibility. 1920x1080 logical screen, viewed on a TV from a sofa: BIG shapes, big text.
4 local players: one skilled, two occasional, one beginner. One stick + one button. Missing humans are bots.
- Everything is drawn in code (`_draw`) and built in code; no image files, no .tscn files, no Godot physics.
- Read players.gd, sfx.gd, car.gd, minigame.gd first. Do NOT edit them, nor any file you don't own.
- A game is `games/<name>.gd`, no class_name. On one screen: `extends ArenaGame` (games/arena_game.gd: 3-2-1, shake, puffs, floating texts, teams, and the frame of the HUD), logic in `step(dt)`, cars from `add_car(CAR)` (games/arena_car.gd: the dash and its wait), `controls(i, car, dt)` for what a player wants, `bot(i, dt)` for the bots. Anything else: `extends Minigame`, logic in `_physics_process(dt)`.
- The menu's photo of an ArenaGame is painted by the game itself: `photo_view()`, `draw_photo(ci)`, `draw_toys(ci, base, t)`. It is made but never started then: no `_ready`, `n` = 0.
- A track comes finished from `Tracks.get_track(i)`; `games/track_picture.gd` paints all of it.
- The race: `games/race_plan.gd` decides what kind of race it is, `racers.gd` builds and runs it, `driver.gd` steers (humans and bots), `road.gd` answers questions about the road, `race_addon.gd` is the base of everything extra.
- What a hit does is decided in `games/racer.gd` only: star and giant stop everything, a bubble stops one hit of any kind, a car that is changing places cannot be touched and picks nothing up. It also knows where its car is (`where`: road, air, falling, away, gliding, out); only its own functions change that. Ask `reached()`, `fair_game()`, `shrugs_off()`, `hit()`, `zap()`; add only sound, smoke and push. Whom a present is aimed at: `race.next_foe(i)`, `race.foes_ahead(i)`, never a team mate, never somebody behind.
- A player's car with its hat: `CarModels.player(ci, transform, i, t)`.
- A menu screen is one file in `menus/` (`extends MenuScreen`: `open()`, `step(dt)`, `draw(ci)`) and one line in `main.gd`. Who plays is in `lobby.gd`, which knows no screens.
- Human input: `Players.get_state(Players.roster[i].dev)` -> dir, action, action_just...; car steering: `Players.drive_input(i, heading)`.
  Bots: `Players.is_bot(i)`; write decent, beatable, imperfect bots.
- Colours `Players.COLORS[i]`, names `Players.NAMES[i]`. Sounds `Sfx.play(name)`; music `Sfx.play_music(name)`.
- Every game has a 3-2-1-GO (about 2 s) with its name and rule, a visible timer if timed, and a ~1.5 s winner banner. An ArenaGame sets `title` and `how`, calls `count_down()` and `win(who)`, and draws with `draw_board()` (what is on a player's panel: `board()`), `draw_clock()` and `draw_frame()`. After the banner: `finish(ranking)`, once.
- Who stands where: `Ranking.best_first()` (games/ranking.gd). In 2 v 2 the leading team comes first; a complete tie is decided by `Ranking.lots()`, never by the player number.
- In a mix opts has `short`: ask `short()` and be over sooner.
- The Lucky Charm (`Players.charm(i)`) and the princess get a small bonus in every game.
- Game must always end (hard cap 75 s). No early elimination that leaves someone watching for more than ~20 s.
- Pausing is done by main.gd via the scene tree; use dt timers, not wall-clock or create_timer.
- GDScript trap: `:=` fails on Variant values (dictionary/array items). Use explicit types or plain `var x =`.
- Test only your own files: never run git, never change project settings. Shared machine: always `timeout`, and headless or xvfb-run, never open a window on the user's screen.

## Testing
Headless run-through: `timeout 120 godot --headless --path ~/projects/tiny-racers res://tools/demo.tscn -- game=NAME speed=8 seed=1` prints FINISHED; any SCRIPT ERROR is a failure.
Rules of hits, road, race plan and dash: `tools/ruletest.tscn` prints RULETEST OK. The small games from 3-2-1 to the winner: `tools/frametest.tscn`. A new test extends `tools/bench.gd`. Everything: `tools/check.sh` (it does not touch your own tracks and records).
Screenshots: `timeout 120 xvfb-run -a -s "-screen 0 1920x1080x24" godot --path ~/projects/tiny-racers --audio-driver Dummy res://tools/demo.tscn -- game=NAME shots=/abs/existing/dir every=4` then look at the PNGs.
New class_name scripts need one `timeout 60 godot --headless --path ~/projects/tiny-racers --import` first.

## Real-road data (roads/*.json, theme "map")
Made by tools/import_road.py; all coordinates are game px on the table, already warped to fit the road. Every key below is optional.
- `style`: "city" or "circuit"
- `water`, `green`: Array of polygons [[x,y],...] (simple, may extend past the table: clip visually)
- `streets`: Array of polylines [[x,y],...]: the real surrounding streets (background only)
- `labels`: [{"text","x","y","angle"}] street names beside the road; angle in radians, already upright
- `pois`: [{"kind","name","x","y","r"}] landmarks, guaranteed clear of the road; solid circles of radius r
get_track(i).map is this Dictionary ({} for hand-made tracks).
Landmark art: `games/landmarks.gd`, `static func draw(ci: CanvasItem, kind: String, pos: Vector2, r: float, seed: int) -> void`
kinds: palace_culture, royal_castle, mermaid, national_stadium, wawel, dragon, cloth_hall, st_mary, barbican, poznan_town_hall, goats,
 imperial_castle, church, castle, palace, museum, theatre, station, stadium, monument, synagogue, university, mall, zoo, fountain, tower,
 grandstand, pit_building, paddock, forest, start_gantry, ferris_wheel. Unknown kind -> monument.
