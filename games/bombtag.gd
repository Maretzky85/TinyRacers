extends Minigame
## BOMB TAG: toy cars on a serving tray. Whoever holds the bomb when it blows loses a life.
const ARENA = Rect2(70, 175, 1780, 845)
const CAR_SCALE = 1.4
const RAD = 32.0
const OBST = [                 # [pos, radius, look]
	[Vector2(500, 420), 84.0, "mug"], [Vector2(1420, 775), 84.0, "mug2"],
	[Vector2(960, 598), 104.0, "donut"], [Vector2(500, 790), 66.0, "cactus"], [Vector2(1420, 405), 66.0, "orange"]]
const SPAWNS = [Vector2(200, 290), Vector2(1720, 290), Vector2(200, 905), Vector2(1720, 905)]
const INTRO = 2.4
const PLAY = 68.0              # intro + play + banner stays below the 75 s cap
const LIVES = 3
const FUSE_MIN = 6.0
const FUSE_MAX = 11.0
const NO_BACK = 0.6
const DASH_CD = 2.2
const SPEED = 520.0
const HOLDER_SPEED = 585.0
const PERSONA = [
	{"think": 0.12, "wobble": 0.08, "fear": 520.0, "dash": 0.7},
	{"think": 0.20, "wobble": 0.22, "fear": 400.0, "dash": 0.5},
	{"think": 0.26, "wobble": 0.30, "fear": 330.0, "dash": 0.8},
	{"think": 0.17, "wobble": 0.16, "fear": 620.0, "dash": 0.35}]

var world: Node2D
var under: Node2D
var top: Node2D
var hud: Node2D
var ps: Array = []
var state := "count"
var t := 0.0
var left := PLAY
var clock := 0.0
var shake := 0.0
var last_beep := -1
var holder := -1
var fuse := 0.0
var fuse_len := 1.0
var tick := 0.0
var beat := 0.0                # pulse phase
var final_bomb := false
var incoming := -1             # next holder while the bomb is dropping in
var in_t := 0.0
var in_len := 1.0
var from_i := -1               # who passed it last
var from_t := 0.0
var fx: Array = []
var pops: Array = []
var blast_t := 9.0
var blast_pos := Vector2.ZERO
var ranking: Array = []

func _ready() -> void:
	world = Node2D.new()
	add_child(world)
	_layer(world, -10, _draw_bg)
	under = _layer(world, 1, _draw_under)
	_layer(world, 2, _draw_obstacles)
	top = _layer(world, 6, _draw_top)
	hud = _layer(self, 20, _draw_hud)
	var pers := PERSONA.duplicate()
	pers.shuffle()
	for i in n:
		var car := Car.new()
		car.accel = 1050.0
		car.grip = 4.6
		car.turn_rate = 4.5
		car.max_speed = SPEED
		car.z_index = 3
		world.add_child(car)
		var pos: Vector2 = SPAWNS[i % 4]
		car.setup(i, pos, (ARENA.get_center() - pos).angle())
		car.scale = Vector2.ONE * CAR_SCALE
		ps.append({"car": car, "kb": Vector2.ZERO, "cd": 0.0, "dash": 0.0, "lives": LIVES + 2 * int(Players.princess(i)), "out_at": INF, "held": 0.0,
			"hop": 0.0, "safe": 0.0, "think": 0.0, "goal": Vector2.RIGHT, "want": false, "per": pers[i % 4]})
	Sfx.play_music("race")

func _layer(parent: Node, z: int, f: Callable) -> Node2D:
	var l := Node2D.new()
	l.z_index = z
	parent.add_child(l)
	l.draw.connect(f.bind(l))
	return l

func _physics_process(dt: float) -> void:
	if over: return
	var k := maxi(1, ceili(dt * 60.0 - 0.01))
	for i in k:
		_step(dt / k, i == 0)
		if over: return
	world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	for l in [under, top, hud]: l.queue_redraw()

