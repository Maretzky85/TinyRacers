extends Node2D
## Moving and interactive things on the track: trams, lawn sprinkler, fountain, enlarger flash, rolling toys.
## racers.gd sets `race` before add_child, calls reset() per round, step(dt) per race tick, overlay(ci) from the HUD.
const Props = preload("res://games/props.gd")
const WARN = 1.6
const CROSS = {   # theme: [kind, how many, half length, radius, speed, reach each side]
	"breakfast": ["toast", 2, 0.0, 36.0, 400.0, 330.0], "workshop": ["tyre", 2, 0.0, 40.0, 400.0, 340.0],
	"christmas": ["bauble", 2, 0.0, 42.0, 380.0, 340.0], "desk": ["mouse", 2, 18.0, 32.0, 420.0, 340.0],
	"kids": ["train", 2, 95.0, 30.0, 380.0, 400.0], "bath": ["windduck", 2, 14.0, 38.0, 360.0, 340.0], "pool": ["poolball", 2, 0.0, 44.0, 430.0, 350.0], "circuit": ["bale", 2, 0.0, 40.0, 370.0, 330.0],
	"city": ["tram", 3, 130.0, 36.0, 520.0, 560.0]}
const WATER = Color("5bb8f5")

var race
var trk: Dictionary
var crossers: Array = []   # {k, pos, dir (travel), road, kind, hl, r, v, reach, st, t, near, hit}
var sprinkler := {}        # {pos, a}
var fountain := {}         # {pos, k, st, t, near, drops}
var wet: Array = []        # puddles we added: {p, t}
var lens: Array = []       # drops on the screen: {p, r, t, v}
var expo := -1.0           # darkroom: seconds to the flash
var expo_in := 9.0
var flash := 9.0           # seconds since the flash
var clock := 0.0
var _set := ["f4f4f4", "d2333c", "2b2f38"]   # tram: body, stripe, roof

func _ready() -> void:
	trk = race.trk
	var rng := RandomNumberGenerator.new()
	rng.seed = String(trk.name).hash()
	var style: String = trk.get("map", {}).get("style", "")
	var theme: String = trk.theme
	if theme == "map": theme = "circuit" if style == "circuit" else "city"
	var nm := String(trk.name)
	if nm.begins_with("WARSZAWA"): _set = ["ffd21f", "d8232a", "3a3d45"]
	elif nm.begins_with("KRAK"): _set = ["2f6fc4", "ffffff", "24406e"]
	elif nm.begins_with("POZNA"): _set = ["1f9d55", "ffe14a", "1c4a33"]
	if CROSS.has(theme):
		var c: Array = CROSS[theme]
		for k in _spots(int(c[1]), float(c[5])):
			var road: Vector2 = race._dir(k)
			crossers.append({"k": k, "pos": race.pts[k], "road": road, "dir": road.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0),
				"kind": c[0], "hl": c[2], "r": c[3], "v": c[4], "reach": c[5], "st": "idle", "t": 0.0, "near": 75, "hit": []})
	elif theme == "garden":
		var s := _spots(2, 215.0)
		for q in s.size():
			var p := _beside(s[q])
			if q == 0: sprinkler = {"pos": p, "a": 0.0}
			else: fountain = {"pos": p, "k": s[q], "st": "idle", "t": 0.0, "near": 75, "drops": []}
	var rails := Node2D.new()
	rails.z_index = 1
	rails.draw.connect(func(): _draw_static(rails))
	add_child(rails)
	Painter.make(self, _draw_low, 1)
	Painter.make(self, _draw_high, 5)

func _near(a: int, b: int) -> int:
	var d := absi(posmod(a, race.np) - posmod(b, race.np))
	return mini(d, race.np - d)

## Straight pieces of road with a free line across them.
func _spots(want: int, reach: float) -> Array:
	var np: int = race.np
	var cand: Array = []
	for k in range(26, np - 20, 3):
		var ok := true
		for j in trk.jumps: ok = ok and posmod(k + 16 - j.i, np) > 32 + int(j.after)
		for it in trk.items: ok = ok and _near(k, it) > 6
		if not trk.over.is_empty(): ok = ok and _near(k, trk.over.mid) > 34 and _near(k, trk.over.under) > 34
		if not ok or race._straightness(k) < 0.8: continue
		var side: Vector2 = race._dir(k).orthogonal() * reach
		var a: Vector2 = race.pts[k] - side
		var b: Vector2 = race.pts[k] + side
		var bad := (1.0 - float(race._straightness(k))) * 8.0
		for e in [a, b]:
			if not (trk.table as Rect2).grow(-30.0).has_point(e): bad += 2.5
		for q in range(0, np, 4):
			if _near(q, k) > 26:
				var p: Vector2 = race.pts[q]
				if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < float(trk.width) * 0.5 + 40.0:
					bad += 6.0
					break
		for o in trk.obstacles:
			if Geometry2D.get_closest_point_to_segment(o.a, a, b).distance_to(o.a) < float(o.r) + 40.0: bad += 0.6
		cand.append([k, bad])
	cand.sort_custom(func(x, y): return x[1] < y[1] if x[1] != y[1] else x[0] < y[0])
	var out: Array = []
	for c in cand:
		if out.size() >= want or c[1] >= 6.0: break
		if trk.theme == "garden" and not _free(_beside(c[0])): continue
		if out.all(func(o): return _near(o, c[0]) > np / (want + 2)): out.append(c[0])
	return out

