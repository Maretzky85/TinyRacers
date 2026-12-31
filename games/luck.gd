extends RaceAddon
## Lucky events: every few seconds one is announced and then happens. The cat and Santa's sleigh live here, the UFO and
## the police in visitors.gd. A new event: EVENTS and happen(). racers.gd calls step() only if luck is on.
const EVENTS = {"cat": "WATCH OUT, LEADER: CAT!", "shuffle": "EVERYBODY SWAPS PLACES!", "gifts": "PRESENTS FOR EVERYONE!", "last": "LUCKY STAR FOR THE LAST!", "turbo": "TURBO TIME!", "santa": "HO HO HO! CATCH THE PRESENTS!", "ufo": "LEADER: DODGE THE BEAM!", "police": "POLICE! THEY WANT THE LEADER!"}
var event := ""                 # announced or just happened, "" = none
var event_t := 0.0              # counts down to the event, then its banner fades
var next_event := 8.0
var turn := 1                   # shuffle: how many places everybody moves
var paw := Vector2.ZERO
var paw_t := 0.0
var sleigh := {}                # {t, k0}: flies along the road from sample k0
var falling: Array = []         # presents on their way down {pos, t}

func reset() -> void:
	event = ""
	paw_t = 0.0
	sleigh = {}
	falling.clear()
	next_event = randf_range(5.0, 8.0)

func step(dt: float) -> void:
	paw_t = maxf(0.0, paw_t - dt)
	_sleigh(dt)
	if event != "":
		var before := event_t
		event_t -= dt
		if before > 0.0 and event_t <= 0.0: happen(event)
		if event_t < -1.2: event = ""
	elif race.st_t > next_event and race.alive().size() > 1:
		event = EVENTS.keys().filter(func(e): return (e != "santa" or Opt.on("santa")) and (race.guests or not e in ["ufo", "police"])).pick_random()
		event = str(race.opts.get("event", event))   # tools/demo.gd
		event_t = 1.3
		turn = randi() % 3
		race.places.reset()
		next_event = race.st_t + randf_range(7.0, 10.0)
		Sfx.play("beep", 0, 1.5)

## Makes an event happen at once.
func happen(what: String) -> void:
	var up := _movable()
	if up.size() < 2: return
	match what:
		"cat":
			var c := race.racers[up[0]].car
			paw = c.position
			paw_t = 0.6
			race.racers[up[0]].hit(1.0)
			c.vel *= 0.25
			race.puff(c.position, 14, Color("f2b27a"), 260)
			race.shake = 14.0
			Sfx.play("splat")
		"shuffle":
			race.places.send(_round_table(up))
			Sfx.play("go", -3, 1.4)
		"gifts":
			for i in up:
				if race.racers[i].item == "": race.presents.give(i)
		"last":
			race.presents.effect(up[-1], "star")
		"ufo", "police":
			if race.guests: race.guests.start(what)
		"santa":
			sleigh = {"t": 0.0, "k0": race.racers[up[0]].prog + 6}
			Sfx.play("win", -8, 1.3)
		"turbo":
			for q in up.size(): race.racers[up[q]].car.boost_t = 1.2
			Sfx.play("boost")

## Whom the announced event is about to hit, see draw_warning() in places.gd.
func marked() -> Dictionary:
	if event == "" or event_t <= 0.0 or race.state != "race": return {}
	var up := _movable()
	match event:
		"shuffle": return _round_table(up)
		"turbo":
			var who := {}
			for i in up: who[i] = i
			return who
		"cat": if up.size() > 0: return {up[0]: up[0]}
	return {}

## On the road, first one first.
func _movable() -> Array:
	var up := race.alive().filter(func(i): return race.racers[i].grounded())
	up.sort_custom(func(a, b): return race.racers[a].prog > race.racers[b].prog)
	return up

func _round_table(up: Array) -> Dictionary:
	var plan := {}
	for q in up.size(): plan[up[q]] = up[(q + 1 + turn % maxi(1, up.size() - 1)) % up.size()]
	return plan

func _sleigh(dt: float) -> void:
	for f in falling:
		f.t += dt
		if f.t >= 0.7:
			race.presents.drop(f.pos, 11.0)
			race.puff(f.pos, 5, Color.WHITE, 120)
	falling = falling.filter(func(f): return f.t < 0.7)
	if sleigh.is_empty(): return
	var was: float = sleigh.t
	sleigh.t += dt
	if int(was / 0.28) != int(sleigh.t / 0.28) and sleigh.t < 3.2:
		var k := int(sleigh.k0) + int(sleigh.t * 26.0)
		var free: bool = race.trk.jumps.all(func(j): return j.gap <= 0.0 or posmod(k + 4 - j.i, race.np) > int(j.after) + 8)
		if free: falling.append({"pos": _sleigh_pos(sleigh.t) + race.dir_at(k).orthogonal() * randf_range(-0.34, 0.34) * float(race.trk.width), "t": 0.0})
		Sfx.play("pick", -14, 1.8)
	if sleigh.t > 3.8: sleigh = {}

func _sleigh_pos(t: float) -> Vector2:
	var k := int(sleigh.k0) + int(t * 26.0)
	return race.pts[posmod(k, race.np)].lerp(race.pts[posmod(k + 1, race.np)], fmod(t * 26.0, 1.0))

