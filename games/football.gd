extends Minigame
## CAR FOOTBALL: two against two, or everybody for themselves with a goal on each side. One big ball. The button is a dash, which also shoots harder.
## A new kind of ball may come after every goal, the goal of the leading team grows, and the last seconds count double.
const WIDE = Rect2(170, 170, 1580, 830)
const SQUARE = Rect2(400, 170, 1120, 830)      # all for all: a goal on every side
const MID = Vector2(960, 585)
const CORNER = 150.0          # the corners are round, so the ball never gets stuck there
const GOAL = 135.0            # half the width of a goal
const DEEP = 95.0
const TIME = 90.0
const TARGET = 5
const LATE = 20.0
const CAR_R = 29.0
## radius, how hard it flies, rolling loss, name
const BALLS = {"foot": [46.0, 1.0, 0.55, ""], "beach": [72.0, 1.15, 0.8, "BEACH BALL!"], "bowling": [40.0, 0.72, 0.25, "BOWLING BALL!"], "tennis": [30.0, 1.25, 0.4, "TENNIS BALL!"]}

## Presents lie on the pitch and work at once when you drive over them. id: name, seconds, colour
const GIFTS = {"magnet": ["MAGNET!", 5.0, "ff5a5a"], "boot": ["BIG BOOT!", 7.0, "ffb03a"], "giant": ["GIANT!", 7.0, "8be05a"],
	"wall": ["GOAL CLOSED!", 7.0, "7fd6ff"], "freeze": ["BALL FROZEN!", 2.0, "c9f1ff"], "tornado": ["TORNADO!", 5.5, "c7c9d6"]}
var gifts := true
var boxes: Array = []         # {pos, kind, t}
var box_t := 4.0
var power: Array = []         # per car: {kind: seconds left}
var size: Array[float] = []   # per car, eased
var wall: Array[float] = []   # per side: seconds the goal stays closed
var ice := 0.0                # ball stands still
var storm := {}               # {pos, t, by}
var cars: Array[Car] = []
var cd: Array[float] = []
var dash: Array[float] = []
var goals_by: Array[int] = []
var think: Array = []         # bots: wobble
var goals: Array = [0, 0]     # per side: a team, or one player when it is all for all
var teams := true
var pitch := WIDE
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
	teams = n == 4 and int(opts.get("teams", 1)) == 1
	if not teams:
		pitch = SQUARE
		goals.resize(n)
		goals.fill(0)
	gifts = str(opts.get("presents", 1)) != "0"
	wall.resize(goals.size())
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
		power.append({})
		size.append(1.0)
		cd.append(0.0); dash.append(0.0); goals_by.append(0)
		think.append({"off": Vector2.ZERO, "t": 0.0})
	left = float(opts.get("time", TIME))
	if opts.has("rounds"): left = 60.0   # shorter as part of a mix
	Sfx.play_music("race")
	_kickoff(_next_ball(true))

func _next_ball(first := false) -> String:
	if opts.has("ball"): return opts.ball
	return "foot" if first or randf() < 0.45 else ["beach", "bowling", "tennis"].pick_random()

func _team(i: int) -> int:
	return Players.team(i) if teams else i

func _own_goal(team: int) -> Vector2:
	return MID + _out(team) * pitch.size * 0.5

## Which way side k's goal lies: left, right, top, bottom.
func _out(k: int) -> Vector2:
	return [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN][k]

func _deep(k: int) -> float:
	return DEEP if k < 2 else 62.0

func _col(k: int) -> Color:
	return Players.TEAM_COL[k] if teams else Players.COLORS[k]

func _side_name(k: int) -> String:
	return Players.TEAM_NAME[k] if teams else Players.NAMES[k]

## The leaders have more goal to defend.
func _goal_half(team: int) -> float:
	return GOAL + clampf(goals[team] - goals.min(), 0, 3) * (26.0 if teams else 16.0)