func _free(p: Vector2) -> bool:
	return trk.obstacles.all(func(o): return Geometry2D.get_closest_point_to_segment(p, o.a, o.b).distance_to(p) >= float(o.r) + 60.0)

## A free place next to the road.
func _beside(k: int) -> Vector2:
	var best := Vector2.ZERO
	var score := INF
	for s in [1.0, -1.0]:
		var p: Vector2 = race.pts[k] + race._dir(k).orthogonal() * s * (float(trk.width) * 0.5 + 72.0)
		var bad := 0.0 if (trk.table as Rect2).grow(-60.0).has_point(p) else 20.0
		for o in trk.obstacles: bad += 3.0 if Geometry2D.get_closest_point_to_segment(p, o.a, o.b).distance_to(p) < float(o.r) + 60.0 else 0.0
		if bad < score:
			score = bad
			best = p
	return best

func reset() -> void:
	for c in crossers:
		c.st = "idle"
		c.t = 0.0
		c.near = randi_range(60, 90)
	for w in wet: trk.puddles.erase(w.p)
	wet.clear()
	lens.clear()
	if not fountain.is_empty():
		fountain.st = "idle"
		fountain.t = 0.0
		fountain.drops = []
	expo = -1.0
	expo_in = randf_range(7.0, 11.0)
	flash = 9.0

func _touchable(i: int) -> bool:
	return race.cars[i].alive and not race.away[i] and race.fall_t[i] <= 0.0 and race.alt[i] <= 0.0 and race.star_t[i] <= 0.0 and race.back_t[i] <= 0.0

## The car in last place (-1 when only one is left).
func _last() -> int:
	var up: Array = race._alive()
	if up.size() < 2: return -1
	up.sort_custom(func(a, b): return race.prog[a] < race.prog[b])
	return up[0]

## Samples from the first car to spot k.
func _ahead(k: int) -> int:
	var l: int = race._leader()
	return posmod(k - race.prog[l], race.np) if l >= 0 else 9999

func _seen(p: Vector2, grow := 200.0) -> bool:
	return race._view().grow(grow).has_point(p)

func step(dt: float) -> void:
	clock += dt
	flash += dt
	for c in crossers: _cross(c, dt)
	if not sprinkler.is_empty(): _sprinkle(dt)
	if not fountain.is_empty(): _gush(dt)
	for w in wet: w.t -= dt
	for w in wet.filter(func(q): return q.t <= 0.0): trk.puddles.erase(w.p)
	wet = wet.filter(func(q): return q.t > 0.0)
	for d in lens:
		d.t += dt
		d.p.y += d.v * dt
	lens = lens.filter(func(d): return d.t < 2.4)
	if trk.theme == "darkroom" and Opt.on("flash"): _expose(dt)

func _cross(c: Dictionary, dt: float) -> void:
	c.t += dt
	match c.st:
		"idle":
			if race.st_t > 2.5 and c.t > 3.0:
				var a := _ahead(c.k)
				if a <= c.near and a > c.near - 12:
					c.st = "warn"
					c.t = 0.0
					Sfx.play("beep", -6, 1.7)
		"warn":
			if c.kind == "tram" and int(c.t / 0.4) != int((c.t - dt) / 0.4): Sfx.play("beep", -7, 2.0)
			if c.t >= WARN:
				c.st = "run"
				c.t = 0.0
				c.hit = []
				Sfx.play("boost", -10, 0.6)
		"run":
			var u: float = -c.reach + c.t * c.v
			for i in race.n:
				if not _touchable(i): continue
				var car: Car = race.cars[i]
				var rel: Vector2 = car.position - c.pos
				var x := rel.dot(c.dir) - u
				var y := rel.dot(c.road)
				var gap: float = Vector2(maxf(0.0, absf(x) - c.hl), y).length() - c.r - Car.RADIUS + 4.0
				if gap >= 0.0: continue
				if i == _last():   # whoever is last hops over it instead of being punished
					if not c.hit.has(i):
						c.hit.append(i)
						race.alt[i] = 1.0
						race.valt[i] = 330.0
						Sfx.play("boost", -8, 1.5)
					continue
				var s := 1.0 if y >= 0.0 else -1.0
				car.position += c.road * s * minf(-gap, 700.0 * dt)   # always out along the road, never off it
				if c.hit.has(i): continue
				c.hit.append(i)
				car.vel = c.road * s * 300.0 + c.dir * 90.0
				race._hit(i, 0.8)
				race._puff(car.position, 10, Color(1, 0.95, 0.8), 220)
				race.shake = maxf(race.shake, 9.0)
				Sfx.play("bump", -2, 0.7)
			if u > c.reach:
				c.st = "idle"
				c.t = 0.0
				c.near = randi_range(60, 90)

