extends Minigame
## FREEZE DANCE: run over lit star tiles while the music plays, stand still when the lights go out.
const TILE = 140.0
const COLS = 12
const ROWS = 6
const FLOOR = Rect2(120, 200, 1680, 840)
const R = 44.0
const SPEED = 440.0
const TOTAL = 48.0          # the last freeze starts before this
const GRACE = 0.35
const STILL = 0.3           # stick deflection that counts as moving
const PENALTY = 3
const GOLD = 3
const STARS = 7
const SHOVE_CD = 1.0
const SHOVE_REACH = 135.0

var bg: Node2D
var actors: Node2D
var hud: Node2D
var ps: Array = []
var stars: Array = []       # {cell, gold, t, life}
var plan: Array = []        # {kind, len, fake}
var pi_ := 0
var phase := "ready"        # ready, music, freeze, end, win
var t := 0.0
var clock := 0.0
var left := 0.0
var fake_t := -1.0          # running fake-out
var dark := 0.0             # 0 party .. 1 lights out
var star_t := 0.0
var gold_t := 5.0
var last_beep := 99
var bits: Array = []        # confetti
var notes: Array = []       # floating texts
var flash: Dictionary = {}  # tile cell -> [time, colour]
var rank: Array = []
var shake := 0.0
var warm := false

class Dancer:
	var i := 0
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO    # own movement
	var push := Vector2.ZERO   # shoves
	var face := Vector2.DOWN
	var score := 0
	var oops := 0
	var last := 0.0            # when the score last changed
	var trip := 0.0
	var trip_side := 1.0
	var cd := 0.0
	var lunge := 0.0
	var hop := 0.0
	var slips := 0             # penalties in this freeze
	# bot brain
	var skill := 1.0
	var react := 0.0
	var wake := 0.0
	var spook := 0.0
	var goal := Vector2.ZERO
	var think := 0.0

func _ready() -> void:
	bg = _layer(_draw_floor)
	actors = _layer(_draw_actors)
	hud = _layer(_draw_hud)
	var spots := [Vector2(500, 420), Vector2(1420, 420), Vector2(500, 860), Vector2(1420, 860)]
	spots.shuffle()
	for i in n:
		var d := Dancer.new()
		d.i = i
		d.pos = spots[i % 4]
		d.goal = d.pos
		d.skill = randf_range(0.86, 0.98)
		ps.append(d)
	_make_plan()
	for k in STARS:
		_add_star(false)

func _layer(f: Callable) -> Node2D:
	var l := Node2D.new()
	l.draw.connect(f)
	add_child(l)
	return l

func _make_plan() -> void:
	var sum := 0.0
	var faked := false
	while sum < TOTAL - 4.0:
		var m := randf_range(2.5, 7.0)
		if sum == 0.0: m = randf_range(4.0, 6.0)
		var fake := -1.0
		if m > 4.2 and sum > 0.0 and (randf() < 0.45 or not faked and sum > 22.0):
			fake = randf_range(1.6, m - 1.6)
			faked = true
		var f := randf_range(1.2, 2.5)
		plan.append({"kind": "music", "len": m, "fake": fake})
		plan.append({"kind": "freeze", "len": f, "fake": -1.0})
		sum += m + f
	left = sum

# ---------------------------------------------------------------- logic

func _physics_process(dt: float) -> void:
	var steps := maxi(1, ceili(dt * 40.0))
	for s in steps:
		_step(dt / steps, s == 0)
	bg.queue_redraw()
	actors.queue_redraw()
	hud.queue_redraw()

func _go(p: String) -> void:
	phase = p
	t = 0.0

