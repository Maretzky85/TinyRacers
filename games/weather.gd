extends Node2D
## Rain (slippery, puddles, thunder) or snow (drifty, tyre tracks). racers.gd sets `race` and `kind` before add_child.
## Drawn on the HUD side with overlay(ci); the ground part is a child of the world.
var race
var kind := "rain"         # "rain" | "snow"
var grip := 0.72           # multiplies every car's grip
var drops: Array = []      # screen space {p, z}
var rings: Array = []      # world space {p, t}
var tracks: Array = []     # tyre tracks in snow {a, b, t}
var bolt := 9.0            # seconds since the last lightning
var next_bolt := 7.0
var t := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 5
	grip = 0.72 if kind == "rain" else 0.62
	for i in (130 if kind == "rain" else 110) / (3 if Opt.on("light") else 1):
		drops.append({"p": Vector2(_rng.randf_range(0, 1920), _rng.randf_range(0, 1080)), "z": _rng.randf_range(0.5, 1.0)})
	Painter.make(self, _draw_ground, 1)

func step(dt: float) -> void:
	t += dt
	bolt += dt
	for r in rings: r.t += dt
	rings = rings.filter(func(r): return r.t < 0.5)
	if kind == "rain":
		var v: Rect2 = race._view()
		for k in 2: rings.append({"p": v.position + Vector2(randf(), randf()) * v.size, "t": 0.0})
		next_bolt -= dt
		if next_bolt <= 0.0:
			next_bolt = randf_range(9.0, 16.0)
			bolt = 0.0
			Sfx.play("boom", -14, 0.45)
		for i in race.n:   # spray
			var c: Car = race.cars[i]
			if _down(i) and c.vel.length() > 260.0 and randf() < 0.3:
				race._puff(c.position - Vector2.from_angle(c.heading) * 26.0, 1, Color(0.8, 0.9, 1.0, 0.45), 60)
	else:
		for i in race.n:
			var c: Car = race.cars[i]
			if not _down(i) or c.vel.length() < 60.0: continue
			var side := Vector2.from_angle(c.heading).orthogonal() * 13.0
			for s in [side, -side]: tracks.append({"a": c.position + s, "b": c.position + s - c.vel * dt * 1.1, "t": t})
			if c.slip() > 120.0 and randf() < 0.4: race._puff(c.position, 1, Color(1, 1, 1, 0.8), 90)
		while tracks.size() > 1100: tracks.pop_front()

func _down(i: int) -> bool:
	return race.cars[i].alive and not race.away[i] and race.fall_t[i] <= 0.0 and race.alt[i] <= 0.0

func reset() -> void:
	tracks.clear()
	rings.clear()

func _draw_ground(ci: Node2D) -> void:
	var v: Rect2 = race._view().grow(60.0)
	if kind == "rain":
		ci.draw_rect(v, Color(0.12, 0.2, 0.34, 0.2))
		for r in rings:
			var k: float = r.t / 0.5
			ci.draw_arc(r.p, 4.0 + 17.0 * k, 0, TAU, 14, Color(0.85, 0.94, 1.0, 0.55 * (1.0 - k)), 2.5)
		return
	ci.draw_rect(v, Color(0.95, 0.98, 1.0, 0.34))
	if tracks.is_empty(): return
	var seg := PackedVector2Array()
	for q in tracks:
		if v.has_point(q.a): seg.append_array([q.a, q.b])
	if not seg.is_empty(): ci.draw_multiline(seg, Color(0.34, 0.38, 0.48, 0.5), 7.0)

func overlay(ci: CanvasItem) -> void:
	var cam: Vector2 = race.cam.position * race.cam.zoom.x
	var tm: float = race.clock
	if kind == "rain":
		var seg := PackedVector2Array()
		for d in drops:
			var p := Vector2(fposmod(d.p.x - cam.x * d.z - tm * 260.0 * d.z, 1980.0) - 30.0, fposmod(d.p.y - cam.y * d.z + tm * 1700.0 * d.z, 1160.0) - 40.0)
			seg.append_array([p, p + Vector2(-9, 58) * d.z])
		ci.draw_multiline(seg, Color(0.82, 0.92, 1.0, 0.34), 2.5)
		if bolt < 0.7:   # one soft, slow flash of distant lightning
			ci.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.9, 0.94, 1.0, 0.24 * sin(clampf(bolt / 0.7, 0.0, 1.0) * PI)))
		return
	for d in drops:
		var x: float = d.p.x - cam.x * d.z * 0.8 + sin(tm * 1.3 + d.p.y) * 34.0
		var y: float = d.p.y - cam.y * d.z * 0.8 + tm * 120.0 * d.z
		ci.draw_circle(Vector2(fposmod(x, 1960.0) - 20.0, fposmod(y, 1120.0) - 20.0), 3.0 + 5.0 * d.z, Color(1, 1, 1, 0.8))