func _sprinkle(dt: float) -> void:
	sprinkler.a = wrapf(sprinkler.a + 1.25 * dt, 0.0, TAU)
	for i in race.n:
		if not _touchable(i): continue
		var car: Car = race.cars[i]
		var d: Vector2 = car.position - sprinkler.pos
		if d.length() < 340.0 and absf(angle_difference(d.angle(), sprinkler.a)) < 0.16:
			car.vel += d.normalized() * 1100.0 * dt
			if randf() < 0.4: race._puff(car.position, 1, Color(0.75, 0.92, 1.0), 120)

func _gush(dt: float) -> void:
	var f := fountain
	f.t += dt
	for d in f.drops: d.t += dt
	f.drops = f.drops.filter(func(d): return d.t < 0.8)
	match f.st:
		"idle":
			if race.st_t > 2.5 and f.t > 3.0:
				var a := _ahead(f.k)
				if a <= f.near and a > f.near - 12:
					f.st = "warn"
					f.t = 0.0
					Sfx.play("beep", -8, 0.7)
		"warn":
			if f.t >= WARN:
				f.st = "gush"
				f.t = 0.0
				Sfx.play("splat", -2, 0.7)
				var side: Vector2 = (race.pts[f.k] - f.pos).normalized()
				for q in 3:
					var p := {"pos": f.pos + side * (125.0 + 45.0 * (q % 2)) + side.orthogonal() * (q - 1) * 105.0, "r": 52.0, "kind": "slip"}
					trk.puddles.append(p)
					wet.append({"p": p, "t": 6.0})
				if _seen(f.pos, 0.0):
					for q in 16:
						lens.append({"p": Vector2(randf_range(80, 1840), randf_range(130, 880)), "r": randf_range(24, 70), "t": randf_range(-0.4, 0.0), "v": randf_range(20, 90)})
		"gush":
			for q in 3: f.drops.append({"d": Vector2.from_angle(randf() * TAU) * randf_range(60, 270), "t": 0.0})
			for i in race.n:
				if not _touchable(i): continue
				var d: Vector2 = race.cars[i].position - f.pos
				if d.length() < 260.0: race.cars[i].vel += d.normalized() * 620.0 * dt
			if f.t > 1.5:
				f.st = "idle"
				f.t = 0.0
				f.near = randi_range(60, 90)

func _expose(dt: float) -> void:
	if expo < 0.0:
		expo_in -= dt
		if expo_in <= 0.0 and race.event == "":
			expo = 2.4
			Sfx.play("beep", -4, 0.9)
		return
	var was := expo
	expo -= dt
	if expo > 0.0:
		if int(was / 0.8) != int(expo / 0.8): Sfx.play("beep", -4, 1.1)
		return
	expo = -1.0
	expo_in = randf_range(11.0, 15.0)
	flash = 0.0
	Sfx.play("pop", 0, 0.5)

# ---------------------------------------------------------------- screen
func overlay(ci: CanvasItem) -> void:
	if race.state != "race": return
	for d in lens:
		if d.t < 0.0: continue
		var a := clampf((2.4 - d.t) / 1.2, 0.0, 1.0)
		var r: float = d.r * clampf(d.t / 0.12, 0.3, 1.0)
		ci.draw_line(d.p - Vector2(0, d.v * d.t), d.p, Color(0.7, 0.88, 1.0, 0.18 * a), r * 0.9)
		ci.draw_circle(d.p, r, Color(0.55, 0.8, 0.98, 0.5 * a))
		ci.draw_arc(d.p, r * 0.94, 0.0, TAU, 28, Color(0.9, 0.97, 1.0, 0.6 * a), 4.0)
		ci.draw_circle(d.p + Vector2(-r, -r) * 0.35, r * 0.2, Color(1, 1, 1, 0.85 * a))
	var full := Rect2(0, 0, 1920, 1080)
	if expo > 0.0:
		ci.draw_rect(Rect2(660, 890, 600, 110), Color(0.35, 0.02, 0.02, 0.85))
		race.text(ci, Vector2(960, 945), "EXPOSURE IN %d" % ceili(expo / 0.8), 60, Color("ffb09a"))
	if flash < 2.4:   # one soft flash: up, hold, slow fade, orange film tint
		var w := clampf(flash / 0.12, 0.0, 1.0) * clampf((1.35 - flash) / 0.75, 0.0, 1.0)
		var tint := clampf(flash / 0.6, 0.0, 1.0) * clampf((2.4 - flash) / 1.1, 0.0, 1.0)
		ci.draw_rect(full, Color(0.75, 0.32, 0.12, 0.42 * tint))
		ci.draw_rect(full, Color(1.0, 0.98, 0.93, 0.97 * w))