func _kickoff(k: String) -> void:
	kind = k
	state = "count"
	t = 0.0
	last_beep = -1
	ball = MID
	bv = Vector2.ZERO
	slow_t = 0.0
	touched.clear()
	boxes.clear()
	wall.fill(0.0)
	ice = 0.0
	storm = {}
	box_t = 3.0
	var row := [0, 0]
	for i in n:
		var q := _team(i)
		var side := -1.0 if q == 0 else 1.0
		if teams: cars[i].setup(i, MID + Vector2(side * (330 + 170 * row[q]), (-120 if row[q] == 0 else 120) * side), 0.0 if q == 0 else PI)
		else: cars[i].setup(i, MID + _out(i) * 300.0, (-_out(i)).angle())
		cars[i].scale = Vector2.ONE * 1.25
		cars[i].z_index = 3
		if teams: row[q] += 1
		cd[i] = 0.0
		dash[i] = 0.0
		power[i] = {}
		size[i] = 1.0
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
				if not _tied() and (golden or goals.max() >= TARGET or left <= 0.0) or left < -70.0: _end()
				else: _kickoff(_next_ball())

func _play(dt: float) -> void:
	var was := left
	left -= dt
	if was > LATE and left <= LATE: pops.append({"pos": Vector2(960, 330), "s": "GOALS COUNT DOUBLE!", "t": 0.0, "c": Color("ff8a5c"), "size": 90})
	if left < 5.0 and left > 0.0 and int(was) != int(left): Sfx.play("beep", -4, 1.3)
	if left <= 0.0 and not golden:
		if not _tied():
			_end()
			return
		golden = true
		pops.append({"pos": Vector2(960, 330), "s": "GOLDEN GOAL!", "t": 0.0, "c": Color("ffcf3a"), "size": 110})
		Sfx.play("win", -6, 1.3)
	if gifts: _gifts(dt)
	_cars(dt)
	_move_ball(dt)
	# Nobody can get it out? Throw in a new one.
	slow_t = slow_t + dt if ice <= 0.0 and bv.length() < 45.0 and ball.distance_to(MID) > 90.0 else 0.0
	if slow_t > 4.0 or (golden and left < -45.0 and ball.distance_to(MID) > 90.0 and slow_t > 1.5):
		_puff(ball, 16, Color.WHITE, 260)
		ball = MID
		bv = Vector2.ZERO
		slow_t = 0.0
		Sfx.play("pop")

## Nobody is alone in front.
func _tied() -> bool:
	return goals.size() > 1 and goals.count(goals.max()) > 1

func _end() -> void:
	var best := goals.find(goals.max())
	var order := range(n)
	order.sort_custom(func(a, b):
		if teams and _team(a) != _team(b): return _team(a) == best
		if not teams and goals[a] != goals[b]: return goals[a] > goals[b]
		return goals_by[a] > goals_by[b] if goals_by[a] != goals_by[b] else a < b)
	finish(order)

# ---------------------------------------------------------------- presents
func _has(i: int, what: String) -> bool:
	return power[i].get(what, 0.0) > 0.0

func _gifts(dt: float) -> void:
	for i in n:
		for k in power[i]: power[i][k] = maxf(0.0, power[i][k] - dt)
	for q in wall.size(): wall[q] = maxf(0.0, wall[q] - dt)
	ice = maxf(0.0, ice - dt)
	box_t -= dt
	if box_t <= 0.0 and boxes.size() < 2:
		box_t = randf_range(4.0, 6.5)
		_drop_box()
	for b in boxes:
		b.t += dt
		if b.t < 0.4: continue
		for i in n:
			if cars[i].position.distance_to(b.pos) < CAR_R * size[i] + 34.0:
				_take(i, b.kind)
				b.t = 99.0
				break
	boxes = boxes.filter(func(b): return b.t < 14.0)
	for i in n:
		if _has(i, "magnet") and ice <= 0.0:   # the ball wants to be in front of this car
			var to := cars[i].position + Vector2.from_angle(cars[i].heading) * (float(BALLS[kind][0]) + 30.0) - ball
			if to.length() < 430.0: bv += to.normalized() * 1500.0 * dt - bv * 1.2 * dt
	if storm.is_empty(): return
	storm.t += dt
	if storm.t > GIFTS.tornado[1]:
		storm = {}
		return
	var aim := _own_goal(1 - _team(storm.by)) if teams else _easiest(storm.by, storm.pos)
	storm.pos += ((aim - storm.pos).normalized() * 125.0 + Vector2.from_angle(clock * 2.3) * 110.0) * dt
	storm.pos = _inside(storm.pos, 90.0)
	var f := clampf(minf(storm.t, GIFTS.tornado[1] - storm.t) / 0.6, 0.0, 1.0)
	if ice <= 0.0: bv += _suck(ball, 330.0) * f * 1500.0 * dt - bv * 0.9 * f * float(ball.distance_to(storm.pos) < 200.0) * dt
	for i in n:
		if _team(i) != _team(storm.by): cars[i].vel += _suck(cars[i].position, 230.0) * f * 1300.0 * dt