func _step(dt: float, first: bool) -> void:
	t += dt
	clock += dt
	blast_t += dt
	shake = maxf(0.0, shake - shake * 6.0 * dt - 2.0 * dt)
	_update_fx(dt)
	match state:
		"count":
			var b := int(t / (INTRO / 3.0))
			if b != last_beep and b < 3:
				last_beep = b
				Sfx.play("beep")
			if t >= INTRO:
				state = "play"
				t = 0.0
				Sfx.play("go")
				_send_bomb(randi() % n, 0.9)
		"play":
			left = maxf(0.0, left - dt)
			_update_cars(dt, first)
			_update_bomb(dt)
			if state == "play" and left <= 0.0: _end()
		"end":
			_update_cars(dt, false)
			if t > 1.8: finish(ranking)

func _alive() -> Array:
	return range(n).filter(func(i): return ps[i].lives > 0)

func _end() -> void:
	state = "end"
	t = 0.0
	holder = -1
	incoming = -1
	ranking = range(n)
	ranking.sort_custom(func(a, b):        # lives, then survival time, then least time spent holding the bomb
		if ps[a].lives != ps[b].lives: return ps[a].lives > ps[b].lives
		if ps[a].out_at != ps[b].out_at: return ps[a].out_at > ps[b].out_at
		if ps[a].held != ps[b].held: return ps[a].held < ps[b].held
		return a < b)
	Sfx.play("win")
	for k in 50:
		_puff(ps[ranking[0]].car.position, Vector2.from_angle(randf() * TAU) * randf_range(80, 480), randf_range(7, 14), Players.COLORS[ranking[0]].lightened(randf() * 0.5), 1.1)

# ---------------------------------------------------------------- bomb
func _send_bomb(to: int, delay: float) -> void:
	incoming = to
	in_t = 0.0
	in_len = delay
	holder = -1

func _update_bomb(dt: float) -> void:
	from_t = maxf(0.0, from_t - dt)
	if incoming >= 0:
		in_t += dt
		if in_t >= in_len:
			_start_fuse()
			_give(incoming)
			incoming = -1
		return
	if holder < 0: return
	ps[holder].held += dt
	fuse -= dt
	beat += dt * _tick_rate()
	if beat >= 1.0:
		beat = fmod(beat, 1.0)
		var u := 1.0 - fuse / fuse_len
		Sfx.play("beep", -9.0 + 7.0 * u, 0.75 + 0.8 * u)
	if randf() < 0.6: _puff(_bomb_pos() + Vector2(24, -46), Vector2(randf_range(-60, 60), randf_range(-120, -20)), randf_range(3, 7), [Color("ffd23c"), Color("ff7a2e"), Color.WHITE].pick_random(), 0.3)
	if fuse <= 0.0: _explode()

func _tick_rate() -> float:          # beats per second: 1.4 -> 9, faster and faster
	var u := clampf(1.0 - fuse / fuse_len, 0.0, 1.0)
	return 1.4 + 7.6 * u * u

func _start_fuse() -> void:
	fuse = randf_range(FUSE_MIN, FUSE_MAX)
	if left < FUSE_MIN * 2.0 + 1.5:   # no room for another one after this
		final_bomb = true
		fuse = minf(fuse, maxf(0.5, left - 0.2))
	fuse_len = fuse
	beat = 0.0

func _give(i: int) -> void:
	holder = i
	ps[i].think = 0.0
	Sfx.play("pick", 0, 0.8)
	pops.append({"pos": ps[i].car.position + Vector2(0, -120), "s": "%s HAS IT!" % Players.NAMES[i], "t": 0.0, "c": Players.COLORS[i].lightened(0.15)})