# ---------------------------------------------------------------- world
func _draw_static(ci: Node2D) -> void:
	for c in crossers:
		if not c.kind in ["tram", "train"]: continue
		var a: Vector2 = c.pos - c.dir * c.reach
		var b: Vector2 = c.pos + c.dir * c.reach
		var g := 17.0 if c.kind == "tram" else 13.0
		var half := float(trk.width) * 0.5
		if c.kind == "tram":
			ci.draw_line(a, b, Color(0.42, 0.43, 0.47), 62.0)
			ci.draw_line(c.pos - c.dir * half, c.pos + c.dir * half, Color("5d606a"), 70.0)
		var u: float = -c.reach + 12.0
		while u < c.reach:
			var m: Vector2 = c.pos + c.dir * u
			ci.draw_line(m - c.road * (g + 9), m + c.road * (g + 9), Color("73695f") if c.kind == "tram" else Color("c98744"), 8.0)
			u += 26.0
		for s in [-1.0, 1.0]:
			ci.draw_line(a + c.road * g * s + Vector2(1, 3), b + c.road * g * s + Vector2(1, 3), Color(0, 0, 0, 0.35), 6.0)
			ci.draw_line(a + c.road * g * s, b + c.road * g * s, Color("dfe4ea") if c.kind == "tram" else Color("ffd23c"), 5.0)
			if c.kind == "tram":   # stop lines
				var q: Vector2 = c.pos + c.road * 62.0 * s
				ci.draw_line(q - c.dir * (half - 14.0), q + c.dir * (half - 14.0), Color(1, 1, 1, 0.8), 7.0)
	if not fountain.is_empty():
		var p: Vector2 = fountain.pos
		ci.draw_circle(p + Vector2(5, 8), 62.0, Color(0, 0, 0, 0.25))
		ci.draw_circle(p, 60.0, Color("a9a59c"))
		ci.draw_circle(p, 53.0, Color("cfcbc0"))
		ci.draw_circle(p, 46.0, Color("3f9fdd"))
		ci.draw_circle(p, 21.0, Color("a9a59c"))
		ci.draw_circle(p, 15.0, Color("7ccbf7"))

func _draw_low(ci: Node2D) -> void:
	for w in wet:
		var a := clampf(w.t / 1.5, 0.0, 1.0) * clampf((6.0 - w.t) / 0.4, 0.0, 1.0)
		ci.draw_circle(w.p.pos, w.p.r + 5.0, Color(0.2, 0.45, 0.7, 0.55 * a))
		ci.draw_circle(w.p.pos, w.p.r, Color(WATER, 0.8 * a))
		ci.draw_circle(w.p.pos + Vector2(-14, -16), w.p.r * 0.28, Color(1, 1, 1, 0.5 * a))
	for c in crossers:
		if not _seen(c.pos, 500.0): continue
		var on: bool = c.st != "idle"
		if on and c.st == "warn" and c.kind != "tram":   # its path
			var u: float = -c.reach
			while u < c.reach:
				ci.draw_line(c.pos + c.dir * u, c.pos + c.dir * (u + 22.0), Color(1, 0.25, 0.2, 0.7), 9.0)
				u += 44.0