## Inwards and round, weaker further out.
func _suck(p: Vector2, reach: float) -> Vector2:
	var d: Vector2 = storm.pos - p
	if d.length() > reach or d.length() < 1.0: return Vector2.ZERO
	return (d.normalized() + d.normalized().orthogonal() * 0.8) * (1.0 - d.length() / reach * 0.6)

## Not under anybody's wheels, and rather near a car of the side that is behind.
func _drop_box() -> void:
	var low := range(n).filter(func(i): return goals[_team(i)] == goals.min())
	var friend: Vector2 = cars[low.pick_random()].position
	var best := Vector2.ZERO
	var top := INF
	for k in 8:
		var p := _inside(Vector2(randf_range(pitch.position.x, pitch.end.x), randf_range(pitch.position.y, pitch.end.y)), 110.0)
		var near := INF
		for c in cars: near = minf(near, c.position.distance_to(p))
		var v := p.distance_to(friend) + (2000.0 if near < 170.0 else 0.0)
		if v < top:
			top = v
			best = p
	boxes.append({"pos": best, "kind": str(opts.get("gift", GIFTS.keys().pick_random())), "t": 0.0})
	Sfx.play("pop", -8, 1.3)

func _take(i: int, what: String) -> void:
	var g: Array = GIFTS[what]
	match what:
		"wall": wall[_team(i)] = g[1]
		"freeze":
			ice = g[1]
			bv = Vector2.ZERO
		"tornado": storm = {"pos": cars[i].position, "t": 0.0, "by": i}
		_: power[i][what] = g[1]
	Sfx.play("pick")
	_puff(cars[i].position, 14, Color(g[2]), 260)
	pops.append({"pos": cars[i].position + Vector2(0, -60), "s": g[0], "t": 0.0, "c": Color(g[2]).lightened(0.2), "size": 48})

func _icon(ci: Node2D, what: String, p: Vector2, s: float) -> void:
	var col := Color(GIFTS[what][2])
	match what:
		"magnet":
			ci.draw_arc(p + Vector2(0, 2) * s, 11.0 * s, 0, PI, 16, col, 8.0 * s)
			for x in [-11.0, 11.0]:
				ci.draw_rect(Rect2(p + Vector2(x - 4.0, -9.0) * s, Vector2(8, 11) * s), col)
				ci.draw_rect(Rect2(p + Vector2(x - 4.0, -14.0) * s, Vector2(8, 6) * s), Color("8d93a3"))
		"boot":
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-11, -15) * s, p + Vector2(2, -15) * s, p + Vector2(3, -1) * s, p + Vector2(16, 5) * s, p + Vector2(16, 12) * s, p + Vector2(-11, 12) * s]), col.darkened(0.25))
			for x in [-7.0, 2.0, 11.0]: ci.draw_rect(Rect2(p + Vector2(x - 2.0, 12) * s, Vector2(4, 4) * s), Color("33303f"))
		"giant":
			for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				var o: Vector2 = d.orthogonal()
				ci.draw_colored_polygon(PackedVector2Array([p + d * 17.0 * s, p + (d * 7.0 + o * 8.0) * s, p + (d * 7.0 - o * 8.0) * s]), col.darkened(0.2))
			ci.draw_circle(p, 5.0 * s, col.darkened(0.2))
		"wall":
			for y in 3:
				for x in 2: ci.draw_rect(Rect2(p + Vector2(-15.0 + x * 15.5 + (3.0 if y == 1 else 0.0), -12.0 + y * 8.5) * s, Vector2(13, 7) * s), col.darkened(0.25))
		"freeze":
			for k in 3: ci.draw_line(p - Vector2.from_angle(k * PI / 3.0) * 15.0 * s, p + Vector2.from_angle(k * PI / 3.0) * 15.0 * s, Color("3fa9dd"), 4.0 * s)
		"tornado":
			for k in 4: ci.draw_line(p + Vector2(-15 + k * 3.5, -12 + k * 8) * s, p + Vector2(15 - k * 3.5, -12 + k * 8) * s, Color("6d7285"), 4.5 * s)