# ---------------------------------------------------------------- drawing
func overlay(ci: CanvasItem) -> void:
	if event != "" and race.state == "race":
		var f := clampf(1.3 - event_t, 0.0, 0.15) / 0.15
		ci.draw_rect(Rect2(0, 118, 1920, 92), Color(0.55, 0.2, 0.75, 0.85 * f))
		Minigame.text(ci, Vector2(960, 164), EVENTS[event], 62, Color("ffe66b"))

func draw_sleigh(ci: Node2D) -> void:
	for f in falling:
		var h: float = 150.0 * (1.0 - pow(f.t / 0.7, 2.0))
		ci.draw_circle(f.pos, 16.0, Color(0, 0, 0, 0.2))
		ci.draw_rect(Rect2(f.pos + Vector2(-17, -17 - h), Vector2(34, 34)), Color("ff4fa0"))
		ci.draw_rect(Rect2(f.pos + Vector2(-4, -17 - h), Vector2(8, 34)), Color("ffe07a"))
	if sleigh.is_empty(): return
	for q in range(3, -1, -1):   # shadow of the whole team, then sleigh and reindeer
		var tt := maxf(0.0, sleigh.t + q * 0.16)
		ci.draw_circle(_sleigh_pos(tt) + Vector2(60, 90), 30.0, Color(0, 0, 0, 0.16))
	var up := Vector2(0, -60)
	var at := _sleigh_pos(sleigh.t) + up
	for q in range(1, 4):
		var p := _sleigh_pos(sleigh.t + q * 0.17) + up + Vector2(0, 8.0 * sin(race.clock * 9.0 + q * 1.6))
		var a := (_sleigh_pos(sleigh.t + q * 0.17 + 0.08) - _sleigh_pos(sleigh.t + q * 0.17)).angle()
		ci.draw_line(at, p, Color("7a2a2a"), 4.0)
		ci.draw_set_transform(p, a, Vector2.ONE * 1.2)
		for y in [-7.0, 7.0]:
			ci.draw_line(Vector2(-14, y), Vector2(-22 + 8 * sin(race.clock * 14.0 + q), y * 1.7), Color("5a3a20"), 5.0)
			ci.draw_line(Vector2(12, y), Vector2(20 + 8 * sin(race.clock * 14.0 + q + 2.0), y * 1.7), Color("5a3a20"), 5.0)
			ci.draw_line(Vector2(28, y * 0.5), Vector2(20, y * 2.4), Color("d9b98a"), 3.5)
			ci.draw_line(Vector2(24, y * 1.5), Vector2(30, y * 2.2), Color("d9b98a"), 3.0)
		ci.draw_circle(Vector2(-10, 0), 11.0, Color("8a5a34"))
		ci.draw_circle(Vector2(6, 0), 11.0, Color("8a5a34"))
		ci.draw_circle(Vector2(28, 0), 8.5, Color("9a6a40"))
		ci.draw_circle(Vector2(37, 0), 4.5, Color("ff3b30") if q == 3 else Color("2a2020"))
		if q == 3: ci.draw_circle(Vector2(37, 0), 11.0, Color(1, 0.3, 0.2, 0.35))
	ci.draw_set_transform(at, (_sleigh_pos(sleigh.t + 0.1) - _sleigh_pos(sleigh.t)).angle(), Vector2.ONE * 1.35)
	for y in [-19.0, 19.0]: ci.draw_line(Vector2(-34, y), Vector2(38, y), Color("ffcf3a"), 5.0)
	ci.draw_rect(Rect2(-32, -17, 60, 34), Color("a81e2a"))
	ci.draw_rect(Rect2(-28, -13, 52, 26), Color("d2333c"))
	ci.draw_circle(Vector2(-17, 0), 14.0, Color("8a5a2a"))   # the sack
	for q in [[-24, -6, "3fd673"], [-13, 6, "38a0ff"], [-19, 5, "ffc928"]]: ci.draw_rect(Rect2(q[0], q[1], 9, 9), Color(q[2]))
	ci.draw_circle(Vector2(10, 0), 11.0, Color("e23a42"))
	ci.draw_circle(Vector2(15, 0), 8.0, Color.WHITE)
	ci.draw_circle(Vector2(12, 0), 6.5, Color("e23a42"))
	ci.draw_circle(Vector2(3, 0), 3.5, Color.WHITE)
	ci.draw_set_transform(Vector2.ZERO)

func draw_cat(ci: Node2D) -> void:
	if paw_t <= 0.0: return
	var k := sin(clampf(paw_t / 0.6, 0.0, 1.0) * PI)
	var tip := paw + Vector2(0, -260.0 * (1.0 - k))
	ci.draw_line(tip + Vector2(0, -900), tip, Color("c97b3c"), 118.0)
	ci.draw_line(tip + Vector2(0, -900), tip, Color("f2a65a"), 100.0)
	for q in 4: ci.draw_line(tip + Vector2(-50, -170 - q * 120), tip + Vector2(50, -170 - q * 120), Color("c97b3c"), 26.0)
	ci.draw_circle(tip, 72.0, Color("c97b3c"))
	ci.draw_circle(tip, 63.0, Color("fff1de"))
	ci.draw_circle(tip + Vector2(0, 16), 24.0, Color("ff9db0"))
	for q in 3: ci.draw_circle(tip + Vector2(-32 + q * 32, -22 - (8 if q == 1 else 0)), 12.0, Color("ff9db0"))
