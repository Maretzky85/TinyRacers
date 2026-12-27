extends Minigame
## SUMO BUMPERS: toy cars on a small round arena that breaks off ring by ring. Last one (or last team) on it wins.
## Five arenas, see ARENAS: the cake is plain, ice is slippery, the record turns, the tray tilts, the pan spits hot fat.
const C = Vector2(960, 552)
const CAR_SCALE = 1.4
const RAD = 32.0              # collision radius (Car.RADIUS * CAR_SCALE)
const R0 = 415.0
const STEPS = [[5.0, 335.0], [9.5, 255.0], [13.5, 180.0]]   # [time, new radius]
const WARN = 2.0
const MELT_FROM = 16.0        # from here the rest melts away...
const MELT_TO = 19.0          # ...to nothing, so a round can never last longer
const ORBIT = 485.0
const DASH_CD = 1.5
const RELOAD = 2.5
const KB_DECAY = 3.0
## title, hint, top colour, darker rim, side layers from the bottom, edge
const ARENAS = {
	"cake": ["CHOCOLATE CAKE", "", "6d4129", "5b3523", ["7a4a2c", "fbe3c0", "7a4a2c"], "fff4e2"],
	"ice": ["ICE FLOE", "Slippery!", "d9f1fb", "a9d8ee", ["4c93b8", "7dbbd8", "9fd3ea"], "ffffff"],
	"vinyl": ["RECORD PLAYER", "It turns!", "1d1c24", "0f0e14", ["0b0a10", "2c2a36", "16151c"], "5a5768"],
	"tray": ["TILTING TRAY", "Mind the slope!", "c98f52", "a06c38", ["7c4f27", "9b6a39", "8a5a2e"], "f0cf9a"],
	"pan": ["FRYING PAN", "Keep off the red spots!", "3a3d45", "2a2c33", ["1b1c21", "4b4e58", "24262c"], "8d93a3"]}
const SPOT_R = 88.0
const SPOT_WARN = 1.6
const PERSONA = [             # shuffled over the bots
	{"margin": 0.80, "dash": 0.75, "think": 0.13, "wobble": 0.10, "hunt": "leader"},
	{"margin": 0.70, "dash": 0.45, "think": 0.22, "wobble": 0.22, "hunt": "edge"},
	{"margin": 0.88, "dash": 0.95, "think": 0.20, "wobble": 0.32, "hunt": "near"},
	{"margin": 0.62, "dash": 0.55, "think": 0.17, "wobble": 0.16, "hunt": "near"}]

var world: Node2D
var bg: Node2D
var cake: Node2D
var under: Node2D
var top: Node2D
var hud: Node2D
var ps: Array = []
var state := "count"
var t := 0.0                  # time in state
var rt := 0.0                 # round time
var clock := 0.0
var round_no := 0
var rounds := 3
var teams := false
var team_wins := [0, 0]
var arena := "cake"
var saved := {}               # princesses who have used their wings this round
var bag: Array = []           # arenas still to come
var turn := 0.0               # vinyl: angle and speed of the record
var spin := 0.0
var tilt := Vector2.ZERO      # tray: where it slopes to, length 0..1
var tilt_a := 0.0
var spots: Array = []         # pan: {pos, t}
var spot_t := 0.0
var radius := R0
var step_i := 0
var shake := 0.0
var fx: Array = []            # puffs / crumbs
var chunks: Array = []        # falling cake pieces
var balls: Array = []
var pops: Array = []          # floating texts
var pair_cd := {}
var fallen: Array = []        # this round, first out first
var last_order: Array = []
var ranking: Array = []
var last_beep := -1
var sprinkles: Array = []

func _ready() -> void:
	teams = n == 4 and int(opts.get("teams", 0)) == 1
	rounds = 3 if opts.has("rounds") else int(str(opts.get("best", 3)))
	world = Node2D.new()
	add_child(world)
	bg = _layer(world, -10, _draw_bg)
	cake = _layer(world, 0, _draw_cake)
	under = _layer(world, 1, _draw_under)
	top = _layer(world, 5, _draw_top)
	hud = _layer(self, 20, _draw_hud)
	var pers := PERSONA.duplicate()
	pers.shuffle()
	for i in n:
		var car := Car.new()
		car.max_speed = 440.0
		car.accel = 1000.0
		car.grip = 4.2
		car.turn_rate = 4.6
		world.add_child(car)
		ps.append({"car": car, "kb": Vector2.ZERO, "cd": 0.0, "dash": 0.0, "st": "on", "ang": 0.0, "reload": 0.0,
			"pts": 0, "think": 0.0, "goal": Vector2.ZERO, "want": false, "per": pers[i % 4], "fall": 0.0, "wait": 0.0, "flash": 0.0})
	var cols := [Color("ff8fb8"), Color("fff1cf"), Color("8fe0d2"), Color("ffd06b")]
	for i in 150:
		sprinkles.append([Vector2.from_angle(randf() * TAU) * sqrt(randf()) * (R0 - 25), randf() * PI, cols[i % 4]])
	Sfx.play_music("race")
	_start_round()

func _layer(parent: Node, z: int, f: Callable) -> Node2D:
	var l := Node2D.new()
	l.z_index = z
	parent.add_child(l)
	l.draw.connect(f.bind(l))
	return l

func _start_round() -> void:
	round_no += 1
	state = "count"
	t = 0.0
	rt = 0.0
	radius = R0
	step_i = 0
	last_beep = -1
	fallen.clear()
	saved.clear()
	balls.clear()
	if bag.is_empty():
		bag = ARENAS.keys()
		bag.shuffle()
		if bag[-1] == arena: bag.reverse()
	arena = str(opts.get("arena", bag.pop_back()))
	turn = 0.0
	spin = 0.0
	tilt = Vector2.ZERO
	tilt_a = randf() * TAU
	spots.clear()
	spot_t = 2.0
	bg.queue_redraw()
	pair_cd.clear()
	for i in n:
		var p: Dictionary = ps[i]
		var a := TAU * (i + 0.5) / n + (round_no - 1) * TAU / n - PI
		var car: Car = p.car
		car.setup(i, C + Vector2.from_angle(a) * 270.0, wrapf(a + PI, -PI, PI))
		car.scale = Vector2.ONE * CAR_SCALE
		car.z_index = 3
		car.modulate = Color.WHITE
		p.st = "on"
		p.kb = Vector2.ZERO
		p.cd = 0.4 * randf()
		p.dash = 0.0
		p.think = 0.0
		p.want = false