func _draw_gifts(ci: Node2D) -> void:
	for q in wall.size():
		if wall[q] <= 0.0 or wall[q] < 1.5 and int(wall[q] * 8.0) % 2 == 0: continue   # blinks before it goes
		var w := _out(q).orthogonal() * _goal_half(q)
		ci.draw_line(_own_goal(q) - w, _own_goal(q) + w, Color("4aa5cf"), 26.0)
		ci.draw_line(_own_goal(q) - w, _own_goal(q) + w, Color("c9f1ff"), 16.0)
	for b in boxes:
		if b.t > 12.0 and int(b.t * 8.0) % 2 == 0: continue
		var s := minf(1.0, b.t * 3.0) * (1.0 + 0.06 * sin(clock * 5.0))
		ci.draw_circle(b.pos + Vector2(5, 9), 34.0 * s, Color(0, 0, 0, 0.25))
		ci.draw_circle(b.pos, 35.0 * s, Color(GIFTS[b.kind][2]))
		ci.draw_circle(b.pos, 29.0 * s, Color("fffaf0"))
		_icon(ci, b.kind, b.pos, 1.15 * s)
	for i in n:
		var k := 0
		for what in power[i]:
			var left_: float = power[i][what]
			if left_ <= 0.0: continue
			var p := cars[i].position + Vector2(-46 + k * 46, -62.0 * size[i])
			ci.draw_circle(p, 20.0, Color("fffaf0"))
			_icon(ci, what, p, 0.7)
			ci.draw_arc(p, 21.0, -PI * 0.5, -PI * 0.5 + TAU * left_ / float(GIFTS[what][1]), 28, Color(GIFTS[what][2]).darkened(0.1), 5.0)
			k += 1
		if _has(i, "magnet") and ball.distance_to(cars[i].position) < 470.0:
			for q in 3: ci.draw_arc(cars[i].position, 60.0 + fposmod(q * 40.0 - clock * 120.0, 120.0), cars[i].heading - 0.7, cars[i].heading + 0.7, 14, Color(1, 0.4, 0.4, 0.5), 5.0)
	if ice > 0.0:
		var r: float = BALLS[kind][0]
		ci.draw_rect(Rect2(ball - Vector2.ONE * (r + 9), Vector2.ONE * (r + 9) * 2), Color(0.75, 0.93, 1.0, 0.5))
		ci.draw_rect(Rect2(ball - Vector2.ONE * (r + 9), Vector2.ONE * (r + 9) * 2), Color("e9faff"), false, 5.0)
	if not storm.is_empty():
		var f := clampf(minf(storm.t, GIFTS.tornado[1] - storm.t) / 0.6, 0.0, 1.0)
		ci.draw_circle(storm.pos, 90.0 * f, Color(0.35, 0.36, 0.45, 0.25))
		for k in 9:
			var a := clock * (9.0 - k * 0.4) + k
			ci.draw_arc(storm.pos + Vector2(sin(clock * 3.0 + k * 0.5) * 8.0, -k * 15.0), (16.0 + k * 10.0) * f, a, a + 4.6, 22, Color(0.93, 0.94, 1.0, 0.75 * f), 8.0)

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
		size[i] = move_toward(size[i], 1.8 if _has(i, "giant") else 1.0, 1.6 * dt)
		c.scale = Vector2.ONE * 1.25 * size[i]
		c.mass = size[i] * size[i]
		c.drive(dt, inp.turn, inp.throttle)
		var p := c.position
		c.position = _inside(p, CAR_R * size[i])
		var nn := c.position - p
		if nn.length() > 0.01:
			nn = nn.normalized()
			var into := c.vel.dot(nn)
			if into < 0.0: c.vel -= nn * into * 1.3
	for a in n:
		for b in range(a + 1, n):
			var hard := Car.collide(cars[a], cars[b], 1.0, (size[a] + size[b]) * 0.5)
			if hard > 140.0:
				Sfx.play("bump", clampf(hard / 120.0 - 10.0, -10.0, 0.0))
				_puff((cars[a].position + cars[b].position) * 0.5, 5, Color("fff4dc"), 140)
				for q in [[a, b], [b, a]]:   # a dash knocks an opponent about
					if dash[q[0]] > 0.0 and _team(q[0]) != _team(q[1]) and hard > 330.0: cars[q[1]].spin(0.5)

