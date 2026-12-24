extends Minigame
## CAR FOOTBALL: two against two on a lawn with one big ball. The button is a dash, which also shoots harder.
## A new kind of ball may come after every goal, the goal of the leading team grows, and the last seconds count double.
const PITCH = Rect2(170, 170, 1580, 830)
const MID = Vector2(960, 585)
const CORNER = 150.0          # the corners are round, so the ball never gets stuck there
const GOAL = 135.0            # half the width of a goal
const DEEP = 95.0
const TIME = 90.0
const TARGET = 5
const LATE = 20.0
const TEAM = [0, 1, 1, 0]
const TEAM_COL = [Color("ffd84a"), Color("b98aff")]
const TEAM_NAME = ["TEAM SUN", "TEAM MOON"]
const CAR_R = 29.0
## radius, how hard it flies, rolling loss, name
const BALLS = {"foot": [46.0, 1.0, 0.55, ""], "beach": [72.0, 1.15, 0.8, "BEACH BALL!"], "bowling": [40.0, 0.72, 0.25, "BOWLING BALL!"], "tennis": [30.0, 1.25, 0.4, "TENNIS BALL!"]}

var cars: Array[Car] = []
var cd: Array[float] = []
var dash: Array[float] = []
var goals_by: Array[int] = []
var think: Array = []         # bots: wobble
var goals := [0, 0]
var ball := MID
var bv := Vector2.ZERO
var kind := "foot"
var roll := Vector2.ZERO      # for the pattern
var touched: Array[int] = []  # who had the ball, last one first
var slow_t := 0.0
var state := "count"
var t := 0.0
var clock := 0.0
var left := TIME
var golden := false
var last_beep := -1
var last_team := 0
var shake := 0.0
var pops: Array = []
var puffs: Array = []
var world: Node2D

func _ready() -> void:
	world = Node2D.new()
	add_child(world)
	var lawn := Node2D.new()
	lawn.z_index = -10
	lawn.draw.connect(func(): _draw_pitch(lawn))
	world.add_child(lawn)
	Painter.make(world, _draw_under, 0)
	Painter.make(world, _draw_over, 6)
	Painter.make(self, _draw_hud, 20)
	for i in n:
		var c := Car.new()
		c.max_speed = 470.0
		c.accel = 1000.0
		c.grip = 5.0
		c.turn_rate = 4.8
		world.add_child(c)
		cars.append(c)
		cd.append(0.0); dash.append(0.0); goals_by.append(0)
		think.append({"off": Vector2.ZERO, "t": 0.0})
	if opts.has("rounds"): left = 60.0   # shorter as part of a mix
	Sfx.play_music("race")
	_kickoff("foot")

func _team(i: int) -> int:
	return TEAM[i]

func _own_goal(team: int) -> Vector2:
	return Vector2(PITCH.position.x if team == 0 else PITCH.end.x, MID.y)

## The leaders have more goal to defend.
func _goal_half(team: int) -> float:
	return GOAL + clampf(goals[team] - goals[1 - team], 0, 3) * 26.0

func _kickoff(k: String) -> void:
	kind = k
	state = "count"
	t = 0.0
	last_beep = -1
	ball = MID
	bv = Vector2.ZERO
	slow_t = 0.0
	touched.clear()
	var row := [0, 0]
	for i in n:
		var q := _team(i)
		var side := -1.0 if q == 0 else 1.0
		cars[i].setup(i, MID + Vector2(side * (330 + 170 * row[q]), (-120 if row[q] == 0 else 120) * side), 0.0 if q == 0 else PI)
		cars[i].scale = Vector2.ONE * 1.25
		cars[i].z_index = 3
		row[q] += 1
		cd[i] = 0.0
		dash[i] = 0.0
	if BALLS[k][3] != "": pops.append({"pos": Vector2(960, 330), "s": BALLS[k][3], "t": 0.0, "c": Color("ffe66b"), "size": 90})