func _step(dt: float, first: bool) -> void:
	t += dt
	clock += dt
	shake = maxf(0.0, shake - dt * 45.0)
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake if shake > 0.0 else Vector2.ZERO
	dark = move_toward(dark, 1.0 if phase == "freeze" else 0.0, dt * (14.0 if phase == "freeze" else 6.0))
	_effects(dt)
	match phase:
		"ready":
			var c := ceili(3.0 - t / 0.75)
			if c != last_beep and c > 0:
				last_beep = c
				Sfx.play("beep")
			if t >= 2.25:
				last_beep = 99
				Sfx.play("go")
				_start_part()
		"music", "freeze":
			left = maxf(0.0, left - dt)
			var part: Dictionary = plan[pi_]
			if phase == "music":
				_stars(dt)
				if part.fake > 0.0 and t >= part.fake:
					part.fake = -1.0
					fake_t = 0.75
					Sfx.play("bump", -4, 0.6)
					for d: Dancer in ps:      # some bots fall for it
						d.spook = randf_range(0.3, 0.8) if randf() < 0.6 else 0.0
			if fake_t > 0.0:
				fake_t -= dt
				if fake_t <= 0.0:
					notes.append({"pos": Vector2(960, 620), "s": "JUST KIDDING!", "t": 0.0, "col": Color("ff7ad9"), "size": 130})
			for d: Dancer in ps:
				_move(d, dt, first)
			_bodies()
			if t >= part.len:
				pi_ += 1
				if pi_ < plan.size():
					_start_part()
				else:
					_go("end")
					Sfx.play_music("")
					Sfx.play("go", 0.0, 0.7)
					rank = range(n)
					rank.shuffle()
					rank.sort_custom(_better)
		"end":
			if t > 1.0:
				_go("win")
				Sfx.play("win")
				ps[rank[0]].hop = 1.0
		"win":
			if randf() < dt * 22.0:
				_burst(Vector2(randf_range(150, 1770), randf_range(60, 400)), Players.COLORS[randi() % 4], 5)
			if t > 2.0:
				finish(rank)

func _better(a: int, b: int) -> bool:
	var x: Dancer = ps[a]
	var y: Dancer = ps[b]
	if x.score != y.score: return x.score > y.score
	if x.oops != y.oops: return x.oops < y.oops
	return x.last < y.last      # who got there first

func _start_part() -> void:
	_go(plan[pi_].kind)
	if phase == "music":
		Sfx.play_music("dance")
		for d: Dancer in ps:
			d.wake = randf_range(0.12, 0.4)
	else:
		Sfx.play_music("")
		Sfx.play("boom", -4, 1.5)
		shake = 7.0
		fake_t = -1.0
		for d: Dancer in ps:
			d.slips = 0
			d.react = clampf(randfn(0.25, 0.07), 0.12, 0.5)
			if randf() < 0.13: d.react = randf_range(0.4, 0.75)

func _effects(dt: float) -> void:
	for k in range(bits.size() - 1, -1, -1):
		var b: Dictionary = bits[k]
		b.life -= dt
		b.vel.y += 900.0 * dt
		b.pos += b.vel * dt
		if b.life <= 0.0: bits.remove_at(k)
	for k in range(notes.size() - 1, -1, -1):
		notes[k].t += dt
		if notes[k].t > 0.9: notes.remove_at(k)
	for c in flash.keys():
		flash[c][0] -= dt
		if flash[c][0] <= 0.0: flash.erase(c)

func _burst(at: Vector2, col: Color, count: int) -> void:
	for k in count:
		if bits.size() > 140: return
		bits.append({"pos": at, "vel": Vector2(randf_range(-330, 330), randf_range(-520, -120)), "life": randf_range(0.4, 0.8), "col": col, "r": randf_range(6, 12)})

func _note(at: Vector2, s: String, col: Color, size: int) -> void:
	notes.append({"pos": at, "s": s, "t": 0.0, "col": col, "size": size})

func _centre(c: Vector2i) -> Vector2:
	return FLOOR.position + (Vector2(c) + Vector2(0.5, 0.5)) * TILE

func _add_star(gold: bool) -> void:
	for tries in 30:
		var c := Vector2i(randi() % COLS, randi() % ROWS)
		var ok := true
		for s in stars:
			if s.cell == c: ok = false
		for d: Dancer in ps:
			if d.pos.distance_to(_centre(c)) < 210.0: ok = false
		if ok:
			stars.append({"cell": c, "gold": gold, "t": 0.0, "life": 5.0 if gold else randf_range(6.0, 9.0)})
			return