## Nearest point of the pitch with round corners.
func _inside(p: Vector2, r: float) -> Vector2:
	var box := pitch.grow(-r)
	var q := p.clamp(box.position, box.end)
	var core := pitch.grow(-CORNER)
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
	var mine := _own_goal(q)
	var there := ball + bv * 0.28
	var target := _own_goal(1 - q) if teams else _easiest(i, there)
	var first := true   # is a team mate better placed?
	for j in n:
		if j != i and _team(j) == q and cars[j].position.distance_to(there) + (40.0 if j < i else 0.0) < c.position.distance_to(there): first = false
	if not teams:   # two may fight for the ball, the others wait near their goal unless it comes to them
		var closer := 0
		for j in n:
			if j != i and cars[j].position.distance_to(there) < c.position.distance_to(there): closer += 1
		first = closer < 2 or there.distance_to(mine) < 330.0
	var go: Vector2
	var shoot := false
	for x in boxes:   # a present close by is worth a small detour
		var d: float = c.position.distance_to(x.pos)
		if d < (190.0 if first else 420.0) and d < there.distance_to(mine): return Players.point_at(x.pos - c.position, c.heading)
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

## All for all: the goal that lies best for somebody at this place; a leader's goal is a little more attractive.
func _easiest(i: int, there: Vector2) -> Vector2:
	var best := MID
	var top := -INF
	for k in n:
		if k == i: continue
		var g := _own_goal(k)
		var v: float = (g - there).normalized().dot((there - cars[i].position).normalized()) + 0.12 * goals[k] - there.distance_to(g) / 1500.0
		if v > top:
			top = v
			best = g
	return best

# ---------------------------------------------------------------- ball
func _move_ball(dt: float) -> void:
	var b: Array = BALLS[kind]
	var r: float = b[0]
	for i in n:
		var c := cars[i]
		var d := ball - c.position
		var dist := d.length()
		var cr := CAR_R * size[i]
		if dist >= r + cr: continue
		var nn := d / dist if dist > 0.01 else Vector2.RIGHT
		if ice > 0.0:   # frozen: the car bounces off
			c.position = ball - nn * (r + cr)
			c.vel -= nn * maxf(0.0, c.vel.dot(nn)) * 1.3
			continue
		ball = c.position + nn * (r + cr)
		var rel := (c.vel - bv).dot(nn)
		if rel <= 0.0: continue
		var kick := rel * 1.45 * float(b[1]) * (1.35 if dash[i] > 0.0 else 1.0) * (1.6 if _has(i, "boot") else 1.0) + 40.0
		if Players.princess(i):   # her shots know the way
			var aim := (_own_goal(1 - _team(i)) if teams else _easiest(i, ball)) - ball
			nn = nn.slerp(aim.normalized(), 0.55).normalized() if absf(nn.angle_to(aim)) < 2.6 else nn
			kick *= 1.25
		bv = (bv + nn * kick).limit_length(1650.0 if _has(i, "boot") else 1250.0)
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
	for q in goals.size():   # in the mouth of a goal?
		var g := _own_goal(q)
		var o := _out(q)
		var half := _goal_half(q)
		var deep := (ball - g).dot(o)
		var across := (ball - g).dot(o.orthogonal())
		if wall[q] <= 0.0 and absf(across) < half - r * 0.55 and deep > -r - 2.0:
			if state == "play" and deep > r * 0.35: _goal(1 - q if teams else q)
			if deep > _deep(q) - r:   # the net
				deep = _deep(q) - r
				bv *= 0.2
			across = clampf(across, -half + minf(r, half * 0.9), half - minf(r, half * 0.9))
			ball = g + o * deep + o.orthogonal() * across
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