func _physics_process(dt: float) -> void:
	if over: return
	var k := maxi(1, ceili(dt * 60.0 - 0.01))     # sub-steps keep fast-forward tests honest
	for i in k:
		_step(dt / k, i == 0)
		if over: return
	world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	for l in [cake, under, top, hud]: l.queue_redraw()

func _step(dt: float, first: bool) -> void:
	t += dt
	clock += dt
	shake = maxf(0.0, shake - shake * 7.0 * dt - 2.0 * dt)
	_update_fx(dt)
	match state:
		"count":
			var len_s := _count_len()
			var b := int(t / (len_s / 3.0))
			if b != last_beep and b < 3:
				last_beep = b
				Sfx.play("beep")
			if t >= len_s:
				state = "play"
				t = 0.0
				Sfx.play("go")
		"play":
			rt += dt
			_update_arena()
			_arena_moves(dt)
			_update_players(dt, first)
			_check_falls()
			if n - fallen.size() <= (1 if n > 1 else 0) or teams and _one_team_left():
				_end_round()
		"end":
			_update_players(dt, false)
			if t > (1.9 if _is_last() else 1.5):
				if _is_last(): finish(ranking)
				else: _start_round()

func _count_len() -> float:
	return 2.4 if round_no == 1 else 1.2

func _end_round() -> void:
	state = "end"
	t = 0.0
	var order: Array = []
	for i in n:
		if not fallen.has(i): order.append(i)
	var rev := fallen.duplicate()
	rev.reverse()
	order.append_array(rev)
	last_order = order
	if teams:   # both of the winning team stand before the others
		var w := Players.team(order[0])
		team_wins[w] += 1
		last_order = order.filter(func(i): return Players.team(i) == w) + order.filter(func(i): return Players.team(i) != w)
		for i in n: ps[i].pts = team_wins[Players.team(i)]
	else:
		for place in order.size(): ps[order[place]].pts += n - 1 - place
	ranking = range(n)
	ranking.sort_custom(func(a, b):
		if ps[a].pts != ps[b].pts: return ps[a].pts > ps[b].pts
		return last_order.find(a) < last_order.find(b))
	Sfx.play("win")
	for k in 40:
		_puff(ps[order[0]].car.position, Vector2.from_angle(randf() * TAU) * randf_range(80, 420), randf_range(6, 13), Players.COLORS[order[0]].lightened(randf() * 0.5), 1.0)

func _mates(a: int, b: int) -> bool:
	return teams and Players.team(a) == Players.team(b)

func _one_team_left() -> bool:
	var seen := {}
	for i in n:
		if not fallen.has(i): seen[Players.team(i)] = true
	return seen.size() == 1

## 2 v 2 is decided as soon as nobody can catch up.
func _is_last() -> bool:
	return round_no >= rounds or teams and absi(team_wins[0] - team_wins[1]) > rounds - round_no

# ---------------------------------------------------------------- arena
## What makes the arenas different. Everything swells up slowly, nothing starts at once.
func _arena_moves(dt: float) -> void:
	var on := range(n).filter(func(i): return ps[i].st == "on")
	match arena:
		"vinyl":
			spin = move_toward(spin, (0.75 if step_i % 2 == 0 else -0.75), 0.6 * dt)
			turn += spin * dt
			for i in on:
				var car: Car = ps[i].car
				car.position = C + (car.position - C).rotated(spin * dt)
				car.heading = wrapf(car.heading + spin * dt, -PI, PI)
		"tray":
			tilt_a += 0.45 * dt
			tilt = Vector2.from_angle(tilt_a) * clampf(rt / 4.0, 0.0, 1.0)
			for i in on: ps[i].car.position += tilt * 95.0 * dt
		"pan":
			spot_t -= dt
			if spot_t <= 0.0 and radius > 150.0:
				spot_t = 2.6
				for k in 2 if radius < 300.0 else 3:
					for tries in 12:   # next to each other, not on top
						var at := C + Vector2.from_angle(randf() * TAU) * randf_range(0.0, radius - 60.0)
						if spots.any(func(s): return at.distance_to(s.pos) < SPOT_R * 2.0): continue
						spots.append({"pos": at, "t": 0.0})
						break
			for s in spots:
				var was: float = s.t
				s.t += dt
				if was < SPOT_WARN and s.t >= SPOT_WARN:
					Sfx.play("splat", -5, 1.5)
					for k in 22: _puff(s.pos, Vector2.from_angle(randf() * TAU) * randf_range(60, 330), randf_range(6, 14), Color("ffc04a"), 0.5)
					for i in on:
						var car: Car = ps[i].car
						var d := car.position - (s.pos as Vector2)
						if d.length() < SPOT_R + 12.0:
							ps[i].kb += (d.normalized() if d.length() > 4.0 else Vector2.RIGHT) * 520.0 / _sturdy(i)
							ps[i].flash = 0.12
							shake = maxf(shake, 5.0)
			spots = spots.filter(func(s): return s.t < SPOT_WARN + 0.35)
func _next_radius() -> float:
	if step_i < STEPS.size() and rt > STEPS[step_i][0] - WARN: return STEPS[step_i][1]
	return radius

func _update_arena() -> void:
	if step_i < STEPS.size():
		var st: Array = STEPS[step_i]
		var left: float = st[0] - rt
		if left < WARN:
			var b := int(left / 0.5)
			if b != last_beep:
				last_beep = b
				Sfx.play("beep", -8, 0.7)
		if left <= 0.0:
			_break_ring(radius, st[1])
			radius = st[1]
			step_i += 1
			last_beep = -1
	elif rt > MELT_FROM:
		radius = STEPS[-1][1] * clampf(1.0 - (rt - MELT_FROM) / (MELT_TO - MELT_FROM), 0.0, 1.0)
		if randf() < 0.3:
			_puff(C + Vector2.from_angle(randf() * TAU) * radius, Vector2(0, 60), randf_range(6, 12), Color(ARENAS[arena][2]).darkened(0.1), 0.5)