func _stars(dt: float) -> void:
	star_t -= dt
	gold_t -= dt
	if gold_t <= 0.0:
		gold_t = randf_range(5.0, 7.5)
		_add_star(true)
		Sfx.play("pop", -4, 1.4)
	if stars.size() < STARS and star_t <= 0.0:
		star_t = 0.3
		_add_star(false)
	for k in range(stars.size() - 1, -1, -1):
		var s: Dictionary = stars[k]
		s.t += dt
		if s.t > s.life:
			stars.remove_at(k)
			continue
		var at := _centre(s.cell)
		for d: Dancer in ps:
			if d.trip <= 0.0 and absf(d.pos.x - at.x) < TILE * 0.62 and absf(d.pos.y - at.y) < TILE * 0.62:
				var pts := GOLD if s.gold else 1
				_score(d, pts)
				_note(d.pos - Vector2(0, 130), "+%d" % pts, Color("ffd83a") if s.gold else Color.WHITE, 84 if s.gold else 60)
				_burst(at, Color("ffd83a"), 14 if s.gold else 6)
				flash[s.cell] = [0.5, Players.COLORS[d.i]]
				Sfx.play("pick", -3 if s.gold else -8, 0.8 if s.gold else randf_range(1.0, 1.2))
				stars.remove_at(k)
				break

func _score(d: Dancer, pts: int) -> void:
	d.score = maxi(0, d.score + pts)
	d.last = clock
	d.hop = 1.0

func _move(d: Dancer, dt: float, first: bool) -> void:
	d.cd = maxf(0.0, d.cd - dt)
	d.lunge = maxf(0.0, d.lunge - dt * 5.0)
	d.hop = maxf(0.0, d.hop - dt * 3.5)
	d.trip = maxf(0.0, d.trip - dt)
	var dir := Vector2.ZERO
	var press := false
	var top := SPEED
	if Players.is_bot(d.i):
		var o := _bot(d, dt)
		dir = o[0]
		press = o[1]
		top *= d.skill
	else:
		var s: Dictionary = Players.get_state(Players.roster[d.i].dev)
		dir = s.dir
		press = first and s.action_just
	if phase == "freeze":
		if t > GRACE and d.trip <= 0.0 and d.slips < 2 and (dir.length() > STILL or press):
			_stumble(d, dir)
		dir = Vector2.ZERO
		press = false
	if d.trip > 0.0:
		dir = Vector2.ZERO
		press = false
	if dir.length() > 0.2: d.face = dir.normalized()
	if press and d.cd <= 0.0: _shove(d)
	d.vel = d.vel.lerp(dir * top, 1.0 - exp(-(16.0 if phase == "freeze" else 11.0) * dt))
	d.push *= exp(-4.5 * dt)
	d.pos += (d.vel + d.push) * dt
	_clamp(d)

func _clamp(d: Dancer) -> void:
	d.pos = d.pos.clamp(FLOOR.position + Vector2(40, 130), FLOOR.end - Vector2(40, 20))

func _stumble(d: Dancer, dir: Vector2) -> void:
	d.slips += 1
	d.oops += 1
	d.trip = 0.95
	d.trip_side = 1.0 if dir.x >= 0.0 else -1.0
	_score(d, -PENALTY)
	d.hop = 0.0
	d.push += dir * 260.0
	_note(d.pos - Vector2(0, 150), "-%d" % PENALTY, Color("ff5a5a"), 100)
	Sfx.play("spin", 0.0, randf_range(0.9, 1.1))
	Sfx.play("splat", -6)
	shake = 6.0

func _shove(d: Dancer) -> void:
	d.cd = SHOVE_CD
	d.lunge = 1.0
	d.push += d.face * 260.0
	var hit := false
	for o: Dancer in ps:
		var v := o.pos - d.pos
		if o != d and v.length() < SHOVE_REACH and absf(d.face.angle_to(v)) < 1.1:
			o.push += v.normalized() * 1050.0
			_burst((o.pos + d.pos) * 0.5 - Vector2(0, 50), Color.WHITE, 6)
			hit = true
	Sfx.play("bump" if hit else "pop", 0.0 if hit else -8.0)