func _draw_high(ci: Node2D) -> void:
	for c in crossers:
		if not _seen(c.pos, 700.0): continue
		_signs(ci, c)
		var u: float = -c.reach
		var show := 0.0
		if c.st == "run":
			u += c.t * c.v
			show = clampf(minf(u + c.reach + 40.0, c.reach - u) / 70.0, 0.0, 1.0)
		elif c.kind == "toast": show = 0.0
		if c.kind == "toast": _toaster(ci, c)
		if c.kind == "poolball": _cue(ci, c)
		if show > 0.0:
			ci.draw_set_transform(c.pos + c.dir * u, c.dir.angle(), Vector2.ONE)
			call("_t_" + c.kind, ci, c, u, show)
			ci.draw_set_transform(Vector2.ZERO)
	if not sprinkler.is_empty() and _seen(sprinkler.pos, 400.0): _draw_sprinkler(ci)
	if not fountain.is_empty() and _seen(fountain.pos, 300.0):
		var f := fountain
		if f.st == "warn":
			for q in 7: ci.draw_circle(f.pos + Vector2.from_angle(q * 2.4 + clock * 3.0) * 26.0, 5.0 + 6.0 * absf(sin(clock * 9.0 + q)), Color(0.9, 0.97, 1, 0.9))
			_bang(ci, f.pos + Vector2(0, -92))
		elif f.st == "gush":
			var h := sin(clampf(f.t / 1.5, 0.0, 1.0) * PI)
			ci.draw_circle(f.pos, 34.0 + 60.0 * h, Color(0.6, 0.85, 1.0, 0.45))
			ci.draw_circle(f.pos, 20.0 + 36.0 * h, Color(0.88, 0.97, 1.0, 0.85))
		for d in f.drops:
			var k: float = d.t / 0.8
			ci.draw_circle(f.pos + d.d * k + Vector2(0, -130.0 * sin(k * PI)), 11.0 - 4.0 * k, Color(0.62, 0.86, 1.0, 0.9))

func _bang(ci: Node2D, p: Vector2) -> void:
	ci.draw_circle(p + Vector2(2, 4), 27.0, Color(0, 0, 0, 0.3))
	ci.draw_circle(p, 26.0, Color.WHITE)
	ci.draw_circle(p, 22.0, Color("e8352e"))
	ci.draw_line(p + Vector2(0, -13), p + Vector2(0, 3), Color.WHITE, 7.0)
	ci.draw_circle(p + Vector2(0, 11), 4.0, Color.WHITE)

func _signs(ci: Node2D, c: Dictionary) -> void:
	var half := float(trk.width) * 0.5 + 34.0
	for s in [-1.0, 1.0]:
		var p: Vector2 = c.pos + c.dir * (half + (22.0 if c.kind == "tram" else 0.0)) * s + c.road * -92.0
		if c.kind != "tram":
			if c.st == "warn": _bang(ci, p)
			continue
		ci.draw_circle(p + Vector2(4, 6), 46.0, Color(0, 0, 0, 0.25))
		for q in [PI / 4, -PI / 4]:   # St Andrew's cross
			ci.draw_line(p - Vector2.from_angle(q) * 46.0, p + Vector2.from_angle(q) * 46.0, Color("d2333c"), 20.0)
			ci.draw_line(p - Vector2.from_angle(q) * 42.0, p + Vector2.from_angle(q) * 42.0, Color.WHITE, 12.0)
		for q in 2:
			var lit: bool = c.st != "idle" and int(clock / 0.35) % 2 == q
			var l := p + Vector2(-30 + 60 * q, 54)
			ci.draw_circle(l, 25.0, Color("22242b"))
			ci.draw_circle(l, 19.0, Color("ff3b30") if lit else Color("5a2325"))
			if lit: ci.draw_circle(l, 42.0, Color(1, 0.2, 0.15, 0.3))

func _box(ci: Node2D, r: Rect2, col: Color, rad := 10) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(rad)
	ci.draw_style_box(sb, r)

func _t_tram(ci: Node2D, c: Dictionary, _u: float, a: float) -> void:
	var body := Color(_set[0], a)
	_box(ci, Rect2(-158, -26, 324, 68), Color(0, 0, 0, 0.3 * a), 14)
	for x in [-164.0, 4.0]:
		_box(ci, Rect2(x, -34, 160, 68), Color(_set[1], a), 14)
		_box(ci, Rect2(x + 2, -27, 156, 54), body, 12)
		_box(ci, Rect2(x + 14, -17, 132, 34), Color(_set[2], a), 8)
		for q in 3: _box(ci, Rect2(x + 26 + q * 40, -10, 28, 20), Color(_set[2], a).lightened(0.18), 4)
	_box(ci, Rect2(-10, -22, 20, 44), Color(0.13, 0.13, 0.16, a), 4)
	_box(ci, Rect2(148, -24, 14, 48), Color(0.55, 0.8, 0.95, a), 5)
	for s in [-1.0, 1.0]:
		ci.draw_circle(Vector2(162, 20 * s), 5.0, Color(1, 0.97, 0.75, a))
		ci.draw_line(Vector2(60, 0), Vector2(84, 24 * s), Color(0.1, 0.1, 0.12, a), 4.0)
	ci.draw_line(Vector2(84, -26), Vector2(84, 26), Color(0.1, 0.1, 0.12, a), 5.0)