func _break_ring(a: float, b: float) -> void:
	shake = 14.0
	Sfx.play("boom", -6, 1.2)
	var parts := 18
	for i in parts:
		var a0 := TAU * i / parts
		var a1 := TAU * (i + 1) / parts
		var mid := Vector2.from_angle((a0 + a1) * 0.5) * (a + b) * 0.5
		var poly := PackedVector2Array()
		for k in 5: poly.append(Vector2.from_angle(lerpf(a0, a1, k / 4.0)) * a - mid)
		for k in 5: poly.append(Vector2.from_angle(lerpf(a1, a0, k / 4.0)) * b - mid)
		chunks.append({"poly": poly, "pos": C + mid, "vel": mid.normalized() * randf_range(30, 110), "rot": 0.0, "rv": randf_range(-1.6, 1.6), "t": -randf() * 0.15})
	for i in 40:
		_puff(C + Vector2.from_angle(randf() * TAU) * randf_range(b, a), Vector2.from_angle(randf() * TAU) * 70, randf_range(5, 14), Color(ARENAS[arena][2]).lightened(0.2), 0.7)

# ---------------------------------------------------------------- players
func _update_players(dt: float, first: bool) -> void:
	for i in n:
		var p: Dictionary = ps[i]
		var car: Car = p.car
		p.flash = maxf(0.0, p.flash - dt)
		match p.st:
			"on": _drive_car(i, p, car, dt, first)
			"fall":
				p.fall += dt
				car.position += (car.vel * 0.45 + p.kb * 0.35) * dt
				car.rotation += 9.0 * dt
				car.scale = Vector2.ONE * CAR_SCALE * maxf(0.05, 1.0 - p.fall * 1.5)
				if p.fall > 0.6:
					p.st = "ghost"
					car.visible = false
					p.ang = (car.position - C).angle()
					p.reload = 1.0
					p.wait = randf_range(0.2, 1.0)
					Sfx.play("pop")
					for k in 12: _puff(car.position, Vector2.from_angle(randf() * TAU) * 150, 12, Color(1, 1, 1, 0.8), 0.5)
			"ghost": _update_ghost(i, p, dt, first)
	for a in n:
		for b in range(a + 1, n):
			if ps[a].st == "on" and ps[b].st == "on": _bump(a, b, dt)
	_update_balls(dt)

func _drive_car(i: int, p: Dictionary, car: Car, dt: float, first: bool) -> void:
	var inp := {"turn": 0.0, "throttle": 0.0, "item": false}
	if state == "play":
		if Players.is_bot(i): inp = _bot(i, p, car, dt)
		else: inp = Players.drive_input(i, car.heading)
	p.cd = maxf(0.0, p.cd - dt)
	p.dash = maxf(0.0, p.dash - dt)
	if inp.item and p.cd <= 0.0 and (first or Players.is_bot(i)):
		p.cd = DASH_CD
		p.dash = 0.38
		car.boost_t = 0.3
		car.vel = Vector2.from_angle(car.heading) * maxf(car.vel.dot(Vector2.from_angle(car.heading)) + 220.0, 520.0)
		Sfx.play("boost", -5, randf_range(0.95, 1.1))
	if p.dash > 0.0 and randf() < 0.7:
		_puff(car.position - Vector2.from_angle(car.heading) * 34, -car.vel * 0.15 + Vector2(randf_range(-40, 40), randf_range(-40, 40)), randf_range(8, 15), Players.COLORS[i].lightened(0.55), 0.35)
	car.drive(dt, inp.turn, inp.throttle, 1.0, 0.28 if arena == "ice" else 1.0)
	var kb: Vector2 = p.kb
	car.position += kb * dt
	p.kb = kb * exp(-KB_DECAY * dt)
	if kb.length() > 260.0 and randf() < 0.5:
		_puff(car.position, Vector2(randf_range(-30, 30), randf_range(-30, 30)), randf_range(7, 12), Color("f7e6cf"), 0.4)

func _power(i: int) -> float:
	var best := 0
	for q in ps: best = maxi(best, q.pts)
	return 1.0 + minf(0.30, (0.12 if teams else 0.06) * (best - ps[i].pts))

## Lucky Charm (lobby): harder to push around.
func _sturdy(i: int) -> float:
	return 2.2 if Players.princess(i) else 1.4 if Players.roster[i].get("charm", false) else 1.0

func _bump(a: int, b: int, dt: float) -> void:
	var key := a * 10 + b
	pair_cd[key] = maxf(0.0, pair_cd.get(key, 0.0) - dt)
	var A: Dictionary = ps[a]
	var B: Dictionary = ps[b]
	var ca: Car = A.car
	var cb: Car = B.car
	var d := cb.position - ca.position
	var dist := d.length()
	if dist >= RAD * 2.0: return
	var nn := d / dist if dist > 0.01 else Vector2.RIGHT
	ca.position -= nn * (RAD * 2.0 - dist) * 0.5
	cb.position += nn * (RAD * 2.0 - dist) * 0.5
	var va: Vector2 = ca.vel + A.kb
	var vb: Vector2 = cb.vel + B.kb
	var rel := (va - vb).dot(nn)
	if rel <= 20.0 or pair_cd[key] > 0.0: return
	pair_cd[key] = 0.18
	var push_a := maxf(0.0, va.dot(nn))          # how hard a drives into b
	var push_b := maxf(0.0, -vb.dot(nn))
	var on_b := (110.0 + push_a * 0.95) * (1.45 if A.dash > 0.0 else 1.0) * _power(a) / _sturdy(b)
	var on_a := (110.0 + push_b * 0.95) * (1.45 if B.dash > 0.0 else 1.0) * _power(b) / _sturdy(a)
	if A.dash > 0.0 and B.dash <= 0.0: on_a *= 0.45     # a dash that lands does not throw you back
	if B.dash > 0.0 and A.dash <= 0.0: on_b *= 0.45
	if _mates(a, b):   # friends only nudge each other
		on_a *= 0.35
		on_b *= 0.35
	A.kb = (A.kb as Vector2) * 0.3 - nn * on_a
	B.kb = (B.kb as Vector2) * 0.3 + nn * on_b
	ca.vel -= nn * ca.vel.dot(nn) * 0.75
	cb.vel -= nn * cb.vel.dot(nn) * 0.75
	A.dash = 0.0
	B.dash = 0.0
	ca.boost_t = 0.0
	cb.boost_t = 0.0
	var hard := maxf(on_a, on_b)
	A.flash = 0.12 if on_a > 350.0 else 0.0
	B.flash = 0.12 if on_b > 350.0 else 0.0
	shake = maxf(shake, clampf(hard / 75.0, 1.0, 12.0))
	Sfx.play("bump", clampf(hard / 100.0 - 9.0, -9.0, 2.0), clampf(1.35 - hard / 1800.0, 0.7, 1.3))
	var mid := (ca.position + cb.position) * 0.5
	for k in int(clampf(hard / 45.0, 4, 20)):
		_puff(mid, Vector2.from_angle(randf() * TAU) * randf_range(60, 120 + hard * 0.35), randf_range(6, 13), Color("fff4dc"), 0.45)
	if hard > 560.0:
		pops.append({"pos": mid + Vector2(0, -50), "s": ["BONK!", "WHAM!", "POW!", "BOOF!"].pick_random(), "t": 0.0, "c": Color("ffe45e")})

