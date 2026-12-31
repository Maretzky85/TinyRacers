extends ArenaGame
## BALLOON BATTLE: a needle on the nose, three balloons on the tail. Every balloon you pop is a point, a balloon of the
## leader is worth two. Nobody is ever out: whoever has lost all three gets new ones after a moment.
const ARENA = Rect2(70, 175, 1780, 845)
const SCALE = 1.35
const CAR_R = 31.0
const BALLOON_R = 23.0
const OBST = [                 # [pos, radius, look]
	[Vector2(960, 598), 112.0, "cake"], [Vector2(490, 430), 70.0, "gift"], [Vector2(1430, 766), 70.0, "gift"],
	[Vector2(490, 766), 56.0, "cup"], [Vector2(1430, 430), 56.0, "cup"]]
const SPAWNS = [Vector2(200, 300), Vector2(1720, 900), Vector2(1720, 300), Vector2(200, 900)]
const DASH_CD = 2.0
const SAFE = 1.4               # after a pop nobody can take the next one at once
const REFILL = 3.0
const TIME = 75.0
const PERSONA = [[0.06, 0.8], [0.16, 0.6], [0.26, 0.5], [0.12, 0.35]]   # wobble, how often it dashes

var ps: Array = []
var target := 12
var left := TIME
var golden := false
var gold := {}                 # the golden balloon that drifts by: {pos, vel, t}
var gold_t := 9.0
var ranking: Array = []

func _ready() -> void:
	build()
	left = 50.0 if opts.has("rounds") else float(opts.get("time", TIME))
	target = 99 if not opts.has("target") else int(str(opts.target))
	still(_draw_table)
	Painter.make(world, _draw_under, 0)
	Painter.make(world, _draw_over, 6)
	Painter.make(self, _draw_hud, 20)
	var who := PERSONA.duplicate()
	who.shuffle()
	for i in n:
		var c := Car.new()
		c.max_speed = 500.0
		c.accel = 1050.0
		c.grip = 5.0
		c.turn_rate = 4.6
		world.add_child(c)
		c.setup(i, SPAWNS[i], ((ARENA.get_center() as Vector2) - SPAWNS[i]).angle())
		c.scale = Vector2.ONE * SCALE
		c.z_index = 3
		var p := {"car": c, "pts": 0, "b": [], "safe": 0.0, "refill": 0.0, "cd": 0.0, "dash": 0.0, "per": who[i % 4], "wob": 0.0, "think": 0.0}
		ps.append(p)
		_fill(p)
	Sfx.play_music("race")
	count_down(2.1)

func _fill(p: Dictionary) -> void:
	p.b = []
	for k in 3: p.b.append({"pos": p.car.position, "slot": k, "s": 0.0})
	p.refill = 0.0
	p.safe = SAFE

func _side_points(i: int) -> int:
	if not teams: return ps[i].pts
	var s := 0
	for j in n:
		if mates(i, j): s += ps[j].pts
	return s

## Alone (or as a team) in front?
func _leads(i: int) -> bool:
	var mine := _side_points(i)
	if mine == 0: return false
	for j in n:
		if not mates(i, j) and _side_points(j) >= mine: return false
	return true

func counting(dt: float) -> void:
	_float(dt)

func step(dt: float) -> void:
	match state:
		"play":
			var was := left
			left -= dt
			if left < 5.0 and left > 0.0 and int(was) != int(left): Sfx.play("beep", -4, 1.3)
			_cars(dt)
			_float(dt)
			_needles()
			_gold(dt)
			_check_end()
		"end":
			_float(dt)
			if t > 2.2: finish(ranking)

func _check_end() -> void:
	var order := range(n)
	order.sort_custom(func(a, b):
		if _side_points(a) != _side_points(b): return _side_points(a) > _side_points(b)
		if not mates(a, b): return Players.team(a) < Players.team(b)
		return ps[a].pts > ps[b].pts if ps[a].pts != ps[b].pts else a < b)
	var tied := n > 1 and not _leads(order[0])
	if _side_points(order[0]) < target and left > 0.0: return
	if tied and left > -20.0:
		if left <= 0.0 and not golden:
			golden = true
			announce(Vector2(960, 330), "NEXT ONE IN FRONT WINS!", Color("ffcf3a"), 90, 2.0)
		return
	ranking = order
	state = "end"
	t = 0.0
	Sfx.play("win")
	burst(ps[order[0]].car.position, 60, Players.COLORS[order[0]], 520.0)