func _bodies() -> void:
	for x in n:
		for y in range(x + 1, n):
			var a: Dancer = ps[x]
			var b: Dancer = ps[y]
			var v := b.pos - a.pos
			var dist := v.length()
			if dist < R * 2.0:
				var nrm := v / dist if dist > 0.01 else Vector2.RIGHT
				a.pos -= nrm * (R * 2.0 - dist) * 0.5
				b.pos += nrm * (R * 2.0 - dist) * 0.5
				_clamp(a)
				_clamp(b)

func _bot(d: Dancer, dt: float) -> Array:
	if phase == "freeze":
		if t < d.react: return [(d.goal - d.pos).normalized(), false]
		return [Vector2.ZERO, false]
	if t < d.wake: return [Vector2.ZERO, false]
	if d.spook > 0.0 and fake_t < 0.55:
		d.spook -= dt
		return [Vector2.ZERO, false]
	d.think -= dt
	if d.think <= 0.0 or d.pos.distance_to(d.goal) < 30.0:
		d.think = randf_range(0.35, 0.8)
		var best := INF
		d.goal = FLOOR.get_center() + Vector2(randf_range(-500, 500), randf_range(-250, 250))
		for s in stars:
			var c := _centre(s.cell)
			var cost := d.pos.distance_to(c) * randf_range(0.7, 1.5) * (0.5 if s.gold else 1.0)
			if cost < best:
				best = cost
				d.goal = c
	var press := false
	if d.cd <= 0.0:
		for o: Dancer in ps:
			if o != d and o.pos.distance_to(d.pos) < 120.0 and absf(d.face.angle_to(o.pos - d.pos)) < 0.9 and randf() < dt * 1.6:
				press = true
	return [(d.goal - d.pos).normalized().rotated(sin(clock * 3.0 + d.i * 2.0) * 0.2), press]

# ---------------------------------------------------------------- drawing

## How dark the room looks right now, fake-out flicker included.
func _gloom() -> float:
	if fake_t > 0.0:
		return 0.75 if fmod(fake_t, 0.25) > 0.11 else 0.0
	return dark

func _beat() -> float:
	return fposmod(clock * 2.0, 1.0)      # ~120 bpm

func _draw_floor() -> void:
	var g := _gloom()
	var dim := 1.0 - 0.9 * g
	bg.draw_rect(Rect2(-40, -40, 2000, 1160), Color("241640").lerp(Color("04050d"), g))
	bg.draw_rect(FLOOR.grow(18), Color("0c0818"))
	bg.draw_rect(FLOOR.grow(12), Color("ff4fc3").lerp(Color("10142a"), g))
	bg.draw_rect(FLOOR, Color("140c24"))
	var step := int(clock * 2.0)
	for x in COLS:
		for y in ROWS:
			var c := Vector2i(x, y)
			var hue := fposmod(float((x * 3 + y * 5 + step * ((x + y) % 3 + 1)) % 11) / 11.0, 1.0)
			var col := Color.from_hsv(hue, 0.66, 0.5 + 0.14 * (1.0 - _beat()))
			if g > 0.0: col = col.lerp(Color("0d1230"), g)
			if flash.has(c): col = col.lerp(flash[c][1], minf(1.0, flash[c][0] * 2.5) * dim)
			bg.draw_rect(Rect2(FLOOR.position + Vector2(c) * TILE + Vector2(4, 4), Vector2(TILE - 8, TILE - 8)), col)
	for s in stars:
		_draw_star(s, g)
	if g < 0.5:      # sweeping party lights
		for k in 4:
			var a := sin(clock * (0.9 + 0.23 * k) + k * 1.7)
			var top := Vector2(260 + 466 * k, 130)
			var foot := Vector2(960 + a * 800, 950)
			var col := Color.from_hsv(fposmod(clock * 0.2 + k * 0.25, 1.0), 0.6, 1.0, 0.10)
			bg.draw_colored_polygon(PackedVector2Array([top, foot + Vector2(-130, 0), foot + Vector2(130, 0)]), col)
	if phase == "freeze":
		_zoom(bg, Vector2(960, 620), "FREEZE!", 380, lerpf(1.37, 1.0, minf(1.0, t * 6.0)), Color("7fe3ff"), Color("0b2a55"))
		for d: Dancer in ps:
			bg.draw_colored_polygon(PackedVector2Array([Vector2(d.pos.x - 24, -40), Vector2(d.pos.x + 24, -40), d.pos + Vector2(104, 0), d.pos + Vector2(-104, 0)]), Color(1, 1, 0.85, 0.16 * dark))
			bg.draw_set_transform(d.pos, 0.0, Vector2(1.0, 0.42))
			bg.draw_circle(Vector2.ZERO, 104, Color(1, 1, 0.85, 0.75 * dark))
			bg.draw_set_transform(Vector2.ZERO)