## Princess: she cannot drive over the edge herself, and the first time somebody pushes her off she flies back.
func _keep(i: int) -> void:
	var car: Car = ps[i].car
	var off := car.position - C
	if off.length() <= radius - 14.0: return
	if (ps[i].kb as Vector2).length() < 190.0:
		var nn := off.normalized()
		car.position = C + nn * (radius - 14.0)
		car.vel -= nn * maxf(0.0, car.vel.dot(nn))
	elif off.length() > radius + 8.0 and not saved.has(i):
		saved[i] = true
		for k in 26: _puff(car.position.lerp(C, k / 26.0), Vector2.from_angle(randf() * TAU) * 60, 10, Color("ffb3dd"), 0.8)
		car.position = C + off.normalized() * radius * 0.35
		car.vel = Vector2.ZERO
		ps[i].kb = Vector2.ZERO
		Sfx.play("boost", -6, 1.7)
		pops.append({"pos": car.position + Vector2(0, -60), "s": "WINGS!", "t": 0.0, "c": Color("ff9cd2")})

func _check_falls() -> void:
	var out: Array = []
	for i in n:
		if Players.princess(i) and ps[i].st == "on" and radius > 100.0: _keep(i)
	for i in n:
		if ps[i].st == "on" and ps[i].car.position.distance_to(C) > radius + 8.0: out.append(i)
	out.sort_custom(func(a, b): return ps[a].car.position.distance_to(C) > ps[b].car.position.distance_to(C))
	for i in out:
		if n > 1 and fallen.size() >= n - 1 or teams and _one_team_left(): return
		var p: Dictionary = ps[i]
		p.st = "fall"
		p.fall = 0.0
		p.car.z_index = -1
		fallen.append(i)
		Sfx.play("splat", -2)
		shake = maxf(shake, 7.0)
		pops.append({"pos": p.car.position + (C - p.car.position).normalized() * 60, "s": "OUT!", "t": 0.0, "c": Players.COLORS[i]})
		for k in 14: _puff(p.car.position, Vector2.from_angle(randf() * TAU) * randf_range(60, 200), randf_range(7, 14), Color(ARENAS[arena][2]).lightened(0.2), 0.6)

# ---------------------------------------------------------------- ghosts and snowballs
func _ghost_pos(p: Dictionary) -> Vector2:
	return C + Vector2.from_angle(p.ang) * (ORBIT + sin(clock * 3.0 + p.ang) * 6.0)

func _aim(p: Dictionary) -> Vector2:
	## Towards the middle, with a helpful snap to a car close to that line.
	var from := _ghost_pos(p)
	var base := (C - from).angle()
	var best := base
	var bd := 0.42
	for q in ps:
		if q.st != "on" or teams and Players.team(q.car.idx) == Players.team(p.car.idx): continue
		var lead: Vector2 = q.car.position + (q.car.vel + q.kb) * from.distance_to(q.car.position) / 800.0
		var ang := (lead - from).angle()
		var d := absf(angle_difference(base, ang))
		if d < bd:
			bd = d
			best = ang
	return Vector2.from_angle(best)

func _update_ghost(i: int, p: Dictionary, dt: float, first: bool) -> void:
	p.reload = maxf(0.0, p.reload - dt)
	if state != "play": return
	var want := Vector2.ZERO
	var fire := false
	if Players.is_bot(i):
		p.wait -= dt
		if p.wait <= 0.0:
			p.wait = randf_range(0.7, 1.6)
			p.goal = Vector2.from_angle(p.ang + randf_range(-1.6, 1.6))
		want = p.goal
		fire = p.reload <= 0.0 and randf() < 1.6 * dt
	else:
		var s: Dictionary = Players.get_state(Players.roster[i].dev)
		want = s.dir
		fire = s.action_just and first
	if want.length() > 0.2:
		var diff := angle_difference(p.ang, want.angle())
		p.ang += clampf(diff * 6.0, -2.4, 2.4) * dt
	if fire and p.reload <= 0.0:
		p.reload = RELOAD
		var dir := _aim(p)
		balls.append({"pos": _ghost_pos(p) + dir * 30, "vel": dir * 720.0, "by": i, "t": 0.0})
		Sfx.play("rocket", -8, 1.5)

func _update_balls(dt: float) -> void:
	for b in balls:
		b.t += dt
		b.pos += b.vel * dt
		if randf() < 0.4: _puff(b.pos, Vector2.ZERO, 8, Color(1, 1, 1, 0.7), 0.3)
		for i in n:
			var p: Dictionary = ps[i]
			if p.st != "on" or _mates(i, b.by) or p.car.position.distance_to(b.pos) > RAD + 20.0: continue
			var dir: Vector2 = b.vel.normalized()
			p.kb += dir * 330.0
			p.flash = 0.12
			b.t = 99.0
			shake = maxf(shake, 4.0)
			Sfx.play("splat", -3, 1.3)
			for k in 14: _puff(b.pos, Vector2.from_angle(randf() * TAU) * randf_range(60, 220), randf_range(6, 13), Color.WHITE, 0.45)
			break
	balls = balls.filter(func(b): return b.t < 1.35)