# ---------------------------------------------------------------- cars
func _cars(dt: float) -> void:
	for i in n:
		var p: Dictionary = ps[i]
		var c: Car = p.car
		p.safe = maxf(0.0, p.safe - dt)
		p.cd = maxf(0.0, p.cd - dt)
		p.dash = maxf(0.0, p.dash - dt)
		if p.b.is_empty():
			p.refill += dt
			if p.refill >= REFILL * (0.4 if Players.princess(i) else 1.0):
				_fill(p)
				Sfx.play("pick", -4)
		var inp: Dictionary = _bot(i, p, dt) if Players.is_bot(i) else Players.drive_input(i, c.heading)
		if inp.item and p.cd <= 0.0:
			p.cd = DASH_CD
			p.dash = 0.35
			c.boost_t = 0.28
			Sfx.play("boost", -6, randf_range(0.95, 1.1))
		if p.dash > 0.0 and randf() < 0.6: burst(c.position, 1, Players.COLORS[i].lightened(0.5), 50.0)
		c.drive(dt, inp.turn, inp.throttle)
		var box := ARENA.grow(-CAR_R)
		var q := c.position.clamp(box.position, box.end)
		if q != c.position:
			var nn := (q - c.position).normalized()
			c.vel -= nn * minf(0.0, c.vel.dot(nn)) * 1.4
			c.position = q
		for o in OBST:
			var hard := c.hit_static(o[0], o[0], o[1] + CAR_R - Car.RADIUS)
			if hard > 160.0: Sfx.play("bump", clampf(hard / 120.0 - 10.0, -10.0, -2.0))
	for a in n:
		for b in range(a + 1, n):
			var hard := Car.collide(ps[a].car, ps[b].car, 1.0, SCALE)
			if hard > 140.0: Sfx.play("bump", clampf(hard / 120.0 - 10.0, -10.0, 0.0))

## Balloons hang behind the car and swing after it.
func _float(dt: float) -> void:
	for i in n:
		var c: Car = ps[i].car
		var fwd := Vector2.from_angle(c.heading)
		for b in ps[i].b:
			b.s = move_toward(b.s, 1.0, 2.5 * dt)
			var spot: Vector2 = c.position - fwd * (82.0 if b.slot == 1 else 62.0) + fwd.orthogonal() * (b.slot - 1) * 34.0
			b.pos = (b.pos as Vector2).lerp(spot, 1.0 - exp(-13.0 * dt))

func _tip(i: int) -> Vector2:
	return ps[i].car.position + Vector2.from_angle(ps[i].car.heading) * 62.0

func _needles() -> void:
	for i in n:
		var tip := _tip(i)
		if not gold.is_empty() and tip.distance_to(gold.pos) < 44.0:
			ps[i].pts += 3
			_bang(gold.pos, Color("ffcf3a"), "+3", i)
			gold = {}
		for j in n:
			var q: Dictionary = ps[j]
			if mates(i, j) or q.safe > 0.0: continue
			for b in q.b:
				if tip.distance_to(b.pos) > BALLOON_R + (20.0 if Players.princess(i) else 9.0): continue
				var worth := 2 if _leads(j) else 1
				ps[i].pts += worth
				q.b.erase(b)
				q.safe = SAFE * (2.6 if Players.princess(j) else 1.7 if Players.roster[j].get("charm", false) else 1.0)
				_bang(b.pos, Players.COLORS[j], "+%d" % worth, i)
				if q.b.is_empty(): announce(q.car.position + Vector2(0, 70), "ALL GONE!", Players.COLORS[j], 44)
				break

func _bang(at: Vector2, col: Color, s: String, by: int) -> void:
	Sfx.play("pop", 2, randf_range(0.9, 1.15))
	shake = maxf(shake, 5.0)
	burst(at, 22, col, 420.0)
	announce(at + Vector2(0, -36), s, Players.COLORS[by].lightened(0.15), 66)