func _draw_star(s: Dictionary, g: float) -> void:
	var at := _centre(s.cell)
	var fade := minf(1.0, s.t * 5.0)
	if s.life - s.t < 1.5 and fmod(s.t, 0.3) > 0.18: fade *= 0.35
	fade *= 1.0 - 0.88 * g
	var big := 66.0 if s.gold else 46.0
	big *= 1.0 + 0.12 * (1.0 - _beat()) * (1.0 - g)
	var base := Color("fff7d0") if not s.gold else Color("ffb300")
	var half := TILE * 0.5 - 4
	bg.draw_rect(Rect2(at - Vector2(half, half), Vector2(half, half) * 2), Color(base, fade))
	_star(bg, at, big + 8, Color(0.2, 0.1, 0.25, fade))
	_star(bg, at, big, Color(Color("ffd83a") if not s.gold else Color("fffbe0"), fade))
	if s.gold and g < 0.5:
		text(bg, at + Vector2(0, 4), "3", 50, Color("ff8a00"))

func _star(ci: CanvasItem, at: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array()
	for k in 10:
		p.append(at + Vector2.from_angle(-PI / 2 + TAU * k / 10.0) * (r if k % 2 == 0 else r * 0.5))
	ci.draw_colored_polygon(p, col)

func _draw_actors() -> void:
	var order := ps.duplicate()
	order.sort_custom(func(a, b): return a.pos.y < b.pos.y)
	for d in order:
		_draw_dancer(d)
	actors.draw_set_transform(Vector2.ZERO)
	for b in bits:
		actors.draw_circle(b.pos, b.r * minf(1.0, b.life * 3.0), b.col)
	for m in notes:
		var a := minf(1.0, (0.9 - m.t) * 4.0)
		text(actors, m.pos - Vector2(0, 70.0 * m.t), m.s, m.size, Color(m.col, a), Color(0.08, 0.07, 0.12, a))

func _draw_dancer(d: Dancer) -> void:
	var w := actors
	var col: Color = Players.COLORS[d.i]
	var ink := Color("1a1426")
	var frozen := phase == "freeze"
	var moving := d.vel.length() > 60.0
	var champ: bool = phase == "win" and d.i == rank[0]
	var tempo := clock * TAU * (2.0 if moving or champ else 1.0) + d.i
	if frozen: tempo = float(d.i) * 1.9 + 1.0         # hold a silly pose
	var swing := sin(tempo)
	var up := absf(sin(tempo)) * 12.0 + sin(d.hop * PI) * 34.0
	var lean := swing * 0.12
	if d.lunge > 0.0: lean += d.face.x * 0.5 * d.lunge
	if d.trip > 0.0:       # fall over, wobble, get up
		var k := 1.0 - d.trip / 0.95
		lean = d.trip_side * (1.5 * minf(1.0, k * 5.0) * minf(1.0, (1.0 - k) * 5.0) + 0.15 * sin(clock * 40.0))
		up = 0.0
	w.draw_set_transform(d.pos, 0.0, Vector2(1.0, 0.4))
	w.draw_circle(Vector2.ZERO, 50, Color(0, 0, 0, 0.45))
	if d.cd > 0.0 and not frozen:
		w.draw_arc(Vector2.ZERO, 62, -PI / 2, -PI / 2 + TAU * (1.0 - d.cd / SHOVE_CD), 32, Color.WHITE, 9)
	else:
		w.draw_arc(Vector2.ZERO, 62, 0, TAU, 32, col, 9)
	var at := d.pos - Vector2(0, up)
	w.draw_set_transform(at, lean, Vector2(1.15, 1.15))
	var body := col.lightened(0.08)
	# legs, arms
	for sx in [-1.0, 1.0]:
		var foot := Vector2(sx * 20 + (swing * 10 if moving and not frozen else 0.0), up * 0.6 - 2)
		w.draw_line(Vector2(sx * 15, -34), foot, ink, 17)
		w.draw_circle(foot + Vector2(sx * 4, 0), 12, ink)
		var raise := sin(tempo + (PI if sx > 0 else 0.0))
		var hand := Vector2(sx * 58, -62 - raise * 34)
		if d.trip > 0.0: hand = Vector2(sx * 60, -100 + 14 * sin(clock * 30.0 + sx))
		if d.lunge > 0.3: hand = Vector2(d.face.x * 66 + sx * 14, -62 + d.face.y * 30)
		w.draw_line(Vector2(sx * 30, -60), hand, ink, 19)
		w.draw_line(Vector2(sx * 30, -60), hand, body, 10)
		w.draw_circle(hand, 13, ink)
		w.draw_circle(hand, 9, Color("fff1dc"))
	# body: one fat pill
	_pill(w, 45, ink)
	_pill(w, 39, body)
	w.draw_circle(Vector2(0, -44), 24, col.lightened(0.45))
	_hat(w, d.i, ink)
	_face(w, d, frozen, ink, champ)

func _pill(w: CanvasItem, r: float, c: Color) -> void:
	w.draw_circle(Vector2(0, -52), r, c)
	w.draw_circle(Vector2(0, -88), r, c)
	w.draw_rect(Rect2(-r, -88, r * 2, 36), c)

func _hat(w: CanvasItem, i: int, ink: Color) -> void:
	match i:
		0:      # mohawk
			for k in 5:
				var x := -24.0 + 12.0 * k
				var h := 34.0 - absf(x) * 0.5
				w.draw_colored_polygon(PackedVector2Array([Vector2(x - 11, -120), Vector2(x + 11, -120), Vector2(x, -122 - h)]), ink)
				w.draw_colored_polygon(PackedVector2Array([Vector2(x - 6, -121), Vector2(x + 6, -121), Vector2(x, -114 - h)]), Color("ffe14d"))
		1:      # afro
			for k in 7:
				w.draw_circle(Vector2.from_angle(PI + PI * k / 6.0) * 38 + Vector2(0, -106), 21, ink)
			for k in 7:
				w.draw_circle(Vector2.from_angle(PI + PI * k / 6.0) * 38 + Vector2(0, -106), 15, Color("6b3fa0"))
		2:      # party hat
			w.draw_colored_polygon(PackedVector2Array([Vector2(-34, -112), Vector2(34, -112), Vector2(0, -184)]), ink)
			w.draw_colored_polygon(PackedVector2Array([Vector2(-24, -118), Vector2(24, -118), Vector2(0, -170)]), Color("e84bd0"))
			w.draw_circle(Vector2(0, -180), 12, ink)
			w.draw_circle(Vector2(0, -180), 8, Color.WHITE)
		_:      # headphones
			w.draw_arc(Vector2(0, -90), 48, PI, TAU, 24, ink, 14)
			w.draw_arc(Vector2(0, -90), 48, PI, TAU, 24, Color.WHITE, 6)
			for sx in [-1, 1]:
				w.draw_circle(Vector2(sx * 46, -88), 18, ink)
				w.draw_circle(Vector2(sx * 46, -88), 12, Color("ff7a2f"))

func _face(w: CanvasItem, d: Dancer, frozen: bool, ink: Color, champ: bool) -> void:
	var look := Vector2(d.face.x * 6.0, d.face.y * 3.0)
	var eye := Vector2(0, -94) + look
	if d.trip > 0.0:
		for sx in [-16, 16]:
			for k in [-1, 1]:
				w.draw_line(eye + Vector2(sx - 9, -9 * k), eye + Vector2(sx + 9, 9 * k), ink, 6)
		w.draw_circle(eye + Vector2(0, 26), 11, ink)
		return
	for sx in [-16, 16]:
		w.draw_circle(eye + Vector2(sx, 0), 13 if not frozen else 15, Color.WHITE)
		w.draw_circle(eye + Vector2(sx, 0) + (look * 0.6 if not frozen else Vector2.ZERO), 7 if not frozen else 5, ink)
	if frozen:      # holding their breath
		w.draw_line(eye + Vector2(-9, 24), eye + Vector2(9, 24), ink, 6)
	elif champ:
		w.draw_circle(eye + Vector2(0, 22), 11, ink)
		w.draw_circle(eye + Vector2(0, 26), 6, Color("ff8fa0"))
	else:
		w.draw_arc(eye + Vector2(0, 16), 11, 0.3, PI - 0.3, 10, ink, 5)

func _box(r: Rect2, c: Color, rad: int, border := 0, bc := Color.WHITE) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(rad)
	sb.set_border_width_all(border)
	sb.border_color = bc
	hud.draw_style_box(sb, r)

## Animated text: one font size, scaled by the transform. A changing font size would rasterise new glyphs every frame.
func _zoom(ci: CanvasItem, pos: Vector2, s: String, size: int, zoom: float, col := Color.WHITE, outline := Color(0.08, 0.07, 0.12)) -> void:
	ci.draw_set_transform(pos, 0.0, Vector2.ONE * zoom)
	text(ci, Vector2.ZERO, s, size, col, outline)
	ci.draw_set_transform(Vector2.ZERO)

## Rasterise the big glyphs during the first frame instead of in the middle of play.
func _warm_up() -> void:
	warm = true
	var none := Color(1, 1, 1, 0)
	for w in [["FREEZE!", 380], ["GO!DANCE!", 200], ["TIME!", 260], ["REDBLUEYELLOWGREEN WINS!", 170], ["JUST KIDDING!", 130], ["-+3", 100], ["+3", 84], ["+1", 60], ["0123456789", 84], ["0123456789", 92]]:
		text(hud, Vector2(960, 540), w[0], w[1], none, none)

func _draw_hud() -> void:
	if not warm: _warm_up()
	for i in n:
		var d: Dancer = ps[i]
		var x := 30.0 + (i if i < 2 else i + 1) * 376.0
		var col: Color = Players.COLORS[i]
		_box(Rect2(x, 16, 356, 112), Color("171221"), 24, 6, col if d.trip <= 0.0 else Color.WHITE)
		text(hud, Vector2(x + 112, 72), Players.NAMES[i], 42, col)
		_zoom(hud, Vector2(x + 282, 70), str(d.score), 84, 1.0 + 0.3 * d.hop, Color("ff5a5a") if d.trip > 0.0 else Color.WHITE)
	text(hud, Vector2(960, 72), str(ceili(left)), 92)
	if phase == "freeze":      # icy frame, visible from the corner of an eye
		hud.draw_rect(Rect2(10, 10, 1900, 1060), Color(0.5, 0.89, 1.0, dark), false, 20)
	if phase == "ready":
		hud.draw_rect(Rect2(0, 300, 1920, 460), Color(0.07, 0.05, 0.12, 0.86))
		text(hud, Vector2(960, 390), "FREEZE DANCE", 110, Color("ff7ad9"))
		text(hud, Vector2(960, 500), "Grab stars!  Lights out = LET GO of everything!", 60)
		text(hud, Vector2(960, 574), "Button = shove", 46, Color("c8bfe0"))
		var u := fposmod(t, 0.75) / 0.75
		_zoom(hud, Vector2(960, 678), str(clampi(ceili(3.0 - t / 0.75), 1, 3)), 140, 1.0 - 0.28 * u)
	elif phase == "music" and t < 0.6:
		var a := 1.0 - t / 0.6
		_zoom(hud, Vector2(960, 560), "GO!" if pi_ == 0 else "DANCE!", 200, 1.0 + 0.6 * t, Color(1, 1, 1, a), Color(0.08, 0.07, 0.12, a))
	elif phase == "end":
		text(hud, Vector2(960, 560), "TIME!", 260, Color("ffc928"))
	elif phase == "win":
		hud.draw_rect(Rect2(0, 440, 1920, 240), Color(0.07, 0.05, 0.12, 0.85))
		_zoom(hud, Vector2(960, 560), "%s WINS!" % Players.NAMES[rank[0]], 170, 1.0 + 0.12 * sin(t * 9.0), Players.COLORS[rank[0]])