## 2 v 2: `team` has scored. All for all: the ball is in the goal of player `team`.
func _goal(team: int) -> void:
	var worth := 2 if left <= LATE and not golden else 1
	if not teams:
		_goal_all(team, worth)
		return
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
	pops.append({"pos": Vector2(960, 420), "s": s + ("  x2" if worth == 2 else ""), "t": 0.0, "c": _col(team), "size": 120})
	if own: pops.append({"pos": Vector2(960, 540), "s": "%s, WRONG GOAL!" % Players.NAMES[touched[0]], "t": 0.0, "c": Players.COLORS[touched[0]], "size": 56})
	_puff(ball, 50, _col(team), 620)
	shake = 16.0
	Sfx.play("win", -3)
	Sfx.play("boom", -9, 1.4)
	state = "goal"
	t = 0.0

## The last one who touched it, apart from the owner, gets the goal; the owner loses a point (not below zero).
func _goal_all(owner_: int, worth: int) -> void:
	var who := -1
	for i in touched:
		if i != owner_:
			who = i
			break
	goals[owner_] = maxi(0, goals[owner_] - 1)
	if who >= 0:
		goals[who] += worth
		goals_by[who] += worth
	last_team = who
	var col: Color = Color.WHITE if who < 0 else Players.COLORS[who]
	pops.append({"pos": Vector2(960, 420), "s": ("WRONG GOAL!" if who < 0 else "%s SCORES!" % Players.NAMES[who]) + ("  x2" if worth == 2 and who >= 0 else ""), "t": 0.0, "c": col, "size": 120})
	pops.append({"pos": Vector2(960, 540), "s": "%s LETS IT IN" % Players.NAMES[owner_], "t": 0.0, "c": Players.COLORS[owner_], "size": 56})
	_puff(ball, 50, col, 620)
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
	var core := pitch.grow(-CORNER)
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
		var x := pitch.position.x + k * pitch.size.x / 10.0
		var w := pitch.size.x / 10.0
		for poly in Geometry2D.intersect_polygons(full, PackedVector2Array([Vector2(x, 0), Vector2(x + w, 0), Vector2(x + w, 1080), Vector2(x, 1080)])): ci.draw_colored_polygon(poly, Color("5cb856"))
	var white := Color(1, 1, 1, 0.75)
	ci.draw_line(Vector2(MID.x, pitch.position.y), Vector2(MID.x, pitch.end.y), white, 6.0)
	ci.draw_arc(MID, 130.0, 0, TAU, 64, white, 6.0)
	ci.draw_circle(MID, 11.0, white)
	for q in goals.size():
		var g := _own_goal(q)
		var o := _out(q)
		var w := o.orthogonal() * (240.0 if teams else 205.0)
		var in_ := -o * (190.0 if teams else 125.0)
		ci.draw_polyline(PackedVector2Array([g - w, g - w + in_, g + w + in_, g + w]), white, 6.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for k in 260:
		var p := Vector2(rng.randf_range(pitch.position.x + 40, pitch.end.x - 40), rng.randf_range(pitch.position.y + 40, pitch.end.y - 40))
		ci.draw_line(p, p + Vector2(rng.randf_range(-4, 4), -9), Color("3f9140"), 2.5)

func _draw_under(ci: Node2D) -> void:
	for q in goals.size():   # goals: floor in the team colour, net, posts
		var g := _own_goal(q)
		var o := _out(q)
		var h := _goal_half(q)
		var w := o.orthogonal() * h
		var back := g + o * _deep(q)
		var box := Rect2(g - o * 6.0 - w, Vector2.ZERO).expand(back + w).expand(back - w).expand(g - o * 6.0 + w)
		ci.draw_rect(box, _col(q).darkened(0.45))
		for k in range(0, int(box.size.y) + 1, 24): ci.draw_line(Vector2(box.position.x, box.position.y + k), Vector2(box.end.x, box.position.y + k), Color(1, 1, 1, 0.4), 2.0)
		for k in range(0, int(box.size.x) + 1, 24): ci.draw_line(Vector2(box.position.x + k, box.position.y), Vector2(box.position.x + k, box.end.y), Color(1, 1, 1, 0.4), 2.0)
		ci.draw_polyline(PackedVector2Array([g - w, back - w, back + w, g + w]), _col(q), 12.0)
		for y in [-1.0, 1.0]: ci.draw_circle(g + w * y, 13.0, Color.WHITE)
	for k in 22:   # the crowd: board game pawns that jump for their team
		var fan := k % goals.size()
		var p := Vector2(330 + (k % 11) * 126, 132 if k < 11 else 1060)
		if not teams and (absf(p.x - 960.0) < 250.0 or p.x < 480.0 or p.x > 1440.0): continue
		if state == "goal" and fan == last_team: p.y -= 22.0 * absf(sin(clock * 11.0 + k))
		else: p.y -= 3.0 * absf(sin(clock * 2.0 + k * 1.7))
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-15, 14), p + Vector2(15, 14), p + Vector2(6, -14), p + Vector2(-6, -14)]), _col(fan).darkened(0.25))
		ci.draw_circle(p + Vector2(0, -20), 12.0, _col(fan))
	for i in n:
		ci.draw_circle(cars[i].position, 43.0 * size[i], Color(_col(_team(i)), 0.35))
		ci.draw_arc(cars[i].position, 43.0 * size[i], 0, TAU, 32, _col(_team(i)), 5.0)
		if cd[i] > 0.0: ci.draw_arc(cars[i].position, 43.0 * size[i] + 8.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - cd[i] / 1.6), 28, Color(1, 1, 1, 0.8), 4.0)