func _explode() -> void:
	var i := holder
	var p: Dictionary = ps[i]
	var car: Car = p.car
	holder = -1
	blast_t = 0.0
	blast_pos = car.position
	shake = 24.0
	Sfx.play("boom", 2)
	p.lives -= 1
	car.immune_t = 0.0
	car.boost_t = 0.0
	car.spin(1.1)
	p.kb = Vector2.from_angle(randf() * TAU) * 260.0
	p.hop = 1.1
	p.safe = 2.8
	pops.append({"pos": car.position + Vector2(0, -70), "s": "BOOM!" if p.lives > 0 else "%s IS OUT!" % Players.NAMES[i], "t": 0.0, "c": Color("ffd23c")})
	for k in 60: _puff(car.position, Vector2.from_angle(randf() * TAU) * randf_range(80, 700), randf_range(10, 30), [Color("ffd23c"), Color("ff7a2e"), Color("fff4dc"), Color("55505e")].pick_random(), randf_range(0.4, 0.9))
	for j in n:                       # the blast throws the others about, no harm done
		if j == i: continue
		var d: Vector2 = ps[j].car.position - car.position
		if d.length() < 330.0: ps[j].kb += d.normalized() * (330.0 - d.length()) * 2.2
	if p.lives <= 0:
		p.out_at = PLAY - left
		car.modulate = Color(1, 1, 1, 0.38)
	var alive := _alive()
	if alive.size() <= 1 or final_bomb or left <= 3.0:
		_end()
		return
	var next := alive.filter(func(j): return j != i)
	# usually one of the players with most lives: quiet catch-up
	var most := 0
	for j in next: most = maxi(most, ps[j].lives)
	var rich := next.filter(func(j): return ps[j].lives == most)
	_send_bomb((rich if randf() < 0.65 else next).pick_random(), 1.4)

func _bomb_pos() -> Vector2:
	if holder >= 0: return ps[holder].car.position + Vector2(0, -30)
	if incoming >= 0:
		var u := clampf(in_t / in_len, 0.0, 1.0)
		var to: Vector2 = ps[incoming].car.position + Vector2(0, -30)
		return ARENA.get_center().lerp(to, u * u) - Vector2(0, sin(u * PI) * 160.0)
	return Vector2(-500, -500)

# ---------------------------------------------------------------- cars
func _update_cars(dt: float, first: bool) -> void:
	for i in n:
		var p: Dictionary = ps[i]
		var car: Car = p.car
		p.cd = maxf(0.0, p.cd - dt)
		p.dash = maxf(0.0, p.dash - dt)
		p.safe = maxf(0.0, p.safe - dt)
		if p.hop > 0.0:
			p.hop -= dt
			if p.hop <= 0.0: _respawn(p)
		var inp := {"turn": 0.0, "throttle": 0.0, "item": false}
		if state == "play":
			if Players.is_bot(i): inp = _bot(i, p, car, dt)
			else: inp = Players.drive_input(i, car.heading)
		if inp.item and p.cd <= 0.0 and car.spin_t <= 0.0 and (first or Players.is_bot(i)):
			p.cd = DASH_CD
			p.dash = 0.32
			car.boost_t = 0.28
			var f := Vector2.from_angle(car.heading)
			car.vel = f * maxf(car.vel.dot(f) + 220.0, 560.0)
			Sfx.play("boost", -7)
		if p.dash > 0.0 and p.lives > 0: _puff(car.position - Vector2.from_angle(car.heading) * 34, Vector2(randf_range(-40, 40), randf_range(-40, 40)), randf_range(7, 14), Players.COLORS[i].lightened(0.5), 0.3)
		car.max_speed = HOLDER_SPEED if holder == i else SPEED
		car.drive(dt, inp.turn, inp.throttle)
		car.position += p.kb * dt
		p.kb *= exp(-3.5 * dt)
		_walls(p, car)
	for a in n:
		for b in range(a + 1, n):
			_touch(a, b)

func _respawn(p: Dictionary) -> void:
	## Hop to the free corner farthest from everybody.
	var car: Car = p.car
	var best := SPAWNS[0] as Vector2
	var bd := -1.0
	for s in SPAWNS:
		var d := INF
		for q in ps:
			if q != p and q.lives > 0: d = minf(d, s.distance_to(q.car.position))
		if d > bd:
			bd = d
			best = s
	for k in 10: _puff(car.position, Vector2.from_angle(randf() * TAU) * 120, 12, Color(1, 1, 1, 0.8), 0.4)
	car.position = best
	car.vel = Vector2.ZERO
	p.kb = Vector2.ZERO
	car.heading = (ARENA.get_center() - best).angle()
	Sfx.play("pop")
	for k in 12: _puff(best, Vector2.from_angle(randf() * TAU) * 160, 12, Color(1, 1, 1, 0.8), 0.5)