func _gold(dt: float) -> void:
	if gold.is_empty():
		gold_t -= dt
		if gold_t <= 0.0:
			gold_t = randf_range(10.0, 15.0)
			var y := randf_range(300.0, 900.0)
			var s := 1.0 if randf() < 0.5 else -1.0
			gold = {"pos": Vector2(960.0 - s * 1010.0, y), "vel": Vector2(s * 170.0, 0), "t": 0.0}
			Sfx.play("pick", -4, 0.8)
		return
	gold.t += dt
	gold.pos += (gold.vel + Vector2(0, sin(gold.t * 1.7) * 90.0)) * dt
	if absf(gold.pos.x - 960.0) > 1020.0: gold = {}

func _bot(i: int, p: Dictionary, dt: float) -> Dictionary:
	var c: Car = p.car
	p.think -= dt
	if p.think <= 0.0:
		p.think = randf_range(0.25, 0.6)
		p.wob = randf_range(-1.0, 1.0) * float(p.per[0])
	var go := ARENA.get_center()
	var best := INF
	for j in n:
		if mates(i, j) or ps[j].b.is_empty(): continue
		var q: Car = ps[j].car
		var at := Vector2.ZERO
		for b in ps[j].b: at += b.pos / float(ps[j].b.size())
		at += q.vel * clampf(c.position.distance_to(at) / 900.0, 0.0, 0.4)
		var d: float = c.position.distance_to(at) + ps[j].safe * 160.0 - (120.0 if _leads(j) else 0.0)
		if d < best:
			best = d
			go = at
	if not gold.is_empty() and c.position.distance_to(gold.pos) < best + 100.0: go = gold.pos + gold.vel * 0.25
	var to := go - c.position
	for o in OBST:   # round the things on the table
		var v: Vector2 = o[0] - c.position
		var ahead := v.dot(to.normalized())
		var miss := v.dot(to.normalized().orthogonal())
		if ahead > 0.0 and ahead < minf(300.0, to.length() + 40.0) and absf(miss) < o[1] + 48.0:
			to = to.normalized().rotated((-1.0 if miss > 0.0 else 1.0) * 0.9) * to.length()
			break
	to = to.rotated(p.wob)
	var lined := Vector2.from_angle(c.heading).dot(to.normalized()) > 0.96 and to.length() < 330.0
	return Players.point_at(to.normalized(), c.heading, lined and randf() < 3.0 * float(p.per[1]) * dt)