func _t_train(ci: Node2D, c: Dictionary, u: float, a: float) -> void:
	var cols := ["3d7be0", "ffc21f", "e8483f"]
	for q in 3:
		var x := -122.0 + q * 82.0
		_box(ci, Rect2(x + 4, -20, 74, 54), Color(0, 0, 0, 0.25 * a), 10)
		_box(ci, Rect2(x, -27, 74, 54), Color(cols[q], a), 10)
		_box(ci, Rect2(x + 10, -17, 54, 34), Color(cols[q], a).lightened(0.3), 7)
	ci.draw_circle(Vector2(98, 0), 13.0, Color(0.15, 0.15, 0.2, a))
	var k := sin(clock * 9.0)   # wind-up key
	ci.draw_line(Vector2(58, 0), Vector2(58, -34 * k), Color(0.85, 0.7, 0.3, a), 8.0)
	ci.draw_line(Vector2(58, 0), Vector2(58, 34 * k), Color(0.85, 0.7, 0.3, a), 8.0)

func _t_toast(ci: Node2D, c: Dictionary, u: float, a: float) -> void:
	var h := absf(sin(u / 75.0))
	ci.draw_circle(Vector2(6, 8) + Vector2(14, 14) * h, 34.0, Color(0, 0, 0, 0.25 * a))
	ci.draw_set_transform(c.pos + c.dir * u, u / 60.0, Vector2.ONE * (1.0 + 0.3 * h))
	_box(ci, Rect2(-36, -34, 72, 68), Color("8a4f1f", a), 16)
	_box(ci, Rect2(-30, -28, 60, 56), Color("e9b366", a), 12)
	_box(ci, Rect2(-14, -12, 28, 24), Color("ffe48a", a), 6)

func _toaster(ci: Node2D, c: Dictionary) -> void:
	var hop := 5.0 * sin(clock * 40.0) if c.st == "warn" else 0.0
	ci.draw_set_transform(c.pos - c.dir * (c.reach - 60.0) + Vector2(hop, 0), c.dir.angle())
	_box(ci, Rect2(-46, -54, 104, 124), Color(0, 0, 0, 0.28), 22)
	_box(ci, Rect2(-52, -62, 104, 124), Color("b9c3cf"), 22)
	_box(ci, Rect2(-44, -54, 88, 108), Color("e4ebf2"), 18)
	for x in [-24.0, 6.0]:
		_box(ci, Rect2(x, -40, 18, 80), Color("ff7a2e") if c.st == "warn" else Color("3a3d45"), 5)
	_box(ci, Rect2(46, -12, 14, 24), Color("e8352e"), 5)
	ci.draw_set_transform(Vector2.ZERO)

func _t_tyre(ci: Node2D, c: Dictionary, u: float, a: float) -> void:
	ci.draw_circle(Vector2(5, 8), 42.0, Color(0, 0, 0, 0.3 * a))
	ci.draw_set_transform(c.pos + c.dir * u, u / 42.0, Vector2.ONE)
	ci.draw_circle(Vector2.ZERO, 41.0, Color(0.13, 0.13, 0.15, a))
	ci.draw_arc(Vector2.ZERO, 34.0, 0, TAU, 32, Color(0.3, 0.3, 0.34, a), 3.0)
	ci.draw_circle(Vector2.ZERO, 25.0, Color(0.82, 0.85, 0.9, a))
	for q in 5: ci.draw_line(Vector2.ZERO, Vector2.from_angle(q * TAU / 5) * 23.0, Color(0.45, 0.48, 0.55, a), 6.0)
	ci.draw_circle(Vector2.ZERO, 7.0, Color(0.2, 0.2, 0.25, a))

func _t_bauble(ci: Node2D, c: Dictionary, u: float, a: float) -> void:
	ci.draw_circle(Vector2(6, 9), 43.0, Color(0, 0, 0, 0.3 * a))
	ci.draw_circle(Vector2.ZERO, 42.0, Color(0.72, 0.08, 0.14, a))
	ci.draw_circle(Vector2(-4, -4), 36.0, Color(0.9, 0.16, 0.22, a))
	ci.draw_set_transform(c.pos + c.dir * u, u / 42.0, Vector2.ONE)
	for q in 6: ci.draw_line(Vector2.from_angle(q * PI / 3) * 10.0, Vector2.from_angle(q * PI / 3) * 30.0, Color(1, 0.88, 0.5, a), 5.0)
	_box(ci, Rect2(34, -9, 14, 18), Color(0.9, 0.75, 0.3, a), 4)
	ci.draw_set_transform(c.pos + c.dir * u, 0.0, Vector2.ONE)
	ci.draw_circle(Vector2(-15, -17), 9.0, Color(1, 1, 1, 0.75 * a))