func _walls(p: Dictionary, car: Car) -> void:
	var a := ARENA.position + Vector2(RAD, RAD)
	var b := ARENA.end - Vector2(RAD, RAD)
	var hit := 0.0
	for ax in 2:
		var s := 0.0
		if car.position[ax] < a[ax]: s = 1.0
		elif car.position[ax] > b[ax]: s = -1.0
		if s == 0.0: continue
		car.position[ax] = clampf(car.position[ax], a[ax], b[ax])
		if car.vel[ax] * s < 0.0:
			hit = maxf(hit, absf(car.vel[ax]))
			car.vel[ax] *= -0.45
		if p.kb[ax] * s < 0.0: p.kb[ax] *= -0.6
	for o in OBST:
		hit = maxf(hit, car.hit_static(o[0], o[0], o[1] + RAD - Car.RADIUS))
	if hit > 260.0 and p.lives > 0:
		Sfx.play("bump", -10, 1.3)
		for k in 5: _puff(car.position, Vector2.from_angle(randf() * TAU) * 110, 8, Color("fff4dc"), 0.3)

func _touch(a: int, b: int) -> void:
	var A: Dictionary = ps[a]
	var B: Dictionary = ps[b]
	if A.lives <= 0 or B.lives <= 0: return       # ghosts pass through everything
	var ca: Car = A.car
	var cb: Car = B.car
	var d := cb.position - ca.position
	var dist := d.length()
	if dist >= RAD * 2.0 + 4.0: return
	var nn := d / dist if dist > 0.01 else Vector2.RIGHT
	var rel := (ca.vel - cb.vel).dot(nn)
	if dist < RAD * 2.0:
		ca.position -= nn * (RAD * 2.0 - dist) * 0.5
		cb.position += nn * (RAD * 2.0 - dist) * 0.5
	if rel > 0.0:
		ca.vel -= nn * rel * 0.85
		cb.vel += nn * rel * 0.85
		if rel > 120.0:
			A.kb -= nn * rel * 0.25
			B.kb += nn * rel * 0.25
			shake = maxf(shake, clampf(rel / 130.0, 1.0, 6.0))
			Sfx.play("bump", -5, randf_range(0.9, 1.1))
			for k in 8: _puff((ca.position + cb.position) * 0.5, Vector2.from_angle(randf() * TAU) * 160, 9, Color("fff4dc"), 0.35)
	if holder == a: _try_pass(a, b, nn)
	elif holder == b: _try_pass(b, a, -nn)

func _try_pass(from: int, to: int, nn: Vector2) -> void:
	if ps[to].safe > 0.0 or (to == from_i and from_t > 0.0): return
	from_i = from
	from_t = NO_BACK
	_give(to)
	ps[from].kb -= nn * 230.0                     # a little head start
	ps[to].car.vel *= 0.4
	shake = maxf(shake, 5.0)