func _physics_process(dt: float) -> void:
	if over: return
	t += dt
	clock += dt
	shake = maxf(0.0, shake - shake * 7.0 * dt - 2.0 * dt)
	world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	for p in puffs:
		p.t += dt
		p.pos += p.vel * dt
	puffs = puffs.filter(func(p): return p.t < p.life)
	for p in pops: p.t += dt
	pops = pops.filter(func(p): return p.t < 1.6)
	match state:
		"count":
			var b := int(t / 0.6)
			if b != last_beep and b < 3:
				last_beep = b
				Sfx.play("beep")
			if t >= 1.8:
				state = "play"
				Sfx.play("go")
		"play":
			_play(dt)
		"goal":
			_cars(dt)
			_move_ball(dt)
			if t > 2.0:
				if golden or goals.max() >= TARGET or (left <= 0.0 and goals[0] != goals[1]): _end()
				else: _kickoff("foot" if randf() < 0.45 else ["beach", "bowling", "tennis"].pick_random())

func _play(dt: float) -> void:
	var was := left
	left -= dt
	if was > LATE and left <= LATE: pops.append({"pos": Vector2(960, 330), "s": "GOALS COUNT DOUBLE!", "t": 0.0, "c": Color("ff8a5c"), "size": 90})
	if left < 5.0 and left > 0.0 and int(was) != int(left): Sfx.play("beep", -4, 1.3)
	if left <= 0.0 and not golden:
		if goals[0] != goals[1]:
			_end()
			return
		golden = true
		pops.append({"pos": Vector2(960, 330), "s": "GOLDEN GOAL!", "t": 0.0, "c": Color("ffcf3a"), "size": 110})
		Sfx.play("win", -6, 1.3)
	_cars(dt)
	_move_ball(dt)
	# Nobody can get it out? Throw in a new one.
	slow_t = slow_t + dt if bv.length() < 45.0 and ball.distance_to(MID) > 90.0 else 0.0
	if slow_t > 4.0 or (golden and left < -45.0 and ball.distance_to(MID) > 90.0 and slow_t > 1.5):
		_puff(ball, 16, Color.WHITE, 260)
		ball = MID
		bv = Vector2.ZERO
		slow_t = 0.0
		Sfx.play("pop")

func _end() -> void:
	var best := 0 if goals[0] > goals[1] else 1
	var order := range(n)
	order.sort_custom(func(a, b):
		if _team(a) != _team(b): return _team(a) == best
		return goals_by[a] > goals_by[b] if goals_by[a] != goals_by[b] else a < b)
	finish(order)

# ---------------------------------------------------------------- cars
func _cars(dt: float) -> void:
	for i in n:
		var c := cars[i]
		var inp := {"turn": 0.0, "throttle": 0.0, "item": false}
		if state == "play" or _team(i) == last_team:   # the scorers may celebrate
			inp = _bot(i, dt) if Players.is_bot(i) else Players.drive_input(i, c.heading)
		cd[i] = maxf(0.0, cd[i] - dt)
		dash[i] = maxf(0.0, dash[i] - dt)
		if inp.item and cd[i] <= 0.0:
			cd[i] = 1.6
			dash[i] = 0.4
			c.boost_t = 0.28
			c.vel = Vector2.from_angle(c.heading) * maxf(c.vel.length(), 420.0)
			Sfx.play("boost", -6, randf_range(0.95, 1.1))
		if dash[i] > 0.0 and randf() < 0.6: _puff(c.position, 1, Players.COLORS[i].lightened(0.5), 40)
		c.drive(dt, inp.turn, inp.throttle)
		var p := c.position
		c.position = _inside(p, CAR_R)
		var nn := c.position - p
		if nn.length() > 0.01:
			nn = nn.normalized()
			var into := c.vel.dot(nn)
			if into < 0.0: c.vel -= nn * into * 1.3
	for a in n:
		for b in range(a + 1, n):
			var hard := Car.collide(cars[a], cars[b], 1.0)
			if hard > 140.0:
				Sfx.play("bump", clampf(hard / 120.0 - 10.0, -10.0, 0.0))
				_puff((cars[a].position + cars[b].position) * 0.5, 5, Color("fff4dc"), 140)
				for q in [[a, b], [b, a]]:   # a dash knocks an opponent about
					if dash[q[0]] > 0.0 and _team(q[0]) != _team(q[1]) and hard > 330.0: cars[q[1]].spin(0.5)