# ---------------------------------------------------------------- bots
func _bot(i: int, p: Dictionary, car: Car, dt: float) -> Dictionary:
	var per: Dictionary = p.per
	p.think -= dt
	if p.think <= 0.0:
		p.think = per.think * randf_range(0.7, 1.5)
		p.want = false
		var safe := _next_radius()
		var off := car.position - C
		var drift: Vector2 = off + (car.vel * (1.5 if arena == "ice" else 1.0) + p.kb + tilt * 95.0) * 0.28      # where I will be in a moment
		var fwd := Vector2.from_angle(car.heading)
		if maxf(off.length(), drift.length()) > maxf(safe * per.margin, 20.0):
			p.goal = (-off).normalized()
			if p.kb.length() > 230.0 and fwd.dot(p.goal) > 0.8 and randf() < per.dash * 0.6: p.want = true
		else:
			var tgt := _bot_target(i, per)
			if tgt < 0:
				p.goal = -off * 0.01
			else:
				var tc: Car = ps[tgt].car
				var to := tc.position + tc.vel * 0.18 - car.position
				# come from the middle, so that the push goes outwards
				var inner := C - tc.position
				if to.length() > 170.0 and car.position.distance_to(C) > tc.position.distance_to(C):
					to += inner.normalized() * 90.0
				p.goal = to.normalized().rotated(randf_range(-per.wobble, per.wobble))
				var aligned := fwd.dot(to.normalized()) > 0.93
				var land := (car.position + fwd * 210.0 - C).length()
				if aligned and to.length() < 230.0 and p.cd <= 0.0 and (land < safe or to.length() < 120.0) and randf() < per.dash:
					p.want = true
	for s in spots:   # out of the hot fat
		var d: Vector2 = car.position - s.pos
		if s.t < SPOT_WARN and s.t > 0.35 and d.length() < SPOT_R + 34.0:
			p.goal = (d.normalized() - (car.position - C) / 700.0).normalized()
			p.want = false
	var r := Players.point_at(p.goal, car.heading, p.want)
	p.want = false
	return r

func _bot_target(i: int, per: Dictionary) -> int:
	var best := -1
	var bs := INF
	for j in n:
		if j == i or _mates(i, j) or ps[j].st != "on": continue
		var q: Car = ps[j].car
		var s: float = q.position.distance_to(ps[i].car.position)
		if per.hunt == "edge": s -= q.position.distance_to(C) * 1.2
		elif per.hunt == "leader": s -= ps[j].pts * 70.0
		if s < bs:
			bs = s
			best = j
	return best

# ---------------------------------------------------------------- effects
func _puff(pos: Vector2, vel: Vector2, size: float, col: Color, life: float) -> void:
	if fx.size() < 260: fx.append({"p": pos, "v": vel, "s": size, "c": col, "l": life, "m": life})

func _update_fx(dt: float) -> void:
	for f in fx:
		f.l -= dt
		f.p += f.v * dt
		f.v *= exp(-3.0 * dt)
	fx = fx.filter(func(f): return f.l > 0.0)
	for c in chunks:
		c.t += dt
		if c.t > 0.0:
			c.pos += c.vel * dt
			c.rot += c.rv * dt
	chunks = chunks.filter(func(c): return c.t < 0.9)
	for q in pops: q.t += dt
	pops = pops.filter(func(q): return q.t < 0.8)

# ---------------------------------------------------------------- drawing
func _draw_bg(ci: Node2D) -> void:
	match arena:
		"ice":
			ci.draw_rect(Rect2(-60, -60, 2040, 1200), Color("1f6f9c"))
			for k in 90:
				var p := Vector2(fmod(k * 397.0, 1960.0), fmod(k * 233.0, 1100.0))
				ci.draw_arc(p, 26.0, PI * 1.15, PI * 1.85, 8, Color(1, 1, 1, 0.13), 4.0)
			for k in 9:   # small floes, two with a penguin
				var p: Vector2 = [Vector2(140, 330), Vector2(330, 760), Vector2(120, 860), Vector2(420, 180), Vector2(1530, 160), Vector2(1790, 330), Vector2(1600, 800), Vector2(1810, 860), Vector2(1420, 1010)][k]
				var fl := PackedVector2Array()
				for q in 9: fl.append(p + Vector2.from_angle(q * TAU / 9.0) * (62.0 + 16.0 * sin(q * 2.7 + k)) * Vector2(1.3, 0.8))
				var low := fl.duplicate()
				for q in low.size(): low[q] += Vector2(0, 12)
				ci.draw_colored_polygon(low, Color("4c93b8"))
				ci.draw_colored_polygon(fl, Color("dff3fb"))
				if k == 1 or k == 5:
					ci.draw_circle(p + Vector2(0, -26), 22.0, Color("20242e"))
					ci.draw_circle(p + Vector2(0, -8), 26.0, Color("20242e"))
					ci.draw_circle(p + Vector2(0, -4), 18.0, Color.WHITE)
					for e in [-8.0, 8.0]:
						ci.draw_circle(p + Vector2(e, -32), 5.5, Color.WHITE)
						ci.draw_circle(p + Vector2(e, -32), 2.5, Color.BLACK)
					ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, -24), p + Vector2(6, -24), p + Vector2(0, -14)]), Color("ffa52e"))
			return
		"vinyl":
			ci.draw_rect(Rect2(-60, -60, 2040, 1200), Color("7a4c2e"))
			for k in 14: ci.draw_line(Vector2(-60, k * 88), Vector2(1980, k * 88 + 14), Color("6a4026"), 5.0)
			ci.draw_rect(Rect2(330, 20, 1260, 1050), Color(0, 0, 0, 0.25))
			ci.draw_rect(Rect2(320, 8, 1260, 1050), Color("c9ccd4"))
			ci.draw_rect(Rect2(332, 20, 1236, 1026), Color("dfe2e8"))
			ci.draw_circle(C, 498, Color("8f939e"))
			ci.draw_circle(C, 488, Color("3a3b43"))
			for k in 60: ci.draw_circle(C + Vector2.from_angle(k * TAU / 60.0) * 470.0, 6.0, Color("b9bdc8"))
			for k in 2:
				ci.draw_circle(Vector2(385 + k * 1130, 985), 34.0, Color("4a4c56"))
				ci.draw_circle(Vector2(385 + k * 1130, 985), 24.0, Color("ff7a5e") if k else Color("8d93a3"))
			return
		"tray":
			ci.draw_rect(Rect2(-60, -60, 2040, 1200), Color("e9dcc3"))
			for k in 12:
				for q in 7: ci.draw_circle(Vector2(k * 180.0 + (q % 2) * 90.0 - 20.0, q * 180.0), 26.0, Color("d9785f") if (k + q) % 2 else Color("7fa88b"))
			ci.draw_circle(C + Vector2(0, 40), 470, Color(0, 0, 0, 0.16))
			return
		"pan":
			ci.draw_rect(Rect2(-60, -60, 2040, 1200), Color("e6e9ee"))
			for k in 11: ci.draw_line(Vector2(k * 192, -60), Vector2(k * 192, 1140), Color("cdd2da"), 6.0)
			for k in 7: ci.draw_line(Vector2(-60, k * 192), Vector2(1980, k * 192), Color("cdd2da"), 6.0)
			ci.draw_rect(Rect2(1380, 512, 620, 80), Color(0, 0, 0, 0.18))
			ci.draw_rect(Rect2(1380, 496, 620, 80), Color("24262c"))
			ci.draw_rect(Rect2(1380, 506, 620, 16), Color("4b4e58"))
			ci.draw_circle(C + Vector2(6, 20), 512, Color(0, 0, 0, 0.2))
			ci.draw_circle(C, 505, Color("2a2c33"))
			ci.draw_circle(C, 486, Color("ff7a2e"))
			ci.draw_circle(C, 462, Color("ffb347"))
			for k in 40: ci.draw_circle(C + Vector2.from_angle(k * TAU / 40.0) * 474.0, 9.0, Color("ffe08a"))
			return
	# gingham tablecloth
	ci.draw_rect(Rect2(-60, -60, 2040, 1200), Color("2c6e73"))
	for x in range(-60, 1980, 120): ci.draw_rect(Rect2(x, -60, 60, 1200), Color(1, 1, 1, 0.09))
	for y in range(-60, 1140, 120): ci.draw_rect(Rect2(-60, y, 2040, 60), Color(1, 1, 1, 0.09))
	# plate
	ci.draw_circle(C + Vector2(8, 26), 528, Color(0, 0, 0, 0.22))
	ci.draw_circle(C + Vector2(0, 8), 520, Color("b9c4cf"))
	ci.draw_circle(C, 520, Color("e9eef2"))
	ci.draw_arc(C, 500, 0, TAU, 120, Color("5d8fc4"), 7, true)
	ci.draw_circle(C, 452, Color("cfd8e0"))
	ci.draw_circle(C + Vector2(0, 5), 448, Color("dde4ea"))
	for i in 48:
		var a := TAU * i / 48.0
		ci.draw_circle(C + Vector2.from_angle(a) * 476, 6, Color("8fb3d9"))

