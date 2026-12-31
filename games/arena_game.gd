class_name ArenaGame
extends Minigame
## Base of the games on one screen: sumo, bomb tag, football, balloons. Runs the clock, the 3-2-1, the shaking table,
## puffs and floating texts. A game calls build() in _ready, puts its cars in `world`, calls count_down() for every
## round, and overrides step(), which runs once per tick after GO, in every state. It may name its own states.
## Cars come from add_car(), what their players want from controls(); a game writes bot().
const MAX_PUFFS = 300
var world: Node2D             # shakes; the HUD does not
var state := "count"          # "count", then "play", then whatever the game sets
var t := 0.0                  # seconds in this state, if the game sets it to 0 when it changes state
var clock := 0.0              # seconds since the start
var shake := 0.0              # how hard the table shakes, calms down by itself
var teams := false            # 2 v 2, see Players.team()
var burst_drag := 2.5         # how fast bursts slow down
var _count_len := 2.0
var _beep := -1
var _puffs: Array = []        # {p, v, s, c, l (left), m (life), drag, end (size at the end, 1 = as at the start)}
var _pops: Array = []         # {pos, s, c, size, t, life, bounce}

func step(_dt: float) -> void: pass
## Every tick of the 3-2-1.
func counting(_dt: float) -> void: pass
## GO!
func started() -> void: pass
## What bot i does now: {turn, throttle, item}, see Players.point_at().
func bot(_i: int, _dt: float) -> Dictionary: return {}

# The menu shows a photo of every game. It is painted by a game that was made but never started: no _ready, n = 0.
## Which part of the world is on it: [middle, width]
func photo_view() -> Array: return [Vector2(960, 540), 1920.0]
## What stands still on it, painted once.
func draw_photo(_ci: Node2D) -> void: pass
## What moves on it. base = from the game's world to the screen, t stands still unless the photo is chosen.
func draw_toys(_ci: Node2D, _base: Transform2D, _t: float) -> void: pass

func build(teams_by_default := 0) -> void:
	teams = n == 4 and int(opts.get("teams", teams_by_default)) == 1
	world = Node2D.new()
	add_child(world)

## A layer of the world that is drawn once; queue_redraw() when it changes. For moving things there is Painter.
func still(f: Callable, z := -10) -> Node2D:
	var l := Node2D.new()
	l.z_index = z
	l.draw.connect(f.bind(l))
	world.add_child(l)
	return l

## Puts a car on the table. numbers: anything that Car and ArenaCar can be told, by name.
func add_car(numbers: Dictionary, car := ArenaCar.new()) -> ArenaCar:
	for k in numbers:
		assert(k in car, "a car has no " + k)
		car.set(k, numbers[k])
	car.z_index = 3
	world.add_child(car)
	return car

## {turn, throttle, item}: item = wants to dash. Nothing before and after the game, unless always.
func controls(i: int, car: ArenaCar, dt: float, always := false) -> Dictionary:
	if state != "play" and not always: return {"turn": 0.0, "throttle": 0.0, "item": false}
	return bot(i, dt) if Players.is_bot(i) else Players.drive_input(i, car.heading)

func count_down(seconds: float) -> void:
	state = "count"
	t = 0.0
	_count_len = seconds
	_beep = -1

func _physics_process(dt: float) -> void:
	if over: return
	t += dt
	clock += dt
	shake = maxf(0.0, shake - shake * 7.0 * dt - 2.0 * dt)
	world.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake
	for q in _puffs:
		q.l -= dt
		q.p += q.v * dt
		q.v *= exp(-q.drag * dt)
	_puffs = _puffs.filter(func(q): return q.l > 0.0)
	for q in _pops: q.t += dt
	_pops = _pops.filter(func(q): return q.t < q.life)
	if state != "count":
		step(dt)
		return
	var b := int(t / (_count_len / 3.0))
	if b != _beep and b < 3:
		_beep = b
		Sfx.play("beep")
	counting(dt)
	if t >= _count_len:
		state = "play"
		t = 0.0
		Sfx.play("go")
		started()

## The same player, or both in one team.
func mates(a: int, b: int) -> bool:
	return a == b or teams and Players.team(a) == Players.team(b)

## One puff of smoke that goes where it is told.
func puff(p: Vector2, v: Vector2, size: float, col: Color, life: float) -> void:
	if _puffs.size() < MAX_PUFFS: _puffs.append({"p": p, "v": v, "s": size, "c": col, "l": life, "m": life, "drag": 3.0, "end": 0.5})