func _t_mouse(ci: Node2D, c: Dictionary, u: float, a: float) -> void:   # a computer mouse on the run
	var tail := PackedVector2Array()
	for q in 14: tail.append(Vector2(-46 - q * 13, sin(q * 0.7 + clock * 12.0) * q * 1.4))
	ci.draw_polyline(tail, Color(0.16, 0.17, 0.2, a), 6.0)
	_box(ci, Rect2(-46, -24, 100, 64), Color(0, 0, 0, 0.28 * a), 30)
	_box(ci, Rect2(-50, -32, 100, 64), Color(0.2, 0.22, 0.27, a), 30)
	_box(ci, Rect2(-44, -26, 88, 52), Color(0.33, 0.36, 0.43, a), 25)
	ci.draw_line(Vector2(6, 0), Vector2(46, 0), Color(0.15, 0.16, 0.2, a), 4.0)
	_box(ci, Rect2(16, -5, 20, 10), Color.from_hsv(fmod(clock * 0.4, 1.0), 0.8, 1.0, a), 4)

func _t_bale(ci: Node2D, c: Dictionary, u: float, a: float) -> void:
	_box(ci, Rect2(-34, -28, 84, 80), Color(0, 0, 0, 0.28 * a), 12)
	_box(ci, Rect2(-40, -40, 80, 80), Color(0.72, 0.52, 0.18, a), 12)
	_box(ci, Rect2(-36, -36, 72, 72), Color(0.93, 0.76, 0.35, a), 10)
	for q in 5:
		var x := -36.0 + fposmod(q * 15.0 + u, 72.0)
		ci.draw_line(Vector2(x, -34), Vector2(x, 34), Color(0.75, 0.55, 0.2, a), 4.0)
	for s in [-1.0, 1.0]: ci.draw_line(Vector2(-37, 17 * s), Vector2(37, 17 * s), Color(0.55, 0.2, 0.15, a), 4.0)

## Pool ball: the number rolls over the top and comes round again.
func _t_poolball(ci: Node2D, c: Dictionary, u: float, a: float) -> void:
	var n: int = [3, 10, 5, 14][int(c.k) % 4]
	var col := Color(String(Props.BALLS[(n - 1) % 8]))
	var at: Vector2 = c.pos + c.dir * u
	ci.draw_circle(Vector2(9, 13).rotated(-c.dir.angle()), 45.0, Color(0, 0, 0, 0.32 * a))
	ci.draw_circle(Vector2.ZERO, 44.0, Color(col.darkened(0.4) if n < 9 else Color("b9ad93"), a))
	ci.draw_circle(Vector2.ZERO, 41.0, Color(col if n < 9 else Color("fffaf0"), a))
	if n > 8:   # the band runs along the way it rolls
		var band := PackedVector2Array()
		for q: float in [0.0, PI]:
			for i in 9: band.append(Vector2.from_angle(q - 0.62 + 1.24 * i / 8.0) * 41.0)
		ci.draw_colored_polygon(band, Color(col, a))
	var ph := u / 44.0
	for q in 2:
		var z := cos(ph + q * PI)
		if z <= 0.08: continue
		var x := sin(ph + q * PI) * 40.0
		ci.draw_set_transform(at + c.dir * x, c.dir.angle(), Vector2(z, 1.0))
		ci.draw_circle(Vector2.ZERO, 19.0, Color(1, 0.98, 0.94, a))
		if z > 0.35: Minigame.text(ci, Vector2.ZERO, str(n), 28, Color(0.1, 0.1, 0.14, a), Color(1, 0.98, 0.94, 0.0))
	ci.draw_set_transform(at, 0.0, Vector2.ONE)
	ci.draw_circle(Vector2(-17, -20), 8.0, Color(1, 1, 1, 0.85 * a))

## The cue that sends it off: draws back while the warning runs, then strikes.
func _cue(ci: Node2D, c: Dictionary) -> void:
	if c.st == "idle" or (c.st == "run" and c.t > 0.7): return
	var a := clampf(c.t / 0.25, 0.0, 1.0) if c.st == "warn" else clampf((0.7 - c.t) / 0.3, 0.0, 1.0)
	var back: float = 26.0 + 62.0 * smoothstep(0.2, 1.0, c.t / WARN) + 6.0 * sin(clock * 7.0) if c.st == "warn" else maxf(-16.0, 88.0 - c.t * 1500.0)
	var at: Vector2 = c.pos - c.dir * (c.reach + 44.0 + back)
	for q in 2:   # shadow first
		ci.draw_set_transform(at + (Vector2(10, 16) if q == 0 else Vector2.ZERO), c.dir.angle())
		var sh := Color(0, 0, 0, 0.25 * a)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-560, -17), Vector2(0, -8), Vector2(0, 8), Vector2(-560, 17)]), sh if q == 0 else Color(0.62, 0.4, 0.2, a))
		if q == 0: continue
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-560, -13), Vector2(0, -6), Vector2(0, 2), Vector2(-560, 4)]), Color(0.96, 0.82, 0.6, a))
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-560, -17), Vector2(-330, -14), Vector2(-330, 14), Vector2(-560, 17)]), Color(0.42, 0.14, 0.08, a))
		ci.draw_line(Vector2(-540, -6), Vector2(-335, -5), Color(0.75, 0.35, 0.2, a), 6.0)
		ci.draw_rect(Rect2(-20, -8, 12, 16), Color(1, 0.98, 0.94, a))
		ci.draw_rect(Rect2(-8, -8, 9, 16), Color(0.18, 0.52, 0.85, a))
	ci.draw_set_transform(Vector2.ZERO)
	if c.st == "warn":   # the ball waits there
		ci.draw_set_transform(c.pos - c.dir * c.reach, c.dir.angle())
		_t_poolball(ci, c, -c.reach, a)
		ci.draw_set_transform(Vector2.ZERO)