func _ring_poly(a: float, b: float, a0: float, a1: float) -> PackedVector2Array:
	var poly := PackedVector2Array()
	for k in 7: poly.append(C + Vector2.from_angle(lerpf(a0, a1, k / 6.0)) * a)
	for k in 7: poly.append(C + Vector2.from_angle(lerpf(a1, a0, k / 6.0)) * b)
	return poly

func _draw_cake(ci: Node2D) -> void:
	for c in chunks:
		var k := clampf(c.t / 0.9, 0.0, 1.0)
		ci.draw_set_transform(c.pos + Vector2(0, 40 * k * k), c.rot, Vector2.ONE * (1.0 - 0.75 * k))
		ci.draw_colored_polygon(c.poly, Color(ARENAS[arena][2]).darkened(0.35 * k) * Color(1, 1, 1, 1.0 - k * k))
	ci.draw_set_transform(Vector2.ZERO)
	if radius < 4.0: return
	# side of the cake: sponge with a cream layer
	var look: Array = ARENAS[arena]
	var low := Vector2(0, 32) - tilt * 26.0   # the tray shows its side where it goes up
	ci.draw_circle(C + Vector2(6, 44), radius + 6, Color(0.1, 0.1, 0.2, 0.25))
	for k in 3: ci.draw_circle(C + low * [1.0, 0.69, 0.44][k], radius, Color(look[4][k]))
	ci.draw_circle(C, radius, Color(look[3]))
	ci.draw_circle(C, radius * 0.985, Color(look[2]))
	_draw_floor(ci)
	for s in sprinkles if arena == "cake" else []:
		if s[0].length() < radius - 26.0:
			var d := Vector2.from_angle(s[1]) * 6.0
			ci.draw_line(C + s[0] - d, C + s[0] + d, Color(s[2], 0.55), 4.5)
	# where the next bites will go
	for st in STEPS:
		if st[1] < radius - 2.0: ci.draw_arc(C, st[1], 0, TAU, 96, Color(0.2, 0.45, 0.6, 0.35) if arena == "ice" else Color(1, 0.93, 0.8, 0.22), 4)
	var warn := false
	if state == "play" and step_i < STEPS.size():
		var left: float = STEPS[step_i][0] - rt
		if left < WARN:
			warn = true
			var nr: float = STEPS[step_i][1]
			var blink := 0.5 + 0.5 * sin((WARN - left) * (9.0 + 9.0 * (WARN - left)))
			for i in 18:
				var a0 := TAU * i / 18.0
				ci.draw_colored_polygon(_ring_poly(radius, nr, a0, a0 + TAU / 18.0), Color(1, 0.15, 0.1, 0.30 + 0.45 * blink))
				ci.draw_line(C + Vector2.from_angle(a0) * nr, C + Vector2.from_angle(a0 + 0.03) * radius, Color("2b140c"), 5)
			ci.draw_arc(C, nr, 0, TAU, 96, Color("fff4dc"), 8)
	var melt := state == "play" and rt > MELT_FROM - 1.5
	# piped cream edge = clear border
	var dn := maxi(6, int(radius * TAU / 44.0))
	for i in dn:
		var a := TAU * i / dn
		var q := C + Vector2.from_angle(a) * (radius - 6.0)
		var cc := Color(look[5])
		if (warn or melt) and int(clock * 8.0) % 2 == 0: cc = Color("ff6a55")
		ci.draw_circle(q + Vector2(0, 4), 16, Color(0.25, 0.12, 0.06, 0.5))
		ci.draw_circle(q, 15, cc)
		ci.draw_circle(q + Vector2(-3, -4), 6, Color(1, 1, 1, 0.8))