# ---------------------------------------------------------------- bots
func _bot(i: int, p: Dictionary, car: Car, dt: float) -> Dictionary:
	var per: Dictionary = p.per
	p.think -= dt
	if p.think <= 0.0:
		p.think = per.think * randf_range(0.7, 1.5)
		var pos := car.position
		var fwd := Vector2.from_angle(car.heading)
		var goal := Vector2.ZERO
		if holder == i:
			var best := -1
			var bs := INF
			for j in n:
				if j == i or ps[j].lives <= 0 or ps[j].safe > 0.4 or (j == from_i and from_t > 0.3): continue
				var s: float = ps[j].car.position.distance_to(pos)
				if s < bs:
					bs = s
					best = j
			if best >= 0:
				var tc: Car = ps[best].car
				var to := tc.position + tc.vel * clampf(bs / 900.0, 0.0, 0.5) - pos
				goal = to.normalized().rotated(randf_range(-per.wobble, per.wobble))
				if bs < 260.0 and fwd.dot(to.normalized()) > 0.92 and randf() < per.dash: p.want = true
			else: goal = (ARENA.get_center() - pos).normalized()
		else:
			var threat := holder if holder >= 0 else -1
			if threat >= 0 and p.lives > 0:
				var away: Vector2 = pos - ps[threat].car.position
				var d := away.length()
				if d < per.fear:
					goal = away.normalized() * 1.3
					# slide sideways out of corners instead of parking there
					var side := away.normalized().orthogonal()
					if side.dot(ARENA.get_center() - pos) < 0.0: side = -side
					var edge := minf(minf(pos.x - ARENA.position.x, ARENA.end.x - pos.x), minf(pos.y - ARENA.position.y, ARENA.end.y - pos.y))
					goal += side * clampf(1.0 - edge / 230.0, 0.0, 1.0) * 1.7
					if d < 190.0 and fwd.dot(away.normalized()) > 0.4 and randf() < per.dash * 0.5: p.want = true
			if goal == Vector2.ZERO:           # idle cruising
				goal = (p.goal as Vector2).rotated(randf_range(-0.5, 0.5)) * 0.8 + (ARENA.get_center() - pos) / 1500.0
			goal += Vector2(maxf(0, 1.0 - (pos.x - ARENA.position.x) / 170.0) - maxf(0, 1.0 - (ARENA.end.x - pos.x) / 170.0),
				maxf(0, 1.0 - (pos.y - ARENA.position.y) / 170.0) - maxf(0, 1.0 - (ARENA.end.y - pos.y) / 170.0)) * 1.4
			goal = goal.normalized().rotated(randf_range(-per.wobble, per.wobble))
		p.goal = _round_obstacles(pos, goal)
	var r := Players.point_at(p.goal, car.heading, p.want)
	p.want = false
	return r

func _round_obstacles(pos: Vector2, dir: Vector2) -> Vector2:
	for o in OBST:
		var to: Vector2 = o[0] - pos
		var along := to.dot(dir)
		var need: float = o[1] + RAD + 14.0
		if along <= 0.0 or to.length() > need + 170.0: continue
		var off := to - dir * along
		if off.length() < need:
			var side := dir.orthogonal()
			if side.dot(to) > 0.0: side = -side
			return (dir * 0.35 + side).normalized() if to.length() < need + 50.0 else (dir + side * 0.8).normalized()
	return dir

# ---------------------------------------------------------------- effects
func _puff(pos: Vector2, vel: Vector2, size: float, col: Color, life: float) -> void:
	if fx.size() < 300: fx.append({"p": pos, "v": vel, "s": size, "c": col, "l": life, "m": life})

func _update_fx(dt: float) -> void:
	for f in fx:
		f.l -= dt
		f.p += f.v * dt
		f.v *= exp(-3.0 * dt)
	fx = fx.filter(func(f): return f.l > 0.0)
	for q in pops: q.t += dt
	pops = pops.filter(func(q): return q.t < 1.0)

# ---------------------------------------------------------------- drawing
func _box(ci: Node2D, r: Rect2, c: Color, rad: int, border := 0, bc := Color.WHITE) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(rad)
	sb.border_color = bc
	sb.set_border_width_all(border)
	ci.draw_style_box(sb, r)

func _draw_bg(ci: Node2D) -> void:
	ci.draw_rect(Rect2(-60, -60, 2040, 1200), Color("2c6e73"))
	for x in range(-60, 1980, 120): ci.draw_rect(Rect2(x, -60, 60, 1200), Color(1, 1, 1, 0.09))
	for y in range(-60, 1140, 120): ci.draw_rect(Rect2(-60, y, 2040, 60), Color(1, 1, 1, 0.09))
	# wooden serving tray with a paper mat
	_box(ci, ARENA.grow(44).grow_individual(0, 0, 0, 12), Color(0, 0, 0, 0.3), 60)
	_box(ci, ARENA.grow(40), Color("8a5430"), 56)
	_box(ci, ARENA.grow(34), Color("c98a52"), 50)
	_box(ci, ARENA.grow(12), Color("9a6238"), 34)
	_box(ci, ARENA, Color("4a3a5e"), 26)
	for x in range(int(ARENA.position.x) + 60, int(ARENA.end.x), 100):
		for y in range(int(ARENA.position.y) + 55, int(ARENA.end.y), 100):
			var odd := (x / 100 + y / 100) % 2 == 0
			ci.draw_circle(Vector2(x, y), 9 if odd else 5, Color(1, 0.9, 0.95, 0.10))
	_box(ci, ARENA.grow(-22), Color(0, 0, 0, 0), 16, 5, Color(1, 0.92, 0.8, 0.30))