## Nearest point of the pitch with round corners.
func _inside(p: Vector2, r: float) -> Vector2:
	var box := PITCH.grow(-r)
	var q := p.clamp(box.position, box.end)
	var core := PITCH.grow(-CORNER)
	var k := q.clamp(core.position, core.end)
	var d := q - k
	if d.x != 0.0 and d.y != 0.0 and d.length() > CORNER - r: q = k + d.normalized() * (CORNER - r)
	return q

func _bot(i: int, dt: float) -> Dictionary:
	var c := cars[i]
	var q := _team(i)
	var w: Dictionary = think[i]
	w.t -= dt
	var skill := float(Players.roster[i].get("skill", 0.8))
	if w.t <= 0.0:
		w.t = randf_range(0.4, 0.9)
		w.off = Vector2.from_angle(randf() * TAU) * randf_range(0.0, 95.0) * (1.35 - skill)
	if state == "goal": return Players.point_at(Vector2.from_angle(clock * 5.0 + i), c.heading)   # victory circles
	var target := _own_goal(1 - q)
	var mine := _own_goal(q)
	var there := ball + bv * 0.28
	var first := true   # is a team mate better placed?
	for j in n:
		if j != i and _team(j) == q and cars[j].position.distance_to(there) + (40.0 if j < i else 0.0) < c.position.distance_to(there): first = false
	var go: Vector2
	var shoot := false
	if first:
		var aim := (target - there).normalized()
		var br: float = BALLS[kind][0]
		var behind := there - aim * (br + 62.0)
		var to_ball := (there - c.position).normalized()
		if to_ball.dot(aim) > 0.72:
			go = there + w.off * 0.35
			shoot = c.position.distance_to(there) < 190.0 and to_ball.dot(Vector2.from_angle(c.heading)) > 0.94
		else:   # drive round the ball, not through it
			go = behind + w.off * 0.5
			if (behind - c.position).normalized().dot(to_ball) > 0.75 and c.position.distance_to(behind) > br: go += aim.orthogonal() * (br + 90.0) * (1.0 if aim.orthogonal().dot(c.position - there) > 0.0 else -1.0)
	else:
		go = mine.lerp(there, 0.42) + w.off
	return Players.point_at((go - c.position) / 60.0, c.heading, shoot and randf() < 3.0 * dt)

# ---------------------------------------------------------------- ball
func _move_ball(dt: float) -> void:
	var b: Array = BALLS[kind]
	var r: float = b[0]
	for i in n:
		var c := cars[i]
		var d := ball - c.position
		var dist := d.length()
		if dist >= r + CAR_R: continue
		var nn := d / dist if dist > 0.01 else Vector2.RIGHT
		ball = c.position + nn * (r + CAR_R)
		var rel := (c.vel - bv).dot(nn)
		if rel <= 0.0: continue
		var kick := rel * 1.45 * float(b[1]) * (1.35 if dash[i] > 0.0 else 1.0) + 40.0
		bv = (bv + nn * kick).limit_length(1250.0)
		c.vel -= nn * rel * (0.55 if kind == "bowling" else 0.25)
		touched.erase(i)
		touched.push_front(i)
		if kick > 160.0:
			Sfx.play("bump", clampf(kick / 110.0 - 9.0, -9.0, 1.0), {"foot": 1.2, "beach": 0.8, "bowling": 0.6, "tennis": 1.5}[kind])
			_puff(ball - nn * r, 5, Color.WHITE, 150)
			if kick > 800.0: shake = maxf(shake, 7.0)
	bv *= exp(-float(b[2]) * dt)
	ball += bv * dt
	roll += bv * dt / r
	for q in 2:   # in the mouth of a goal?
		var g := _own_goal(q)
		var s := -1.0 if q == 0 else 1.0
		var half := _goal_half(q)
		if absf(ball.y - g.y) < half - r * 0.55 and (ball.x - g.x) * s > -r - 2.0:
			if state == "play" and (ball.x - g.x) * s > r * 0.35: _goal(1 - q)
			if (ball.x - g.x) * s > DEEP - r:   # the net
				ball.x = g.x + s * (DEEP - r)
				bv *= 0.2
			ball.y = clampf(ball.y, g.y - half + minf(r, half * 0.9), g.y + half - minf(r, half * 0.9))
			return
	var p := ball
	ball = _inside(ball, r)
	var out := ball - p
	if out.length() > 0.01:
		var nn := out.normalized()
		var into := bv.dot(nn)
		if into < 0.0:
			bv -= nn * into * 1.8
			if into < -200.0: Sfx.play("bump", -10, 0.8)
		bv += nn * 25.0

