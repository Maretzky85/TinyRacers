extends Node
## Cars that are flying to a swapped place are out of reach of the UFO and the trams, and a new round starts from
## nothing. Prints SWAPTEST OK or what is wrong.
const HOP = 6        # z_index of a car in a jump
var bad := 0
var race
func ok(what: String, yes: bool) -> void:
	if yes: return
	bad += 1
	print("WRONG: ", what)
func cars() -> Array:
	return race.get_children().filter(func(c): return c is Car)

## A race under way on a track with trams, nothing else going on.
func start() -> void:
	if race: race.free()
	seed(3)
	race = load("res://games/racers.gd").new()
	race.opts = {"track": 10, "luck": 0, "weather": "none", "night": 0, "reverse": 0, "rule": ""}
	add_child(race)
	race.set_physics_process(false)
	while race.state != "race" or race.st_t < 3.0: race._physics_process(1.0 / 60.0)

func shuffle() -> void:
	race.event = "shuffle"
	race._do_event()
	race.event = ""
	step(6)

func step(k: int) -> void:
	for i in k: race._physics_process(1.0 / 60.0)

## The beam comes down on car c. True if it ever vanishes in the next second.
func beam(c: Car) -> bool:
	race.guests.start("ufo")
	race.guests.t = 2.295
	race.guests.p = c.position
	for i in 60:
		step(1)
		if not c.visible: return true
	return false

## A tram stands on car c. True if the car hops within the next second.
func tram(c: Car) -> bool:
	var t: Dictionary = race.haz.crossers[0]
	t.merge({"st": "run", "t": t.reach / t.v, "pos": c.position, "hit": []}, true)
	for i in 60:
		step(1)
		if c.z_index == HOP: return true
	return false

func last() -> Car:
	return cars()[race.haz._last()]

func _ready() -> void:
	for i in 4: Players.roster.append({"dev": "bot", "classic": false, "score": 0, "hat": 0, "model": 0})
	for id in ["hazards", "visitors"]: Opt.values[id] = true
	for id in ["cuts", "bees", "crazy"]: Opt.values[id] = false
	await get_tree().process_frame
	start()
	ok("the UFO takes a car on the road", beam(cars()[0]))
	start()
	shuffle()
	ok("the UFO leaves a car alone that is changing places", not beam(cars()[0]))
	start()
	ok("the last car hops over a tram", tram(last()))
	start()
	shuffle()
	ok("no hop after changing places above a tram", not tram(last()))
	Opt.values.drift = true
	start()
	for r in race.racers: r.drift_t = 0.8   # the round ended in the middle of a slide
	race._start_round(0)
	while race.state != "race": step(1)
	step(3)
	ok("no turbo from a slide of the round before", cars().all(func(c): return c.boost_t <= 0.0))
	print("SWAPTEST OK" if bad == 0 else "SWAPTEST FAILED")
	get_tree().quit()
