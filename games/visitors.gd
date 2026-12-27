extends Node2D
## Two uninvited guests, both after whoever leads: a UFO (its beam lifts any car it catches and sets it down behind
## the last one, no heart lost) and a police car (one bump for the leader). Both can be dodged. racers.gd calls start/step/reset.
const BEAM = 95.0
var race
var kind := ""
var t := 0.0
var p := Vector2.ZERO
var v := Vector2.ZERO
var k := 0                 # police: road sample it drives to
var beep := 0.0

func _ready() -> void:
	Painter.make(self, _draw_it, 9)

func reset() -> void:
	kind = ""

func start(what: String) -> void:
	var l: int = race._leader()
	if l < 0: return
	kind = what
	t = 0.0
	v = Vector2.ZERO
	beep = 0.0
	if kind == "ufo": p = race.cars[l].position + Vector2(500, -900)
	else:
		k = race.prog[l]
		for i in race._alive(): k = mini(k, race.prog[i])
		k -= 12
		p = race.pts[posmod(k, race.np)]

func step(dt: float) -> void:
	if kind == "": return
	t += dt
	var l: int = race._leader()
	if l < 0: return
	var c: Car = race.cars[l]
	if kind == "ufo": _ufo(dt, c)
	else: _police(dt, l, c)

func _can(i: int) -> bool:
	var c: Car = race.cars[i]
	return c.alive and race.fall_t[i] <= 0.0 and race.alt[i] <= 0.0 and race.star_t[i] <= 0.0 and race.big_t[i] <= 0.0 and race.back_t[i] <= 0.0

func _ufo(dt: float, c: Car) -> void:
	if t < 2.3:   # follows, always a little late
		var to: Vector2 = c.position + c.vel * 0.28 - p
		v = v.lerp((to * 3.2).limit_length(1500.0), 1.0 - exp(-5.0 * dt))
		p += v * dt
	elif t - dt < 2.3:   # the beam stops and snaps up what is under it
		var got := false
		for i in race.n:
			if not _can(i) or race.cars[i].position.distance_to(p) > BEAM: continue
			if race.bubble[i] or Players.princess(i):
				race._hit(i, 0.1)   # only pops the bubble
				continue
			got = true
			race.away[i] = true
			race.fall_t[i] = 1.3
			race.cars[i].visible = false
			race.pops.append({"pos": race._screen(p), "s": Players.NAMES[i] + " BEAMED UP!", "col": Players.COLORS[i], "t": 0.0})
		race._puff(p, 24, Color("9dffb8"), 320)
		Sfx.play("boost" if got else "pop", -2, 1.6)
		if not got: race.pops.append({"pos": race._screen(p), "s": "MISSED!", "col": Color("9dffb8"), "t": 0.0})
	elif t > 2.8:
		v += Vector2(500, -2600) * dt
		p += v * dt
		if t > 4.4: kind = ""

func _police(dt: float, l: int, c: Car) -> void:
	beep -= dt
	if beep <= 0.0 and t < 8.0:
		beep = 0.32
		Sfx.play("beep", -16, 1.5 if int(t / 0.32) % 2 else 1.15)
	var here: Vector2 = race.pts[posmod(k, race.np)]
	if p.distance_to(here) < 130.0: k += 1
	var to: Vector2 = here
	if k > race.prog[l] - 7: to = c.position
	var sp := maxf(560.0, c.vel.length() * 1.32) if t < 8.0 else 120.0
	v = v.lerp((to - p).normalized() * sp, 1.0 - exp(-5.5 * dt))
	p += v * dt
	if t < 8.0 and p.distance_to(c.position) < 52.0 and _can(l):
		if race._hit(l, 0.8):
			c.vel *= 0.5
			race.pops.append({"pos": race._screen(p), "s": Players.NAMES[l] + " BUSTED!", "col": Players.COLORS[l], "t": 0.0})
			Sfx.play("splat")
		t = 8.0
	if t > 10.5 or (t > 8.0 and not race._view().grow(100.0).has_point(p)): kind = ""