func _goal(team: int) -> void:
	var worth := 2 if left <= LATE and not golden else 1
	goals[team] += worth
	last_team = team
	var who := -1
	for i in touched:
		if _team(i) == team:
			who = i
			break
	var own := touched.size() > 0 and _team(touched[0]) != team
	if who >= 0: goals_by[who] += worth
	var s := "GOAL!" if own or who < 0 else "%s SCORES!" % Players.NAMES[who]
	pops.append({"pos": Vector2(960, 420), "s": s + ("  x2" if worth == 2 else ""), "t": 0.0, "c": TEAM_COL[team], "size": 120})
	if own: pops.append({"pos": Vector2(960, 540), "s": "%s, WRONG GOAL!" % Players.NAMES[touched[0]], "t": 0.0, "c": Players.COLORS[touched[0]], "size": 56})
	_puff(ball, 50, TEAM_COL[team], 620)
	shake = 16.0
	Sfx.play("win", -3)
	Sfx.play("boom", -9, 1.4)
	state = "goal"
	t = 0.0

func _puff(p: Vector2, k: int, col: Color, sp: float) -> void:
	for q in k: puffs.append({"pos": p, "vel": Vector2.from_angle(randf() * TAU) * randf_range(0.2, 1.0) * sp, "r": randf_range(6, 14), "t": 0.0, "life": randf_range(0.3, 0.8), "col": col.lightened(randf() * 0.4)})