# ---------------------------------------------------------------- drawing
func _draw_table(ci: Node2D) -> void:
	ci.draw_rect(Rect2(-60, -60, 2040, 1200), Color("7b4fa0"))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("ffe9f1")
	sb.border_color = Color("ff9cc2")
	sb.set_border_width_all(16)
	sb.set_corner_radius_all(40)
	ci.draw_style_box(sb, ARENA.grow(20))
	var cols := [Color("ffd23c"), Color("7fd6ff"), Color("ff9cc2"), Color("a8e05a"), Color("c9a4ff")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for k in 230:   # confetti
		var p := Vector2(rng.randf_range(ARENA.position.x + 15, ARENA.end.x - 15), rng.randf_range(ARENA.position.y + 15, ARENA.end.y - 15))
		var d := Vector2.from_angle(rng.randf() * TAU) * 7.0
		ci.draw_line(p - d, p + d, Color(cols[k % 5], 0.55), 6.0)
	for k in 26:   # paper chain round the table
		ci.draw_arc(Vector2(60 + k * 72, 1052), 20.0, 0, TAU, 18, cols[k % 5], 7.0)
	for o in OBST:
		var p: Vector2 = o[0]
		var r: float = o[1]
		ci.draw_circle(p + Vector2(9, 16), r + 4.0, Color(0.3, 0.1, 0.3, 0.22))
		match o[2]:
			"cake":
				ci.draw_circle(p, r, Color("e8edf3"))
				ci.draw_circle(p, r - 13.0, Color("ff8fb8"))
				ci.draw_circle(p, r - 24.0, Color("fff1f6"))
				for k in 14: ci.draw_circle(p + Vector2.from_angle(k * TAU / 14.0) * (r - 24.0), 10.0, Color("ff5f8f") if k % 2 else Color.WHITE)
				for k in 5:
					var q := p + Vector2.from_angle(k * TAU / 5.0) * 40.0
					ci.draw_line(q, q + Vector2(0, -26), cols[k], 8.0)
					ci.draw_circle(q + Vector2(0, -33), 8.0, Color("ffb03a"))
					ci.draw_circle(q + Vector2(0, -31), 4.0, Color("fff3a8"))
			"gift":
				var w := r * 0.86
				CarModels.box(ci, Rect2(p - Vector2.ONE * w, Vector2.ONE * w * 2.0), Color("3f9fe0") if p.x < 960.0 else Color("41b86a"), 14)
				for v in [Vector2(w, 0), Vector2(0, w)]: ci.draw_line(p - v, p + v, Color("ffe08a"), 20.0)
				for s in [-1.0, 1.0]: ci.draw_arc(p + Vector2(s * 17.0, -6), 15.0, 0, TAU, 20, Color("ffcf3a"), 8.0)
			"cup":
				ci.draw_circle(p, r, Color.WHITE)
				ci.draw_circle(p, r - 7.0, Color("ff7a5e"))
				ci.draw_circle(p, r - 13.0, Color("ffa94a"))
				for k in 5: ci.draw_circle(p + Vector2.from_angle(k * 2.1) * (r * 0.42), 5.0, Color(1, 1, 1, 0.6))
				ci.draw_line(p, p + Vector2(38, -62), Color("e0486a"), 11.0)
				ci.draw_line(p + Vector2(8, -13), p + Vector2(32, -52), Color.WHITE, 3.0)

func _balloon(ci: Node2D, at: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(at, r + 2.5, col.darkened(0.45))
	ci.draw_circle(at, r, col)
	ci.draw_circle(at + Vector2(-0.35, -0.38) * r, r * 0.25, Color(1, 1, 1, 0.75))

func _draw_under(ci: Node2D) -> void:
	for i in n:
		var p: Dictionary = ps[i]
		var c: Car = p.car
		var col: Color = Players.TEAM_COL[Players.team(i)] if teams else Players.COLORS[i]
		ci.draw_circle(c.position, 46.0, Color(col, 0.25))
		ci.draw_arc(c.position, 46.0, 0, TAU, 36, col, 5.0)
		if p.cd > 0.0: ci.draw_arc(c.position, 53.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - p.cd / DASH_CD), 28, Color(0.3, 0.2, 0.4, 0.8), 4.0)
		var fwd := Vector2.from_angle(c.heading)
		ci.draw_line(c.position + fwd * 30.0, _tip(i), Color("4a4c56"), 13.0)   # the needle
		ci.draw_line(c.position + fwd * 30.0, _tip(i), Color("ffffff"), 6.0)
		for b in p.b: ci.draw_line(c.position - fwd * 28.0, b.pos, Color(0.25, 0.2, 0.3, 0.7), 2.5)

func _draw_over(ci: Node2D) -> void:
	if teams: Players.team_marks(ci, ps.map(func(p): return p.car.position), 1.3, state == "count")
	for i in n:
		var p: Dictionary = ps[i]
		var c: Car = p.car
		var blink: bool = p.safe > 0.0 and int(clock * 10.0) % 2 == 0
		for b in p.b: _balloon(ci, b.pos, BALLOON_R * b.s, Players.COLORS[i].lightened(0.55 if blink else 0.08))
		if p.b.is_empty():   # the pump is running
			ci.draw_arc(c.position, 62.0, -PI * 0.5, -PI * 0.5 + TAU * p.refill / REFILL, 32, Color.WHITE, 9.0)
			ci.draw_arc(c.position, 62.0, -PI * 0.5, -PI * 0.5 + TAU * p.refill / REFILL, 32, Players.COLORS[i], 5.0)
		if Players.princess(i): Players.tiara(ci, c.position + Vector2(0, -100.0 if _leads(i) else -62.0))
		if _leads(i) and state != "count":
			var q := c.position + Vector2(0, -66.0 - 5.0 * absf(sin(clock * 5.0)))
			ci.draw_colored_polygon(PackedVector2Array([q + Vector2(-20, 11), q + Vector2(-23, -11), q + Vector2(-10, -1), q + Vector2(0, -17), q + Vector2(10, -1), q + Vector2(23, -11), q + Vector2(20, 11)]), Color("ffb300"))
		if state == "count" or not Players.is_bot(i) and t < 5.0 and left > TIME - 6.0: Minigame.text(ci, c.position + Vector2(0, 94 if teams else 76), Players.NAMES[i], 28, Players.COLORS[i])
	if not gold.is_empty():
		ci.draw_line(gold.pos + Vector2(0, 30), gold.pos + Vector2(sin(clock * 4.0) * 12.0, 92), Color(0.25, 0.2, 0.3, 0.7), 3.0)
		_balloon(ci, gold.pos, 34.0 + 2.0 * sin(clock * 6.0), Color("ffc928"))
		Minigame.text(ci, gold.pos + Vector2(0, 2), "3", 36)
	draw_puffs(ci)

func _draw_hud(ci: Node2D) -> void:
	ci.draw_rect(Rect2(870, 0, 180, 96), Color(0.07, 0.06, 0.13, 0.85))
	Minigame.text(ci, Vector2(960, 47), "GOLD" if golden else str(maxi(0, ceili(left))), 48 if golden else 64, Color("ffcf3a") if golden else Color("ff8a5c") if left < 10.0 else Color.WHITE)
	for i in n:
		var o := Vector2([30, 440, 1090, 1500][i], 14)
		var col: Color = Players.COLORS[i]
		ci.draw_rect(Rect2(o, Vector2(390, 110)), Color(0.07, 0.06, 0.13, 0.88))
		ci.draw_rect(Rect2(o, Vector2(390, 110)), Players.TEAM_COL[Players.team(i)] if teams else col, false, 6.0)
		Minigame.text(ci, o + Vector2(130, 36), Players.NAMES[i], 36, col)
		if teams: Players.team_sign(ci, o + Vector2(30, 78), Players.team(i), 17.0)
		for k in 3: _balloon(ci, o + Vector2(88 + k * 42, 80), 14.0, col if k < ps[i].b.size() else Color("4a4668"))
		Minigame.text(ci, o + Vector2(305, 56), str(ps[i].pts), 76, col)
	if teams:
		for k in 2:
			var i := range(n).filter(func(q): return Players.team(q) == k)[0] as int
			Minigame.text(ci, Vector2(480 if k == 0 else 1440, 150), "%s  %d" % [Players.TEAM_NAME[k], _side_points(i)], 44, Players.TEAM_COL[k])
	draw_pops(ci)
	if state == "count":
		Minigame.text(ci, Vector2(960, 330), "BALLOON BATTLE", 120, Color("ffe66b"))
		Minigame.text(ci, Vector2(960, 860), "Pop their balloons with your needle.  Button: dash", 50)
		Minigame.text(ci, Vector2(960, 930), "A balloon of the leader counts double", 38, Color("ffe66b"))
		Minigame.text(ci, Vector2(960, 598), str(3 - mini(2, int(t / 0.7))), 180)
	elif state == "end":
		var w: int = ranking[0]
		Minigame.text(ci, Vector2(960, 420), (Players.TEAM_NAME[Players.team(w)] if teams else Players.NAMES[w]) + " WINS!", 140, Players.TEAM_COL[Players.team(w)] if teams else Players.COLORS[w])

# ---------------------------------------------------------------- the menu's photo, see arena_game.gd
func photo_view() -> Array: return [Vector2(960, 600), 900.0]

func draw_photo(ci: Node2D) -> void:
	_draw_table(ci)

func draw_toys(ci: Node2D, base: Transform2D, t: float) -> void:
	for k in 4:
		var p: Vector2 = [Vector2(740, 500), Vector2(1160, 675), Vector2(1170, 500), Vector2(765, 680)][k] + Vector2(26 * sin(t * 1.3 + k), 20 * cos(t * 1.1 + k * 2.0))
		var a := (Vector2(960, 600) - p).angle() + 0.3 * sin(t + k)
		var fwd := Vector2.from_angle(a)
		ci.draw_set_transform_matrix(base)
		for q in 3:
			var b := p - fwd * 118.0 + fwd.orthogonal() * (q - 1) * 56.0 + Vector2(0, 7 * sin(t * 2.6 + q + k)) - fwd * (22.0 if q == 1 else 0.0)
			ci.draw_line(p - fwd * 34.0, b, Color(0.25, 0.2, 0.3, 0.7), 3.0)
			_balloon(ci, b, 30.0, Color(Players.PALETTE[k][1]))
		ci.draw_line(p + fwd * 40.0, p + fwd * 95.0, Color("4a4c56"), 14.0)
		ci.draw_line(p + fwd * 40.0, p + fwd * 95.0, Color.WHITE, 6.0)
		CarModels.toy(ci, base, p, a, 1.75, k, t)