func _draw_over(ci: Node2D) -> void:
	if teams and n == 4: Players.team_marks(ci, cars.map(func(c): return c.position), 1.25, state == "count")
	_draw_ball(ci)
	_draw_gifts(ci)

func _draw_ball(ci: Node2D) -> void:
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
		if Players.princess(i): Players.tiara(ci, cars[i].position + Vector2(0, -52.0 * size[i]))
		if state == "count" or not Players.is_bot(i) and clock < 6.0: Minigame.text(ci, cars[i].position + Vector2(0, 88 if teams else 66), Players.NAMES[i], 26, Players.COLORS[i])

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
	if teams: ci.draw_rect(Rect2(490, 0, 940, 96), Color(0.07, 0.06, 0.13, 0.85))
	else:
		ci.draw_rect(Rect2(880, 0, 160, 80), Color(0.07, 0.06, 0.13, 0.85))
		for k in n:   # one board per corner
			var o := Vector2(25 if k % 2 == 0 else 1615, 25 if k < 2 else 925)
			ci.draw_rect(Rect2(o, Vector2(280, 130)), Color(0.07, 0.06, 0.13, 0.85))
			ci.draw_rect(Rect2(o, Vector2(280, 130)), _col(k), false, 6.0)
			Minigame.text(ci, o + Vector2(105, 48), _side_name(k), 34, _col(k))
			Minigame.text(ci, o + Vector2(105, 94), ["left goal", "right goal", "top goal", "bottom goal"][k], 24)
			Minigame.text(ci, o + Vector2(232, 65), str(goals[k]), 80, _col(k))
	for q in 2 if teams else 0:
		var s := -1.0 if q == 0 else 1.0
		Minigame.text(ci, Vector2(960 + s * 288, 47), _side_name(q), 35, _col(q))
		Players.team_sign(ci, Vector2(960 + s * 440, 47), q, 20.0)
		Minigame.text(ci, Vector2(960 + s * 135, 47), str(goals[q]), 74, _col(q))
	var hot := left < LATE
	Minigame.text(ci, Vector2(960, 47), "GOLD" if golden else str(maxi(0, ceili(left))), 46 if golden else 60, Color("ffcf3a") if golden else Color("ff8a5c") if hot else Color.WHITE)
	for p in pops: Minigame.text(ci, p.pos - Vector2(0, p.t * 20.0), p.s, p.size, p.c)
	if state == "count" and clock < 2.0:
		Minigame.text(ci, Vector2(960, 330), "CAR FOOTBALL", 120, Color("ffe66b"))
		Minigame.text(ci, Vector2(960, 800), "Push the ball into the other goal. Button: dash and shoot" if teams else "Guard your own goal, score in any other. Button: dash and shoot", 46)