func _draw_floor(ci: Node2D) -> void:
	match arena:
		"ice":
			for k in 26:   # skate marks and glints
				var p := Vector2.from_angle(k * 2.4) * sqrt(k / 26.0) * 400.0
				if p.length() < radius - 60.0: ci.draw_line(C + p - Vector2(34, 12).rotated(k), C + p + Vector2(34, 12).rotated(k), Color(1, 1, 1, 0.75) if k % 2 else Color("b4dcee"), 5.0)
		"vinyl":
			for r in range(150, int(radius), 22): ci.draw_arc(C, r, 0, TAU, 90, Color(1, 1, 1, 0.055), 3.0)
			for k in 2:   # light on the grooves turns with it, so everybody sees the direction
				var wedge := _ring_poly(maxf(radius - 14.0, 125.0), 122.0, turn + k * PI, turn + k * PI + 0.42)
				if radius > 145.0: ci.draw_colored_polygon(wedge, Color(1, 1, 1, 0.12))
			var lab := minf(118.0, radius * 0.95)
			ci.draw_circle(C, lab, Color("e2553f"))
			ci.draw_arc(C, lab * 0.82, 0, TAU, 60, Color("ffd9a0"), 5.0)
			for k in 3: ci.draw_line(C + Vector2.from_angle(turn + k * TAU / 3.0) * lab * 0.3, C + Vector2.from_angle(turn + k * TAU / 3.0) * lab * 0.68, Color("ffd9a0"), 9.0)
			ci.draw_circle(C, 11.0, Color("dfe2e8"))
		"tray":
			for k in 9:   # planks
				var x := -400.0 + k * 100.0
				if absf(x) < radius - 12.0:
					var h := sqrt(radius * radius - x * x) - 8.0
					ci.draw_line(C + Vector2(x, -h), C + Vector2(x, h), Color("a9743d"), 5.0)
			if tilt.length() > 0.2 and radius > 60.0:   # arrows run downhill
				var d := tilt.normalized()
				for k in 3:
					var q := C + d * (fposmod(clock * 90.0 + k * 90.0, 270.0) - 135.0) * minf(1.0, radius / 260.0)
					var f := 0.55 * tilt.length()
					ci.draw_polyline(PackedVector2Array([q - d * 24 + d.orthogonal() * 34, q + d * 8, q - d * 24 - d.orthogonal() * 34]), Color(1, 1, 1, f), 12.0)
		"pan":
			for r in range(60, int(radius), 60): ci.draw_arc(C, r, 0, TAU, 80, Color(1, 1, 1, 0.05), 5.0)
			for s in spots:
				var k: float = clampf(s.t / SPOT_WARN, 0.0, 1.0)
				if s.t < SPOT_WARN:
					ci.draw_circle(s.pos, SPOT_R, Color(1, 0.25, 0.1, 0.18 + 0.4 * k * (0.6 + 0.4 * sin(s.t * (8.0 + 14.0 * k)))))
					ci.draw_arc(s.pos, SPOT_R, 0, TAU, 48, Color("ff8a4a"), 5.0)
					ci.draw_arc(s.pos, SPOT_R - 12.0, -PI * 0.5, -PI * 0.5 + TAU * k, 48, Color("ffe08a"), 7.0)
				else: ci.draw_circle(s.pos, SPOT_R + 14.0, Color(1, 0.85, 0.4, 0.8 - 2.2 * (s.t - SPOT_WARN)))

func _draw_under(ci: Node2D) -> void:
	for i in n:
		var p: Dictionary = ps[i]
		if p.st != "on": continue
		var pos: Vector2 = p.car.position
		var col: Color = Players.COLORS[i]
		ci.draw_circle(pos, 47, Color(col, 0.20))
		if teams: ci.draw_arc(pos, 57, 0, TAU, 40, Players.TEAM_COL[Players.team(i)], 7)
		ci.draw_arc(pos, 47, 0, TAU, 40, Color(0, 0, 0, 0.35), 8)
		if p.cd > 0.0: ci.draw_arc(pos, 47, -PI / 2, -PI / 2 + TAU * (1.0 - p.cd / DASH_CD), 40, Color(1, 1, 1, 0.75), 6)
		else: ci.draw_arc(pos, 47, 0, TAU, 40, col.lightened(0.35), 7)

func _draw_top(ci: Node2D) -> void:
	for f in fx:
		var k: float = f.l / f.m
		ci.draw_circle(f.p, f.s * (0.5 + 0.5 * k), Color(f.c, f.c.a * minf(1.0, k * 1.6)))
	for i in n:
		var p: Dictionary = ps[i]
		if p.st == "on" and p.flash > 0.0: ci.draw_circle(p.car.position, 40, Color(1, 1, 1, 0.65))
		if p.st == "ghost": _draw_ghost(ci, i, p)
		if state == "count" and p.st == "on":
			text(ci, p.car.position + Vector2(0, -74), Players.NAMES[i] + (" (BOT)" if Players.is_bot(i) else ""), 34, Players.COLORS[i])
	for i in n:
		if Players.princess(i) and ps[i].st == "on": Players.tiara(ci, ps[i].car.position + Vector2(0, -56))
	for b in balls:
		var h := sin(clampf(b.t / 0.7, 0, 1) * PI) * 26.0
		ci.draw_circle(b.pos + Vector2(4, 12), 18, Color(0, 0, 0, 0.3))
		ci.draw_circle(b.pos - Vector2(0, h * 0.4), 23, Players.COLORS[b.by])
		ci.draw_circle(b.pos - Vector2(0, h * 0.4), 18, Color.WHITE)
	if state == "end" and round_no > 0:
		var w: Dictionary = ps[last_order[0]]
		if w.st == "on": _draw_crown(ci, w.car.position + Vector2(0, -62 - absf(sin(clock * 6.0)) * 14))
	for q in pops:
		var k2: float = q.t / 0.8
		var sz := 64.0 * minf(1.0, 0.5 + q.t * 6.0) * (1.0 - maxf(0.0, k2 - 0.75) * 3.2)
		text(ci, q.pos + Vector2(0, -50 * k2), q.s, int(sz), q.c)