# ---------------------------------------------------------------- drawing
func _outline(g: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var core := PITCH.grow(-CORNER)
	for q in [[core.end, 0.0], [Vector2(core.position.x, core.end.y), PI * 0.5], [core.position, PI], [Vector2(core.end.x, core.position.y), PI * 1.5]]:
		for k in 13: out.append(q[0] + Vector2.from_angle(q[1] + k * PI / 24.0) * (CORNER + g))
	return out

func _draw_pitch(ci: Node2D) -> void:
	ci.draw_rect(Rect2(-60, -60, 2040, 1200), Color("8a5a3a"))
	for k in 9: ci.draw_line(Vector2(-60, k * 140), Vector2(1980, k * 140), Color("75492d"), 5.0)
	var sh := _outline(48)
	for k in sh.size(): sh[k] += Vector2(10, 14)
	ci.draw_colored_polygon(sh, Color(0, 0, 0, 0.3))
	ci.draw_colored_polygon(_outline(46), Color("dfe5ee"))
	ci.draw_colored_polygon(_outline(38), Color("d2453c"))
	ci.draw_colored_polygon(_outline(12), Color("f4f6fa"))
	ci.draw_colored_polygon(_outline(4), Color("4fa84a"))
	var full := _outline(0)
	for k in 10:   # mown stripes, cut to the shape of the pitch
		if k % 2: continue
		var x := PITCH.position.x + k * PITCH.size.x / 10.0
		var w := PITCH.size.x / 10.0
		for poly in Geometry2D.intersect_polygons(full, PackedVector2Array([Vector2(x, 0), Vector2(x + w, 0), Vector2(x + w, 1080), Vector2(x, 1080)])): ci.draw_colored_polygon(poly, Color("5cb856"))
	var white := Color(1, 1, 1, 0.75)
	ci.draw_line(Vector2(MID.x, PITCH.position.y), Vector2(MID.x, PITCH.end.y), white, 6.0)
	ci.draw_arc(MID, 130.0, 0, TAU, 64, white, 6.0)
	ci.draw_circle(MID, 11.0, white)
	for s in [-1.0, 1.0]:
		var gx := PITCH.position.x if s < 0.0 else PITCH.end.x
		ci.draw_polyline(PackedVector2Array([Vector2(gx, MID.y - 240), Vector2(gx - s * 190, MID.y - 240), Vector2(gx - s * 190, MID.y + 240), Vector2(gx, MID.y + 240)]), white, 6.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in 260:
		var p := Vector2(rng.randf_range(PITCH.position.x + 40, PITCH.end.x - 40), rng.randf_range(PITCH.position.y + 40, PITCH.end.y - 40))
		ci.draw_line(p, p + Vector2(rng.randf_range(-4, 4), -9), Color("3f9140"), 2.5)

func _draw_under(ci: Node2D) -> void:
	for q in 2:   # goals: floor in the team colour, net, posts
		var g := _own_goal(q)
		var s := -1.0 if q == 0 else 1.0
		var h := _goal_half(q)
		var box := Rect2(minf(g.x - s * 6.0, g.x + s * DEEP), g.y - h, DEEP + 6.0, h * 2.0)
		ci.draw_rect(box, TEAM_COL[q].darkened(0.45))
		for k in range(0, int(h * 2.0) + 1, 24): ci.draw_line(Vector2(box.position.x, box.position.y + k), Vector2(box.end.x, box.position.y + k), Color(1, 1, 1, 0.4), 2.0)
		for k in range(0, int(DEEP) + 1, 24): ci.draw_line(Vector2(box.position.x + k, box.position.y), Vector2(box.position.x + k, box.end.y), Color(1, 1, 1, 0.4), 2.0)
		ci.draw_polyline(PackedVector2Array([Vector2(g.x, g.y - h), Vector2(g.x + s * DEEP, g.y - h), Vector2(g.x + s * DEEP, g.y + h), Vector2(g.x, g.y + h)]), TEAM_COL[q], 12.0)
		for y in [-h, h]: ci.draw_circle(g + Vector2(0, y), 13.0, Color.WHITE)
	for k in 22:   # the crowd: board game pawns that jump for their team
		var fan := k % 2
		var p := Vector2(330 + (k % 11) * 126, 132 if k < 11 else 1060)
		if state == "goal" and fan == last_team: p.y -= 22.0 * absf(sin(clock * 11.0 + k))
		else: p.y -= 3.0 * absf(sin(clock * 2.0 + k * 1.7))
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-15, 14), p + Vector2(15, 14), p + Vector2(6, -14), p + Vector2(-6, -14)]), TEAM_COL[fan].darkened(0.25))
		ci.draw_circle(p + Vector2(0, -20), 12.0, TEAM_COL[fan])
	for i in n:
		ci.draw_circle(cars[i].position, 43.0, Color(TEAM_COL[_team(i)], 0.35))
		ci.draw_arc(cars[i].position, 43.0, 0, TAU, 32, TEAM_COL[_team(i)], 5.0)
		if cd[i] > 0.0: ci.draw_arc(cars[i].position, 51.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - cd[i] / 1.6), 28, Color(1, 1, 1, 0.8), 4.0)