## Wind-up duck in a hurry, waddling and flapping.
func _t_windduck(ci: Node2D, c: Dictionary, u: float, a: float) -> void:
	var w := sin(u / 24.0)
	var at: Vector2 = c.pos + c.dir * u
	var ang: float = c.dir.angle()
	ci.draw_circle(Vector2(0, 0) + Vector2(8, 11).rotated(-ang), 44.0, Color(0, 0, 0, 0.27 * a))
	for s in [-1.0, 1.0]:   # feet
		_box(ci, Rect2(-8 + 20 * w * s, 24 * s - 11, 34, 22), Color(0.95, 0.45, 0.08, a), 9)
	ci.draw_set_transform(at, ang + 0.14 * w, Vector2.ONE)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-66, 0), Vector2(-34, -22), Vector2(-34, 22)]), Color(0.86, 0.62, 0.05, a))
	_box(ci, Rect2(-52, -36, 92, 72), Color(0.8, 0.55, 0.04, a), 36)
	_box(ci, Rect2(-49, -33, 86, 66), Color(1.0, 0.82, 0.12, a), 33)
	for s in [-1.0, 1.0]:   # wings
		ci.draw_set_transform(at, ang + 0.14 * w + s * (0.25 + 0.2 * sin(clock * 22.0)), Vector2.ONE)
		_box(ci, Rect2(-38, (30 if s > 0 else -44), 50, 14), Color(0.86, 0.62, 0.05, a), 7)
	ci.draw_set_transform(at, ang + 0.14 * w, Vector2.ONE)
	_box(ci, Rect2(44, -14, 32, 28), Color(0.95, 0.45, 0.08, a), 11)
	ci.draw_line(Vector2(52, 0), Vector2(74, 0), Color(0.65, 0.25, 0.03, a), 3.0)
	ci.draw_circle(Vector2(30, 0), 28.0, Color(0.8, 0.55, 0.04, a))
	ci.draw_circle(Vector2(30, 0), 25.0, Color(1.0, 0.88, 0.3, a))
	for s in [-1.0, 1.0]:
		ci.draw_circle(Vector2(40, 14 * s), 7.5, Color(1, 1, 1, a))
		ci.draw_circle(Vector2(42, 14 * s), 4.5, Color(0.1, 0.1, 0.15, a))
	var k := sin(clock * 9.0)   # key in its back
	ci.draw_line(Vector2(-20, -30 * k), Vector2(-20, 30 * k), Color(0.45, 0.5, 0.58, a), 12.0)
	ci.draw_line(Vector2(-20, -28 * k), Vector2(-20, 28 * k), Color(0.88, 0.92, 0.96, a), 6.0)
	ci.draw_circle(Vector2(-20, 0), 7.0, Color(0.45, 0.5, 0.58, a))

func _draw_sprinkler(ci: Node2D) -> void:
	var p: Vector2 = sprinkler.pos
	for q in 26:   # the jet, trailing a little behind the nozzle
		var k := fmod(q / 26.0 + clock * 1.6, 1.0)
		var d := Vector2.from_angle(sprinkler.a - 0.32 * k * k + sin(q * 7.0) * 0.05)
		ci.draw_circle(p + d * (24.0 + 316.0 * k), 6.0 + 12.0 * k, Color(0.6, 0.85, 1.0, 0.75 * (1.0 - k * 0.65)))
	ci.draw_line(p + Vector2.from_angle(sprinkler.a) * 18.0, p + Vector2.from_angle(sprinkler.a - 0.1) * 250.0, Color(0.85, 0.96, 1.0, 0.45), 11.0)
	ci.draw_circle(p + Vector2(4, 6), 27.0, Color(0, 0, 0, 0.28))
	ci.draw_circle(p, 26.0, Color("f0b429"))
	ci.draw_circle(p, 18.0, Color("d98a14"))
	ci.draw_line(p, p + Vector2.from_angle(sprinkler.a) * 32.0, Color("3a3d45"), 11.0)
	ci.draw_circle(p, 8.0, Color("3a3d45"))