func _draw_obstacles(ci: Node2D) -> void:
	for o in OBST:
		var c: Vector2 = o[0]
		var r: float = o[1]
		ci.draw_circle(c + Vector2(8, 14), r + 2, Color(0, 0, 0, 0.3))
		match o[2]:
			"mug", "mug2":
				var col := Color("f4efe6") if o[2] == "mug" else Color("f0a8c0")
				ci.draw_arc(c + Vector2(r - 4, 0), 30, -PI / 2, PI / 2, 20, col.darkened(0.2), 18, true)
				ci.draw_circle(c, r, col.darkened(0.18))
				ci.draw_circle(c, r - 4, col)
				ci.draw_circle(c, r - 16, Color("4b2a1a"))
				ci.draw_circle(c + Vector2(0, 5), r - 21, Color("7a4a2c"))
				ci.draw_arc(c + Vector2(0, 5), 28, 0.4, 4.6, 24, Color("e9cda6"), 8, true)
				ci.draw_circle(c + Vector2(-6, 10), 9, Color("e9cda6"))
			"donut":
				ci.draw_circle(c, r, Color("d99a55"))
				ci.draw_circle(c, r - 9, Color("ff86b3"))
				ci.draw_arc(c, r - 22, 3.5, 5.0, 20, Color(1, 1, 1, 0.45), 9, true)
				var cols := [Color("fff4dc"), Color("ffd23c"), Color("6fd6e8"), Color("8a4fd0")]
				for k in 26:
					var q := c + Vector2.from_angle(k * 2.4) * (50 + (k * 17) % 38)
					var dd := Vector2.from_angle(k * 1.7) * 7
					ci.draw_line(q - dd, q + dd, cols[k % 4], 6)
				ci.draw_circle(c, 34, Color("c07f3e"))
				ci.draw_circle(c + Vector2(0, 3), 28, Color("3a2d4b"))
			"cactus":
				ci.draw_circle(c, r, Color("a8502f"))
				ci.draw_circle(c, r - 5, Color("d9774a"))
				ci.draw_circle(c, r - 16, Color("4a3020"))
				ci.draw_circle(c, r - 24, Color("4f8f6a"))
				for k in 10:
					var v := Vector2.from_angle(TAU * k / 10.0)
					ci.draw_line(c + v * 8, c + v * (r - 26), Color("36694c"), 4)
					ci.draw_circle(c + v * (r - 34), 3.5, Color("fff4dc"))
				ci.draw_circle(c, 11, Color("ff86b3"))
				ci.draw_circle(c, 5, Color("ffd23c"))
			"orange":
				ci.draw_circle(c, r, Color("e8842a"))
				ci.draw_circle(c, r - 7, Color("fff0d0"))
				ci.draw_circle(c, r - 13, Color("ffa63d"))
				for k in 8: ci.draw_line(c, c + Vector2.from_angle(TAU * k / 8.0) * (r - 13), Color("fff0d0"), 5)

func _draw_under(ci: Node2D) -> void:
	if state == "play" and holder >= 0:
		var hp: Vector2 = ps[holder].car.position
		var pul := 0.5 + 0.5 * cos(beat * TAU)
		ci.draw_circle(hp, 74 + 22 * pul, Color(1, 0.2, 0.1, 0.22 + 0.25 * pul))
		ci.draw_arc(hp, 74 + 22 * pul, 0, TAU, 48, Color(1, 0.45, 0.2, 0.9), 7)
	for i in n:
		var p: Dictionary = ps[i]
		if p.lives <= 0: continue
		var pos: Vector2 = p.car.position
		var col: Color = Players.COLORS[i]
		ci.draw_circle(pos, 47, Color(col, 0.20))
		ci.draw_arc(pos, 47, 0, TAU, 40, Color(0, 0, 0, 0.35), 8)
		if p.cd > 0.0: ci.draw_arc(pos, 47, -PI / 2, -PI / 2 + TAU * (1.0 - p.cd / DASH_CD), 40, Color(1, 1, 1, 0.75), 6)
		else: ci.draw_arc(pos, 47, 0, TAU, 40, col.lightened(0.35), 7)