func _draw_crown(ci: Node2D, c: Vector2) -> void:
	var pts := PackedVector2Array([Vector2(-32, 16), Vector2(-36, -18), Vector2(-16, -2), Vector2(0, -28), Vector2(16, -2), Vector2(36, -18), Vector2(32, 16)])
	for i in pts.size(): pts[i] += c
	ci.draw_colored_polygon(pts, Color("ffd23c"))
	pts.append(pts[0])
	ci.draw_polyline(pts, Color("6b4300"), 5, true)

func _draw_ghost(ci: Node2D, i: int, p: Dictionary) -> void:
	var g := _ghost_pos(p)
	var col: Color = Players.COLORS[i]
	var ready_: bool = p.reload <= 0.0
	if ready_ and state == "play":
		var dir := _aim(p)
		for k in 6: ci.draw_circle(g + dir * (62 + k * 26), 6 - k * 0.6, Color(col.darkened(0.15), 0.95 - k * 0.12))
	ci.draw_circle(g + Vector2(5, 26), 34, Color(0, 0, 0, 0.2))
	var body := PackedVector2Array()
	for k in 13: body.append(Vector2.from_angle(PI + PI * k / 12.0) * 34)
	for k in 9: body.append(Vector2(34 - 68 * k / 8.0, 30 + (9 if k % 2 == 0 else -3) + sin(clock * 7 + k) * 3))
	var big := PackedVector2Array()
	for q in body: big.append(g + q * 1.16 + Vector2(0, -1))
	var small := PackedVector2Array()
	for q in body: small.append(g + q)
	ci.draw_colored_polygon(big, Color(0.08, 0.07, 0.12, 0.9))
	ci.draw_colored_polygon(small, col.lightened(0.18))
	var look := (C - g).normalized() * 4.0
	for x in [-12, 12]:
		ci.draw_circle(g + Vector2(x, -5), 10, Color.WHITE)
		ci.draw_circle(g + Vector2(x, -5) + look, 5, Color("16141f"))
	if ready_:
		ci.draw_circle(g + Vector2(30, 16), 15, Color(0.08, 0.07, 0.12))
		ci.draw_circle(g + Vector2(30, 16), 12, Color.WHITE)
	else:
		ci.draw_arc(g + Vector2(30, 16), 11, -PI / 2, -PI / 2 + TAU * (1.0 - p.reload / RELOAD), 20, Color.WHITE, 6)

func _panel(ci: Node2D, r: Rect2, bg: Color, edge: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = edge
	sb.set_border_width_all(7)
	sb.set_corner_radius_all(24)
	ci.draw_style_box(sb, r)

func _draw_hud(ci: Node2D) -> void:
	var corner := [Vector2(30, 30), Vector2(1560, 30), Vector2(30, 920), Vector2(1560, 920)]
	for i in n:
		var p: Dictionary = ps[i]
		var o: Vector2 = corner[i % 4]
		var out: bool = p.st != "on" and state == "play"
		_panel(ci, Rect2(o, Vector2(330, 130)), Color(0.08, 0.07, 0.12, 0.88), Players.COLORS[i].darkened(0.45 if out else 0.0))
		text(ci, o + Vector2(115, 64), Players.NAMES[i], 44, Players.COLORS[i].lightened(0.1))
		text(ci, o + Vector2(265, 62), str(p.pts), 84)
		if teams: text(ci, o + Vector2(115, 106), Players.TEAM_NAME[Players.team(i)], 26, Players.TEAM_COL[Players.team(i)])
	text(ci, Vector2(210, 480), "ROUND", 50, Color("ffe9c4"))
	text(ci, Vector2(210, 565), "%d / %d" % [round_no, rounds], 88)
	var left := MELT_TO - rt
	text(ci, Vector2(1710, 480), "TIME", 50, Color("ffe9c4"))
	text(ci, Vector2(1710, 565), str(ceili(maxf(left, 0.0))), 100, Color("ff7a5e") if left < 5.0 else Color.WHITE)
	if state == "count":
		if round_no == 1:
			_panel(ci, Rect2(400, 18, 1120, 190), Color(0.08, 0.07, 0.12, 0.92), Color("fff4e2"))
			text(ci, Vector2(960, 75), "SUMO BUMPERS", 74, Color("ffd23c"))
			text(ci, Vector2(960, 161), "Push the %s off!  Button = DASH" % ("other team" if teams else "others"), 44)
		text(ci, Vector2(960, 1040), ARENAS[arena][0] + ("" if ARENAS[arena][1] == "" else ":  " + ARENAS[arena][1]), 52, Color("ffe45e"))
		var u := t / (_count_len() / 3.0)
		text(ci, Vector2(960, 552), str(3 - mini(2, int(u))), int(230 - 70 * fposmod(u, 1.0)), Color("fff4e2"))
	elif state == "play":
		if t < 0.5: text(ci, Vector2(960, 552), "GO!", int(200 - 300 * maxf(0.0, t - 0.25)), Color("7dff8c"))
		if step_i < STEPS.size() and STEPS[step_i][0] - rt < WARN and step_i == 0 and round_no == 1:
			text(ci, Vector2(960, 70), "EDGE BREAKS!", 90, Color("ff7a5e"))
	elif state == "end":
		var w: int = ranking[0] if _is_last() else last_order[0]
		var pop := minf(1.0, t * 5.0)
		_panel(ci, Rect2(960 - 560 * pop, 14, 1120 * pop, 196), Color(0.08, 0.07, 0.12, 0.93), Players.COLORS[w])
		if pop >= 1.0:
			var final := _is_last()
			var tie: bool = final and n > 1 and not teams and ps[ranking[0]].pts == ps[ranking[1]].pts
			text(ci, Vector2(960, 88 if tie else 112), "%s WINS%s" % [Players.TEAM_NAME[Players.team(w)] if teams else Players.NAMES[w], "!" if final else " ROUND %d" % round_no], 100 if final else 84, Players.TEAM_COL[Players.team(w)] if teams else Players.COLORS[w].lightened(0.1))
			if tie: text(ci, Vector2(960, 172), "Tie on points: best last round decides", 40)
