extends Node
## What the tests share: extends "res://tools/bench.gd", ask with ok() or same(), end with done(). It prints the name
## of the test and OK or FAILED, which is what check.sh looks for. (No class_name: tools/ is not in the exported game.)
const DT = 1.0 / 60.0
const Race = preload("res://games/racers.gd")
var race: Race
var _bad := 0

func ok(what: String, yes: bool) -> void:
	if yes: return
	_bad += 1
	print("WRONG: ", what)

func same(what: String, got, want) -> void:
	ok("%s: %s instead of %s" % [what, got, want], got == want)

func done() -> void:
	print(get_script().resource_path.get_file().get_basename().to_upper(), " OK" if _bad == 0 else " FAILED")
	get_tree().quit()

func frames(k: int) -> void:
	for i in k: await get_tree().physics_frame

## Presses and lets go of a real key.
func key(k: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().create_timer(0.1).timeout

## So many bots; more: what the first one has besides, e.g. {"charm": true}.
func bots(k: int, more := {}) -> void:
	Players.roster = []
	for i in k: Players.roster.append({"dev": "bot", "classic": false, "hat": 0, "model": 0, "team": i % 2})
	if k > 0: Players.roster[0].merge(more, true)

## A race three seconds after GO on a track with trams, nothing else going on. From there it moves with step().
func start_race(o := {}) -> void:
	if race: race.free()
	seed(3)
	race = Race.new()
	race.opts = {"track": 10, "luck": 0, "weather": "none", "night": 0, "reverse": 0, "rule": ""}.merged(o, true)
	add_child(race)
	race.set_physics_process(false)
	while race.state != "race" or race.st_t < 3.0: step(1)

func step(k: int) -> void:
	for i in k: race._physics_process(DT)

## A small game that only moves when it is told to.
func start_game(id: String, o := {}) -> ArenaGame:
	var g: ArenaGame = load("res://games/%s.gd" % id).new()
	g.opts = o
	add_child(g)
	g.set_physics_process(false)
	return g