func _heart(ci: Node2D, c: Vector2, s: float, col: Color) -> void:
	for pass_ in 2:
		var k := s * (1.35 if pass_ == 0 else 1.0)
		var cc := Color(0.08, 0.07, 0.12) if pass_ == 0 else col
		ci.draw_circle(c + Vector2(-0.45, -0.25) * k, 0.52 * k, cc)
		ci.draw_circle(c + Vector2(0.45, -0.25) * k, 0.52 * k, cc)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-0.93, -0.02) * k, c + Vector2(0, -0.3) * k, c + Vector2(0.93, -0.02) * k, c + Vector2(0, 0.95) * k]), cc)

func _draw_bomb(ci: Node2D, c: Vector2, s: float, hot: float) -> void:
	ci.draw_circle(c, 40 * s, Color("fff4dc"))
	ci.draw_circle(c, 35 * s, Color("23202c").lerp(Color("ff2a1a"), hot))
	ci.draw_circle(c + Vector2(-12, -13) * s, 9 * s, Color(1, 1, 1, 0.55))
	ci.draw_line(c + Vector2(16, -30) * s, c + Vector2(24, -46) * s, Color("fff4dc"), 13 * s)
	ci.draw_line(c + Vector2(16, -30) * s, c + Vector2(24, -46) * s, Color("c98a52"), 7 * s)
	ci.draw_circle(c + Vector2(24, -48) * s, (9 + 5 * randf()) * s, Color("ffd23c"))
	ci.draw_circle(c + Vector2(24, -48) * s, 5 * s, Color.WHITE)
	for x in [-9, 9]:                 # grumpy face
		ci.draw_circle(c + Vector2(x, 2) * s, 6 * s, Color.WHITE)
		ci.draw_circle(c + Vector2(x, 3) * s, 3 * s, Color("16141f"))
		ci.draw_line(c + Vector2(x * 1.9, -9) * s, c + Vector2(x * 0.4, -4) * s, Color.WHITE, 4 * s)

func _draw_top(ci: Node2D) -> void:
	if blast_t < 0.45:
		var u := blast_t / 0.45
		ci.draw_circle(blast_pos, 60 + 270 * sqrt(u), Color(1, 0.8, 0.35, 0.65 * (1.0 - u)))
		ci.draw_arc(blast_pos, 60 + 300 * sqrt(u), 0, TAU, 64, Color(1, 1, 1, 1.0 - u), 16 * (1.0 - u) + 2)
	for f in fx:
		var k: float = f.l / f.m
		ci.draw_circle(f.p, f.s * (0.5 + 0.5 * k), Color(f.c, f.c.a * minf(1.0, k * 1.6)))
	for i in n:
		var p: Dictionary = ps[i]
		var pos: Vector2 = p.car.position
		if p.lives > 0:
			if p.safe > 0.0 and p.hop <= 0.0 and int(clock * 10.0) % 2 == 0: ci.draw_arc(pos, 56, 0, TAU, 40, Color.WHITE, 6)
			if state != "count":
				for h in p.lives: _heart(ci, pos + Vector2((h - (p.lives - 1) * 0.5) * 32, 68), 13, Players.COLORS[i].lightened(0.1))
			else:
				text(ci, pos + Vector2(0, 78), Players.NAMES[i] + (" (BOT)" if Players.is_bot(i) else ""), 36, Players.COLORS[i].lightened(0.1))
	if state == "play" and (holder >= 0 or incoming >= 0):
		var pul := (0.5 + 0.5 * cos(beat * TAU)) if holder >= 0 else 0.0
		var u2 := 1.0 - fuse / fuse_len if holder >= 0 else 0.0
		if incoming >= 0:
			var tp: Vector2 = ps[incoming].car.position
			ci.draw_arc(tp, 70 + 50 * (1.0 - in_t / in_len), 0, TAU, 48, Color("ff5a3a"), 9)
		_draw_bomb(ci, _bomb_pos(), 1.05 + 0.25 * u2 + 0.22 * pul, pul * (0.35 + 0.65 * u2))
	if state == "end":
		var c: Vector2 = ps[ranking[0]].car.position + Vector2(0, -66 - absf(sin(clock * 6.0)) * 14)
		var pts := PackedVector2Array([Vector2(-32, 16), Vector2(-36, -18), Vector2(-16, -2), Vector2(0, -28), Vector2(16, -2), Vector2(36, -18), Vector2(32, 16)])
		for i in pts.size(): pts[i] += c
		ci.draw_colored_polygon(pts, Color("ffd23c"))
		pts.append(pts[0])
		ci.draw_polyline(pts, Color("6b4300"), 5, true)
	for q in pops:
		var s: float = 60.0 * minf(1.0, 0.5 + q.t * 6.0) * (1.0 - maxf(0.0, q.t - 0.8) * 3.5)
		var tp2: Vector2 = q.pos + Vector2(0, -50 * q.t)
		text(ci, Vector2(clampf(tp2.x, 230, 1690), maxf(tp2.y, 200)), q.s, int(s), q.c)