func _draw_over(ci: Node2D) -> void:
	var r: float = BALLS[kind][0]
	ci.draw_circle(ball + Vector2(8, 12), r, Color(0, 0, 0, 0.28))
	match kind:
		"foot":
			ci.draw_circle(ball, r, Color("20202a"))
			ci.draw_circle(ball, r - 3.0, Color("f7f8fb"))
			_spots(ci, r - 3.0, 0.34, Color("262630"))
		"beach":
			var a := roll.x + roll.y
			for k in 6:
				var p := PackedVector2Array([ball])
				for q in 9: p.append(ball + Vector2.from_angle(a + (k + q / 8.0) * TAU / 6.0) * r)
				ci.draw_colored_polygon(p, [Color("ff5f5f"), Color.WHITE, Color("4aa8ff"), Color.WHITE, Color("ffd23c"), Color.WHITE][k])
			ci.draw_circle(ball, 11.0, Color.WHITE)
			ci.draw_arc(ball, r, 0, TAU, 48, Color("30304a"), 3.0)
		"bowling":
			ci.draw_circle(ball, r, Color("14162a"))
			ci.draw_circle(ball, r - 3.0, Color("2f3f8c"))
			for k in 3:
				var v := _on_ball(Vector3(0.28 * cos(k * TAU / 3.0), 0.28 * sin(k * TAU / 3.0), 1.0).normalized())
				if v.z > 0.1: ci.draw_circle(ball + Vector2(v.x, v.y) * r, 5.5 * v.z + 1.0, Color("0c0e1c"))
		"tennis":
			ci.draw_circle(ball, r, Color("6a7f12"))
			ci.draw_circle(ball, r - 2.5, Color("d4ee3c"))
			ci.draw_arc(ball + Vector2.from_angle(roll.x + roll.y) * r * 1.15, r * 0.85, roll.x + roll.y + PI * 0.68, roll.x + roll.y + PI * 1.32, 14, Color.WHITE, 4.0)
	ci.draw_circle(ball + Vector2(-0.35, -0.4) * r, r * 0.22, Color(1, 1, 1, 0.45))
	for p in puffs:
		var f := clampf(1.0 - p.t / p.life, 0.0, 1.0)
		ci.draw_circle(p.pos, p.r * f, Color(p.col, f))
	for i in n:
		if state == "count" or not Players.is_bot(i) and clock < 6.0: Minigame.text(ci, cars[i].position + Vector2(0, 66), Players.NAMES[i], 26, Players.COLORS[i])

## Turns a point on the ball by how far it has rolled.
func _on_ball(v: Vector3) -> Vector3:
	return v.rotated(Vector3.UP, roll.x).rotated(Vector3.RIGHT, -roll.y)

func _spots(ci: Node2D, r: float, size: float, col: Color) -> void:
	var g := 1.618
	for s in [-1.0, 1.0]:
		for u in [-1.0, 1.0]:
			for v in [Vector3(0, s, u * g), Vector3(s, u * g, 0), Vector3(u * g, 0, s)]:
				var w := _on_ball((v as Vector3).normalized())
				if w.z > -0.1:   # flattened towards the edge
					var c := Vector2(w.x, w.y)
					var p := PackedVector2Array()
					for k in 10:
						var e := Vector2.from_angle(k * TAU / 10.0) * size * r
						var out := c.normalized() if c.length() > 0.01 else Vector2.RIGHT
						e -= out * e.dot(out) * (1.0 - maxf(w.z, 0.12))
						p.append(ball + (c * r + e).limit_length(r))
					if Geometry2D.triangulate_polygon(p).size() > 0: ci.draw_colored_polygon(p, col)

func _draw_hud(ci: Node2D) -> void:
	ci.draw_rect(Rect2(490, 0, 940, 96), Color(0.07, 0.06, 0.13, 0.85))
	for q in 2:
		var s := -1.0 if q == 0 else 1.0
		Minigame.text(ci, Vector2(960 + s * 320, 47), TEAM_NAME[q], 38, TEAM_COL[q])
		Minigame.text(ci, Vector2(960 + s * 135, 47), str(goals[q]), 74, TEAM_COL[q])
	var hot := left < LATE
	Minigame.text(ci, Vector2(960, 47), "GOLD" if golden else str(maxi(0, ceili(left))), 46 if golden else 60, Color("ffcf3a") if golden else Color("ff8a5c") if hot else Color.WHITE)
	for p in pops: Minigame.text(ci, p.pos - Vector2(0, p.t * 20.0), p.s, p.size, p.c)
	if state == "count" and clock < 2.0:
		Minigame.text(ci, Vector2(960, 330), "CAR FOOTBALL", 120, Color("ffe66b"))
		Minigame.text(ci, Vector2(960, 800), "Push the ball into the other goal. Button: dash and shoot", 46)