func _draw_it(ci: Node2D) -> void:
	if kind == "ufo":
		var hot := clampf((t - 1.2) / 1.1, 0.0, 1.0)
		if t < 2.8:
			var a := 0.22 + 0.25 * hot + 0.08 * sin(t * 24.0)
			ci.draw_circle(p, BEAM, Color(0.55, 1.0, 0.68, a))
			ci.draw_arc(p, BEAM, 0, TAU, 40, Color("d9ffe4"), 4.0 + 4.0 * hot)
			ci.draw_arc(p, BEAM * (1.0 - fmod(t * 1.4, 1.0)), 0, TAU, 36, Color(1, 1, 1, 0.6), 4.0)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-46, -185), p + Vector2(46, -185), p + Vector2(BEAM, 0), p + Vector2(-BEAM, 0)]), Color(0.6, 1.0, 0.72, a * 0.6))
		var s := p + Vector2(0, -205 + 6.0 * sin(t * 5.0))
		ci.draw_set_transform(s, clampf(v.x / 3500.0, -0.25, 0.25), Vector2(1.0, 0.42))
		ci.draw_circle(Vector2(0, 14), 98.0, Color("4c5568"))
		ci.draw_circle(Vector2.ZERO, 98.0, Color("aeb9cc"))
		ci.draw_circle(Vector2(0, -12), 74.0, Color("d5dded"))
		for q in 9:
			var x := -84.0 + q * 21.0
			ci.draw_circle(Vector2(x, 28 + 34.0 * sqrt(maxf(0.0, 1.0 - pow(x / 92.0, 2.0)))), 8.0, Color("ffe66b") if (q + int(t * 9.0)) % 3 else Color("ff5f7a"))
		ci.draw_set_transform(s + Vector2(0, -20))
		ci.draw_circle(Vector2.ZERO, 38.0, Color(0.55, 0.9, 1.0, 0.75))
		ci.draw_circle(Vector2(0, 5), 19.0, Color("7ddf6a"))   # the pilot
		for x in [-7.0, 7.0]: ci.draw_circle(Vector2(x, 3), 6.0, Color("18202a"))
		ci.draw_arc(Vector2.ZERO, 38.0, PI * 1.1, PI * 1.6, 12, Color(1, 1, 1, 0.8), 4.0)
		ci.draw_set_transform(Vector2.ZERO)
	elif kind == "police":
		var on := int(t * 7.0) % 2 == 0 and t < 8.0
		if t < 8.0: ci.draw_circle(p, 85.0, Color(1, 0.2, 0.25, 0.2) if on else Color(0.2, 0.4, 1, 0.24))
		ci.draw_set_transform(p + Vector2(4, 6), v.angle(), Vector2.ONE * 1.15)
		CarModels.box(ci, Rect2(-31, -16, 62, 32), Color(0, 0, 0, 0.3), 8)
		ci.draw_set_transform(p, v.angle(), Vector2.ONE * 1.15)
		CarModels.wheels(ci, -18, 18, 17)
		CarModels.box(ci, Rect2(-31, -15, 62, 30), Color("1b2030"), 6)
		CarModels.box(ci, Rect2(-17, -14, 32, 28), Color("f5f7fb"), 5)
		CarModels.box(ci, Rect2(8, -11, 7, 22), Color("2b3a55"), 2)
		CarModels.box(ci, Rect2(-16, -11, 6, 22), Color("2b3a55"), 2)
		ci.draw_rect(Rect2(-5, -13, 8, 13), Color("ff3044") if on else Color("7a1c26"))
		ci.draw_rect(Rect2(-5, 0, 8, 13), Color("254a9c") if on else Color("4a8cff"))
		for y in [-9.0, 9.0]: ci.draw_circle(Vector2(29, y), 3.5, Color("fff6c8"))
		ci.draw_set_transform(Vector2.ZERO)