func _draw_hud(ci: Node2D) -> void:
	var xs := [20, 412, 1108, 1500]
	for i in n:
		var p: Dictionary = ps[i]
		var o := Vector2(xs[i % 4], 14)
		var hot := holder == i and int(clock * 6.0) % 2 == 0
		var bg := Color("8c1f16") if hot else Color(0.08, 0.07, 0.12, 0.9)
		_box(ci, Rect2(o, Vector2(400, 104)).grow_individual(0, 0, -20, 0), bg, 22, 7, Players.COLORS[i].darkened(0.55 if p.lives <= 0 else 0.0))
		text(ci, o + Vector2(105, 52), Players.NAMES[i], 42, Players.COLORS[i].lightened(0.1))
		if p.lives > 0:
			for h in LIVES + 2 * int(Players.princess(i)): _heart(ci, o + (Vector2(228 + h * 54, 54) if not Players.princess(i) else Vector2(212 + h * 34, 54)), 21 if not Players.princess(i) else 15, Players.COLORS[i].lightened(0.1) if h < p.lives else Color("3a3646"))
		else: text(ci, o + Vector2(280, 52), "OUT", 46, Color("a8a4b4"))
	_box(ci, Rect2(810, 8, 280, 116), Color(0.08, 0.07, 0.12, 0.9), 22)
	text(ci, Vector2(950, 64), str(ceili(left)), 92, Color("ff7a5e") if left < 10.0 else Color.WHITE)
	var mid := ARENA.get_center()
	if state == "count":
		_box(ci, Rect2(410, 200, 1100, 190), Color(0.08, 0.07, 0.12, 0.93), 26, 7, Color("fff4e2"))
		text(ci, Vector2(960, 257), "BOMB TAG", 78, Color("ffd23c"))
		text(ci, Vector2(960, 343), "Touch someone to pass the bomb!  Button = DASH", 42)
		var u := t / (INTRO / 3.0)
		text(ci, mid, str(3 - mini(2, int(u))), int(230 - 70 * fposmod(u, 1.0)), Color("fff4e2"))
	elif state == "play":
		if t < 0.5: text(ci, mid, "GO!", int(200 - 300 * maxf(0.0, t - 0.25)), Color("7dff8c"))
		if final_bomb and holder >= 0 and fuse_len - fuse < 1.6: text(ci, Vector2(960, 235), "LAST BOMB!", 92, Color("ff7a5e"))
	elif state == "end" and t > 0.35:
		var w: int = ranking[0]
		_box(ci, Rect2(400, 190, 1120, 230), Color(0.08, 0.07, 0.12, 0.94), 30, 8, Players.COLORS[w])
		var tie: bool = n > 1 and ps[ranking[0]].lives == ps[ranking[1]].lives
		text(ci, Vector2(960, 275 if tie else 305), "%s WINS!" % Players.NAMES[w], 110, Players.COLORS[w].lightened(0.1))
		if tie: text(ci, Vector2(960, 375), "Tie on lives: held the bomb for less time", 42)