## Many small ones in all directions that shrink to nothing.
func burst(p: Vector2, count: int, col: Color, speed: float) -> void:
	for k in count:
		if _puffs.size() >= MAX_PUFFS: return
		var v := Vector2.from_angle(randf() * TAU) * randf_range(0.2, 1.0) * speed
		var size := randf_range(6, 14)
		var life := randf_range(0.3, 0.8)
		_puffs.append({"p": p, "v": v, "s": size, "c": col.lightened(randf() * 0.4), "l": life, "m": life, "drag": burst_drag, "end": 0.0})

## A word that jumps out of something that just happened.
func pop(pos: Vector2, s: String, col: Color, size := 60, life := 1.0) -> void:
	_pops.append({"pos": pos, "s": s, "c": col, "size": size, "t": 0.0, "life": life, "bounce": true})

## News for everybody: steady, rises slowly.
func announce(pos: Vector2, s: String, col: Color, size: int, life := 1.0) -> void:
	_pops.append({"pos": pos, "s": s, "c": col, "size": size, "t": 0.0, "life": life, "bounce": false})

func draw_puffs(ci: Node2D) -> void:
	for q in _puffs:
		var k: float = q.l / q.m
		ci.draw_circle(q.p, q.s * lerpf(q.end, 1.0, k), Color(q.c, q.c.a * minf(1.0, k * (1.0 + 1.2 * q.end))))

func draw_pops(ci: Node2D) -> void:
	for q in _pops:
		var k: float = q.t / q.life
		if q.bounce: text(ci, q.pos + Vector2(0, -50 * k), q.s, int(q.size * minf(1.0, 0.5 + q.t * 6.0) * (1.0 - maxf(0.0, k - 0.75) * 3.2)), q.c)
		else: text(ci, q.pos + Vector2(0, -36 * k), q.s, q.size, q.c)

## Big shrinking 3-2-1, then GO!
func draw_count(ci: Node2D, mid: Vector2) -> void:
	if state == "count":
		var u := t / (_count_len / 3.0)
		text(ci, mid, str(3 - mini(2, int(u))), int(230 - 70 * fposmod(u, 1.0)), Color("fff4e2"))
	elif state == "play" and t < 0.5: text(ci, mid, "GO!", int(200 - 300 * maxf(0.0, t - 0.25)), Color("7dff8c"))

## A ring under a car, and a second one round it that fills until it can dash again.
func draw_ring(ci: Node2D, car: ArenaCar, r: float, col: Color, fill: float, wait_r: float, wait_col: Color) -> void:
	ci.draw_circle(car.position, r, Color(col, fill))
	ci.draw_arc(car.position, r, 0, TAU, 36, col, 5.0)
	if car.wait > 0.0: ci.draw_arc(car.position, wait_r, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - car.wait / car.dash_every), 28, wait_col, 4.0)

## The same in one bold ring: it fills white, and shines in the player's colour when the car can dash.
func draw_dial(ci: Node2D, car: ArenaCar) -> void:
	var col: Color = Players.COLORS[car.idx]
	ci.draw_circle(car.position, 47, Color(col, 0.20))
	ci.draw_arc(car.position, 47, 0, TAU, 40, Color(0, 0, 0, 0.35), 8)
	if car.wait > 0.0: ci.draw_arc(car.position, 47, -PI / 2, -PI / 2 + TAU * (1.0 - car.wait / car.dash_every), 40, Color(1, 1, 1, 0.75), 6)
	else: ci.draw_arc(car.position, 47, 0, TAU, 40, col.lightened(0.35), 7)

## A crown that hops over the winner's car.
func draw_crown(ci: Node2D, car: Car, above: float) -> void:
	var c := car.position + Vector2(0, -above - absf(sin(clock * 6.0)) * 14)
	var p := PackedVector2Array([Vector2(-32, 16), Vector2(-36, -18), Vector2(-16, -2), Vector2(0, -28), Vector2(16, -2), Vector2(36, -18), Vector2(32, 16)])
	for i in p.size(): p[i] += c
	ci.draw_colored_polygon(p, Color("ffd23c"))
	p.append(p[0])
	ci.draw_polyline(p, Color("6b4300"), 5, true)
