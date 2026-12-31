extends RaceAddon
## Out of the round? You become a bee: fly with the stick, drop sticky honey in front of the others with the button.
## racers.gd sets `race`, calls reset() per round, join(i, pos) when a player is out, step(dt) per race tick.
const WAIT = 2.6           # seconds between two drops
const LIFE = 8.0
const SPEED = 820.0
var bees := {}             # player: {off (from the camera), v, wait, aim}
var honey: Array = []      # {p, t, by, lvl: on the bridge?}

func _ready() -> void:
	Painter.make(self, _draw_honey.bind(0), 1)
	Painter.make(self, _draw_honey.bind(1), 4)   # on the bridge
	Painter.make(self, _draw_bees, 8)

func reset() -> void:
	bees.clear()
	honey.clear()

func join(i: int, p: Vector2) -> void:
	bees[i] = {"off": p - race.cam.position, "v": Vector2.ZERO, "wait": 1.0, "aim": randf_range(14, 22)}

func step(dt: float) -> void:
	var half: Vector2 = race.view().size * 0.5 - Vector2(50, 60)
	for i in bees:
		var b: Dictionary = bees[i]
		var dir := Vector2.ZERO
		var drop := false
		b.wait = maxf(0.0, b.wait - dt)
		if Players.is_bot(i):
			var foes := race.in_order().filter(func(j): return not race.mates(i, j))
			if not foes.is_empty():
				var l: int = foes[0]
				var to: Vector2 = race.road.point(race.racers[l].prog + int(b.aim)) + Vector2(70, 0).rotated(race.clock * 2.0 + i) - race.cam.position - b.off
				dir = (to / 120.0).limit_length(0.8)
				drop = b.wait <= 0.0 and to.length() < 90.0 and randf() < 0.02
		else:
			var s := Players.get_state(Players.roster[i].dev)
			dir = s.dir
			drop = s.action_just
		b.v = (b.v as Vector2).lerp(dir * SPEED, 1.0 - exp(-7.0 * dt))
		b.off = (b.off + b.v * dt).clamp(-half, half)
		if drop and b.wait <= 0.0:
			b.wait = WAIT
			var at: Vector2 = race.cam.position + b.off
			honey.append({"p": at, "t": 0.0, "by": i, "lvl": int(race.road.over(at))})
			Sfx.play("splat", -8, 1.4)
	for h in honey:
		h.t += dt
		if h.t < 0.25: continue   # still falling
		for r: Racer in race.racers:
			var c := r.car
			if not race.mates(r.i, h.by) and r.reached(h.p, 54.0, h.lvl) and not r.untouchable():
				c.vel *= exp(-3.4 * dt)
				if randf() < 0.25: race.puff(c.position, 1, Color("ffc93a"), 50)
	honey = honey.filter(func(h): return h.t < LIFE)

func _draw_honey(ci: Node2D, lvl: int) -> void:
	for h in honey:
		if h.lvl != lvl: continue
		var k := clampf(h.t / 0.25, 0.0, 1.0)
		var a := clampf((LIFE - h.t) / 1.5, 0.0, 1.0)
		if k < 1.0:
			ci.draw_circle(h.p - Vector2(0, 70.0 * (1.0 - k)), 16.0, Color("ffb71f"))
			continue
		for q in [[0, 0, 40], [30, 12, 21], [-28, 16, 23], [8, -30, 20], [-16, -24, 15]]:
			ci.draw_circle(h.p + Vector2(q[0], q[1]), q[2] + 3.0, Color(0.62, 0.36, 0.05, 0.8 * a))
		for q in [[0, 0, 40], [30, 12, 21], [-28, 16, 23], [8, -30, 20], [-16, -24, 15]]:
			ci.draw_circle(h.p + Vector2(q[0], q[1]), q[2], Color(1.0, 0.72, 0.14, a))
		ci.draw_circle(h.p + Vector2(-12, -12), 9.0, Color(1, 0.95, 0.7, 0.85 * a))

func _draw_bees(ci: Node2D) -> void:
	for i in bees:
		var b: Dictionary = bees[i]
		var p: Vector2 = race.cam.position + b.off + Vector2(0, 7.0 * sin(race.clock * 9.0 + i))
		var col: Color = Players.COLORS[i]
		var left := -1.0 if b.v.x < -20.0 else 1.0
		ci.draw_circle(race.cam.position + b.off + Vector2(10, 62), 17.0, Color(0, 0, 0, 0.22))
		ci.draw_set_transform(p, clampf(b.v.y / 2600.0, -0.3, 0.3) * left, Vector2(left, 1.0) * 1.25)
		var flap := 0.5 + 0.5 * absf(sin(race.clock * 38.0))
		for q in [-6.0, 7.0]: ci.draw_colored_polygon(PackedVector2Array([Vector2(q, -12), Vector2(q - 15, -14 - 26 * flap), Vector2(q - 1, -18 - 30 * flap), Vector2(q + 8, -12 - 18 * flap)]), Color(0.9, 0.97, 1.0, 0.75))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-22, -4), Vector2(-33, 0), Vector2(-22, 4)]), Color("2a2430"))
		ci.draw_circle(Vector2(-9, 0), 16.0, Color("2a2430"))
		ci.draw_circle(Vector2(9, 0), 17.0, Color("2a2430"))
		ci.draw_circle(Vector2(-9, 0), 13.5, Color("ffc928"))
		ci.draw_circle(Vector2(9, 0), 14.5, Color("ffc928"))
		for x in [-15.0, -4.0]: ci.draw_rect(Rect2(x, -12, 5, 24), Color("2a2430"))
		ci.draw_circle(Vector2(14, -4), 5.0, Color.WHITE)
		ci.draw_circle(Vector2(15.5, -4), 2.6, Color("20202a"))
		ci.draw_rect(Rect2(4, -20, 13, 8), col)   # little helmet in the player's colour
		ci.draw_circle(Vector2(10, -13), 9.0, col)
		ci.draw_set_transform(Vector2.ZERO)
		if b.wait <= 0.0: ci.draw_circle(p + Vector2(0, 32), 8.0, Color("ffb71f"))
		Minigame.text(ci, p + Vector2(0, 54), Players.NAMES[i], 22, col)
