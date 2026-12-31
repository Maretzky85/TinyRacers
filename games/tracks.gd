extends RefCounted
const Props = preload("res://games/props.gd")
const Shortcuts = preload("res://games/shortcuts.gd")
const Features = preload("res://games/features.gd")
## Track data for Tiny Racers. Pure data and geometry, no drawing (see track_art.gd).
const TABLE = Rect2(0, 0, 4400, 2800)
const STEP = 20.0
const MIN_RADIUS = 185.0

## cp: control points in driving order, first = start line.
## scatter: [kind, count, r min, r max, half length], big things first.
const DEFS = [
	{
		name = "BREAKFAST TABLE", theme = "breakfast", width = 240.0, rng = 11,
		cp = [Vector2(2000, 2560), Vector2(2800, 2560), Vector2(3600, 2530), Vector2(4080, 2200), Vector2(4160, 1600), Vector2(4100, 900), Vector2(3800, 400), Vector2(3250, 300), Vector2(2850, 600), Vector2(2790, 1050), Vector2(2700, 1400), Vector2(2380, 1620), Vector2(2060, 1400), Vector2(2000, 1000), Vector2(1880, 540), Vector2(1450, 270), Vector2(850, 250), Vector2(380, 500), Vector2(260, 1050), Vector2(520, 1500), Vector2(560, 1900), Vector2(420, 2230), Vector2(650, 2500), Vector2(1100, 2560)],
		scatter = [["plate", 5, 185, 225, 0], ["mug", 4, 85, 100, 0], ["jam", 3, 70, 80, 0], ["toast", 3, 75, 90, 0],
			["fork", 3, 26, 26, 150], ["knife", 3, 24, 24, 160], ["spoon", 3, 30, 30, 140], ["egg", 3, 52, 58, 0],
			["sugar", 14, 24, 30, 0], ["cereal", 32, 20, 28, 0]],
		small = ["cereal", "sugar"],
	},
	{
		name = "WORKSHOP BENCH", theme = "workshop", width = 240.0, rng = 24,
		cp = [Vector2(2500, 250), Vector2(1800, 250), Vector2(1000, 260), Vector2(430, 470), Vector2(250, 1000), Vector2(330, 1600), Vector2(560, 2080), Vector2(1000, 2240), Vector2(1380, 1950), Vector2(1500, 1450), Vector2(1700, 980), Vector2(2130, 850), Vector2(2470, 1150), Vector2(2530, 1750), Vector2(2780, 2300), Vector2(3350, 2540), Vector2(3950, 2400), Vector2(4150, 1900), Vector2(3850, 1500), Vector2(3680, 1130), Vector2(3960, 750), Vector2(3830, 340), Vector2(3250, 250)],
		scatter = [["tape", 3, 80, 95, 0], ["gear", 3, 90, 120, 0], ["piston", 3, 80, 90, 0], ["mug", 2, 85, 95, 0],
			["wrench", 6, 36, 40, 170], ["hammer", 2, 42, 42, 170], ["screwdriver", 6, 30, 32, 150], ["oilcan", 2, 80, 90, 0],
			["bearing", 4, 50, 70, 0], ["sparkplug", 5, 24, 26, 65], ["pencil", 3, 16, 16, 130], ["socket", 8, 30, 44, 0],
			["bolt", 12, 18, 22, 34], ["nut", 18, 20, 30, 0]],
		small = ["nut", "socket"],
	},
	{
		name = "CHRISTMAS TABLE", theme = "christmas", width = 240.0, rng = 35,
		cp = [Vector2(260, 1500), Vector2(260, 900), Vector2(500, 400), Vector2(1100, 260), Vector2(1680, 400), Vector2(1980, 780), Vector2(2350, 980), Vector2(2720, 860), Vector2(2920, 480), Vector2(3300, 270), Vector2(3820, 290), Vector2(4150, 700), Vector2(4030, 1250), Vector2(4130, 1900), Vector2(3900, 2400), Vector2(3350, 2520), Vector2(2930, 2280), Vector2(2560, 2110), Vector2(2130, 2200), Vector2(1850, 2450), Vector2(1460, 2510), Vector2(1180, 2280), Vector2(1150, 2050), Vector2(940, 1880), Vector2(730, 2050), Vector2(710, 2320), Vector2(490, 2540), Vector2(270, 2330), Vector2(260, 1980)],
		scatter = [["cookies", 3, 180, 210, 0], ["gift", 4, 105, 125, 0], ["candle", 3, 60, 70, 0], ["gingerbread", 6, 52, 58, 50],
			["bauble", 9, 55, 85, 0], ["orange", 6, 60, 75, 0], ["candycane", 7, 26, 30, 100], ["cinnamon", 4, 22, 24, 80],
			["star", 8, 40, 55, 0], ["walnut", 14, 28, 38, 0], ["mint", 14, 20, 26, 0]],
		small = ["mint", "walnut"],
	},
	{   # technical: three hairpins and a wiggle
		name = "PROGRAMMER'S DESK", theme = "desk", width = 240.0, rng = 42, table = Rect2(0, 0, 4400, 2800),
		cp = [Vector2(1500, 2465), Vector2(2200, 2465), Vector2(3000, 2465), Vector2(3680, 2440), Vector2(4030, 2160), Vector2(3750, 1870), Vector2(3200, 1880), Vector2(2600, 1890), Vector2(2270, 1660), Vector2(2560, 1420), Vector2(3100, 1420), Vector2(3680, 1390), Vector2(4040, 1050), Vector2(3920, 570), Vector2(3520, 350), Vector2(3150, 520), Vector2(2960, 810), Vector2(2630, 920), Vector2(2330, 750), Vector2(2140, 470), Vector2(1760, 350), Vector2(1250, 350), Vector2(800, 400), Vector2(480, 760), Vector2(600, 1150), Vector2(720, 1480), Vector2(500, 1880), Vector2(540, 2270), Vector2(900, 2455)],
		scatter = [["keyboard", 2, 105, 110, 270], ["headphones", 1, 150, 160, 0], ["mug", 3, 85, 100, 0], ["mouse", 2, 62, 68, 40], ["cable", 3, 85, 105, 0],
			["sticky", 6, 72, 88, 0], ["duck", 2, 62, 70, 0], ["usb", 6, 25, 28, 52], ["pencil", 4, 16, 16, 130], ["chip", 4, 42, 52, 0], ["keycap", 16, 26, 34, 0]],
		small = ["keycap", "keycap"],
	},
	{   # flowing and fast: nothing but sweepers
		name = "GARDEN PATH", theme = "garden", width = 240.0, rng = 57, table = Rect2(0, 0, 4600, 3000),
		cp = [Vector2(4260, 1750), Vector2(4230, 1100), Vector2(3880, 520), Vector2(3200, 340), Vector2(2560, 560), Vector2(2020, 900), Vector2(1450, 780), Vector2(920, 440), Vector2(440, 640), Vector2(340, 1300), Vector2(400, 2000), Vector2(800, 2540), Vector2(1500, 2660), Vector2(2130, 2340), Vector2(2650, 1900), Vector2(3180, 1980), Vector2(3480, 2430), Vector2(3900, 2650), Vector2(4230, 2380)],
		scatter = [["hose", 2, 150, 175, 0], ["pot", 7, 80, 110, 0], ["wateringcan", 2, 85, 95, 0], ["rake", 2, 42, 42, 210], ["trowel", 4, 36, 40, 120],
			["bush", 7, 75, 110, 0], ["stone", 12, 34, 62, 0], ["mushroom", 9, 32, 44, 0], ["snail", 7, 30, 34, 28], ["daisy", 26, 24, 34, 0]],
		small = ["stone", "mushroom"],
	},
	{   # one very long straight along the top, a chicane on the way back
		name = "DARKROOM", theme = "darkroom", width = 240.0, rng = 63, table = Rect2(0, 0, 4800, 2800),
		cp = [Vector2(1150, 345), Vector2(2000, 345), Vector2(3000, 345), Vector2(3900, 355), Vector2(4390, 650), Vector2(4440, 1250), Vector2(4430, 1900), Vector2(4130, 2380), Vector2(3600, 2460), Vector2(3170, 2330), Vector2(2920, 2020), Vector2(2560, 1940), Vector2(2310, 2220), Vector2(1960, 2440), Vector2(1300, 2460), Vector2(660, 2370), Vector2(370, 1950), Vector2(540, 1500), Vector2(700, 1160), Vector2(430, 800), Vector2(550, 430)],
		scatter = [["enlarger", 1, 170, 180, 0], ["tray", 4, 135, 150, 90], ["lens", 2, 95, 110, 0], ["photo", 7, 84, 96, 24], ["bottle", 4, 60, 72, 0],
			["timer", 2, 85, 95, 0], ["tongs", 5, 30, 32, 125], ["reel", 5, 52, 64, 0], ["canister", 12, 32, 38, 24], ["clothespeg", 9, 18, 20, 40]],
		small = ["filmcap", "filmcap"],
	},
	{
		name = "KIDS' ROOM", theme = "kids", width = 240.0, rng = 71,   # crosses over itself: see features.gd
		cp = [Vector2(1450, 2550), Vector2(1790, 2360), Vector2(1960, 1900), Vector2(2200, 1400), Vector2(2700, 850), Vector2(3300, 360), Vector2(3950, 420), Vector2(4140, 1050), Vector2(3780, 1620), Vector2(4060, 2180), Vector2(3700, 2530), Vector2(3130, 2400), Vector2(2720, 1950), Vector2(2200, 1400), Vector2(1680, 840), Vector2(1200, 330), Vector2(560, 330), Vector2(270, 880), Vector2(580, 1400), Vector2(270, 1950), Vector2(420, 2420), Vector2(850, 2550)],
		scatter = [], small = ["marble"],
	},
	{
		name = "BATHROOM", theme = "bath", width = 240.0, rng = 278,   # the upper right part runs along the rim of the tub: Props.TUB
		cp = [Vector2(1850, 2480), Vector2(1250, 2480), Vector2(600, 2400), Vector2(280, 2000), Vector2(290, 1300), Vector2(290, 640), Vector2(650, 280), Vector2(1130, 340), Vector2(1330, 800), Vector2(1310, 1300), Vector2(1490, 1740), Vector2(1950, 1850), Vector2(2370, 1580), Vector2(2515, 1130), Vector2(2520, 640), Vector2(2860, 255), Vector2(3400, 245), Vector2(3900, 265), Vector2(4195, 640), Vector2(4200, 1200), Vector2(4170, 1750), Vector2(4060, 2270), Vector2(3680, 2500), Vector2(3330, 2280), Vector2(3130, 1950), Vector2(2780, 1960), Vector2(2560, 2290), Vector2(2280, 2470)],
		scatter = [], small = ["bathpearl"],
	},
	{
		name = "POOL TABLE", theme = "pool", width = 240.0, rng = 4,   # a curl in the middle: crosses over itself once
		cp = [Vector2(2500, 2440), Vector2(3150, 2450), Vector2(3780, 2400), Vector2(4120, 2000), Vector2(4110, 1400), Vector2(4120, 780), Vector2(3780, 380), Vector2(3100, 340), Vector2(2400, 390), Vector2(1700, 330), Vector2(1000, 340), Vector2(480, 460), Vector2(285, 950), Vector2(300, 1500), Vector2(480, 1950), Vector2(890, 2090), Vector2(1350, 1950), Vector2(1900, 1760), Vector2(2600, 1790), Vector2(3170, 1690), Vector2(3420, 1300), Vector2(3200, 960), Vector2(2600, 890), Vector2(1950, 880), Vector2(1370, 960), Vector2(1140, 1350), Vector2(1350, 1950), Vector2(1700, 2360)],
		scatter = [], small = ["coin", "peanut"],
	},
]
## Real roads: counts are for a table of MAP_AREA and grow with it, up to MAP_MAX things in all.
const MAP_SCATTER = [["pond", 2, 130, 190, 0], ["flats", 4, 85, 110, 0], ["house", 16, 50, 64, 0], ["toycar", 8, 27, 29, 30],
	["tree", 22, 34, 54, 0], ["pin", 5, 26, 30, 0], ["cone", 7, 20, 24, 0]]
## With real map data (streets, parks, water, landmarks) the map itself is the scenery: far fewer extras.
const CITY_SCATTER = [["flats", 2, 80, 100, 0], ["house", 6, 48, 60, 0], ["toycar", 5, 27, 29, 30], ["tree", 8, 34, 50, 0], ["pin", 1, 26, 30, 0], ["cone", 3, 20, 24, 0]]
const CIRCUIT_SCATTER = [["tree", 14, 38, 62, 0], ["tyres", 5, 32, 40, 0], ["marshal", 4, 30, 34, 0], ["cone", 5, 20, 24, 0]]
const LABEL_SIZE = 34
const TAG_SIZE = 30
const MAP_AREA = 4400.0 * 2800.0
const MAP_MAX = 195.0
static var _cache := {}
static var _all: Array = []

## Built-in tracks, then real roads made by tools/import_road.py: res://roads/*.json and user://roads/*.json
## {"name": String, "cp": [[x, y], ...], "table": [w, h]}
static func defs() -> Array:
	if _all.is_empty():
		_all = DEFS.duplicate()
		for dir in ["res://roads", "user://roads"]:
			if not DirAccess.dir_exists_absolute(dir):
				continue
			for f in DirAccess.get_files_at(dir):
				if not f.ends_with(".json"):
					continue
				var j = JSON.parse_string(FileAccess.get_file_as_string(dir + "/" + f))
				if j is Dictionary and j.has("cp") and j.has("table") and (j.cp as Array).size() > 8:
					_all.append(_road_def(j, _all.size()))
		for f in own_files():
			var j = JSON.parse_string(FileAccess.get_file_as_string(f))
			if j is Dictionary and j.has("cp") and j.has("theme") and (j.cp as Array).size() > 8:
				_all.append(_own_def(j))
				_all[-1].file = f
	return _all

## Tracks the players drove themselves (games/builder.gd), oldest first.
static func own_files() -> Array:
	if not DirAccess.dir_exists_absolute("user://tracks"): return []
	return Array(DirAccess.get_files_at("user://tracks")).filter(func(f): return f.ends_with(".json")).map(func(f): return "user://tracks/" + f)

## File of an own track, "" for every other track.
static func own_file(i: int) -> String:
	return defs()[i].get("file", "") if i >= 0 and i < defs().size() else ""

## Not deleted for real: the file moves to user://tracks/removed.
static func remove_own(i: int) -> bool:
	var f := own_file(i)
	if f == "": return false
	DirAccess.make_dir_recursive_absolute("user://tracks/removed")
	var ok := DirAccess.rename_absolute(f, "user://tracks/removed/%d-%s" % [int(Time.get_unix_time_from_system()), f.get_file()]) == OK
	if ok:
		for cuts in [false, true]:   # its ghosts go with it, see trial.gd
			var g := "%s.json" % _key(defs()[i], cuts).md5_text()
			if FileAccess.file_exists("user://ghosts/" + g): DirAccess.rename_absolute("user://ghosts/" + g, "user://tracks/removed/ghost-" + g)
		reload()
	return ok

## Look again after a track was added or removed.
static func reload() -> void:
	_all = []
	_cache = {}

## Same scenery as the built-in track of that theme.
static func _own_def(j: Dictionary) -> Dictionary:
	var d: Dictionary = {}
	for q in DEFS:
		if q.theme == j.theme: d = q
	if d.is_empty(): d = DEFS[0]
	d = d.duplicate(true)
	d.name = "MY " + String(j.name)
	d.rng = int(j.get("rng", 1))
	d.cp = (j.cp as Array).map(func(p): return Vector2(p[0], p[1]))
	return d

## A finished track from what games/builder.gd saves.
static func build_own(j: Dictionary) -> Dictionary:
	return _recipe(_own_def(j)).call()

static func _road_def(j: Dictionary, i: int) -> Dictionary:
	var table := Rect2(0, 0, j.table[0], j.table[1])
	var map := _map_data(j)
	var things: Array = MAP_SCATTER
	if not map.is_empty():
		things = CIRCUIT_SCATTER if map.style == "circuit" else CITY_SCATTER
		if map.style == "city" and (map.water as Array).is_empty():
			things = [["pond", 1, 130, 170, 0]] + things
	var total := 0.0
	for s: Array in things:
		total += s[1]
	var k := minf(table.get_area() / MAP_AREA, MAP_MAX / total)
	var scatter := things.map(func(s: Array): return [s[0], maxi(1, int(s[1] * k)), s[2], s[3], s[4]])
	return {name = String(j.name).to_upper(), theme = "map", width = 240.0, rng = 100 + i,
		cp = (j.cp as Array).map(func(p): return Vector2(p[0], p[1])),
		table = table, map = map, scatter = scatter, small = ["cone"], credit = "© OpenStreetMap contributors"}

## The JSON's optional extras in game types; {} when it has none of them.
static func _map_data(j: Dictionary) -> Dictionary:
	var has := false
	for k: String in ["style", "water", "green", "streets", "labels", "pois"]:
		has = has or j.has(k)
	if not has:
		return {}
	var map := {style = "circuit" if str(j.get("style", "city")) == "circuit" else "city", labels = [], pois = []}
	for k: String in ["water", "green", "streets"]:
		map[k] = _lines(j.get(k), 2 if k == "streets" else 3)
	for k: String in ["labels", "pois"]:
		if not j.get(k) is Array:
			continue
		for d in j[k]:
			if not (d is Dictionary and d.has("x") and d.has("y")):
				continue
			var pos := Vector2(float(d.x), float(d.y))
			if k == "labels" and str(d.get("text", "")) != "":
				map.labels.append({text = str(d.text), pos = pos, angle = float(d.get("angle", 0.0))})
			elif k == "pois":
				map.pois.append({kind = str(d.get("kind", "monument")), name = str(d.get("name", "")), pos = pos, r = clampf(float(d.get("r", 90.0)), 20.0, 400.0)})
	return map

static func _lines(v: Variant, least: int) -> Array:
	var out := []
	if v is Array:
		for l in v:
			var p := PackedVector2Array()
			if l is Array:
				for q in l:
					if q is Array and q.size() >= 2:
						var w := Vector2(float(q[0]), float(q[1]))
						if p.is_empty() or not p[-1].is_equal_approx(w):
							p.append(w)
			if least == 3 and p.size() > 1 and p[0].is_equal_approx(p[-1]):
				p.remove_at(p.size() - 1)
			if p.size() >= least:
				out.append(p)
	return out

static func count() -> int:
	return defs().size()

static func names() -> Array:
	return defs().map(func(d): return d.name)

## A finished track, a copy of its own: road, scenery, presents, shortcuts, jumps and bridge.
static func get_track(i: int, reverse := false) -> Dictionary:
	i = posmod(i, count())
	var k := key(i) + ("<" if reverse else "")
	if not _cache.has(k): _cache[k] = _recipe(defs()[i], reverse).call()
	return (_cache[k] as Dictionary).duplicate(true)

## The same, as a function that may be called on another thread.
static func later(i: int) -> Callable:
	return _recipe(defs()[posmod(i, count())])

## Which table it lies on, without building it.
static func theme(i: int) -> String:
	return defs()[posmod(i, count())].theme

## What a track is known by: two are different if their keys are, also when they have the same name.
static func key(i: int) -> String:
	return _key(defs()[posmod(i, count())], Opt.on("cuts"))

static func _key(d: Dictionary, cuts: bool) -> String:
	return String(d.get("file", d.name)) + ("+cuts" if cuts else "")

## Everything that decides what the track looks like is read here, not while it is built.
static func _recipe(d: Dictionary, reverse := false) -> Callable:
	d = d.duplicate(true)
	if reverse:   # same road and table, driven the other way
		d.cp.reverse()
		d.cp.push_front(d.cp.pop_back())
	var cuts := Opt.on("cuts")
	return func(): return _build(d, cuts)

static func _build(d: Dictionary, cuts: bool) -> Dictionary:
	var pts := _centreline(d.cp)
	var t := {key = _key(d, cuts), own = String(d.name).begins_with("MY "), name = d.name, theme = d.theme, pts = pts, width = d.width, table = d.get("table", TABLE), obstacles = [], puddles = [], items = [], map = d.get("map", {}), keep = []}
	var rng := RandomNumberGenerator.new()
	rng.seed = d.rng
	if d.theme == "pool":   # nothing covers a pocket
		for p: Vector2 in Props.POCKETS: t.keep.append({a = p, b = p, r = Props.POCKET_R + 20.0})
	t.items = _items(pts)
	_puddles(t, rng)
	_edge_obstacles(t, d.small, rng)
	if not (t.map as Dictionary).is_empty():
		_places(t)
	if d.has("credit"):
		t.credit = {text = d.credit, rect = _credit_rect(t)}
	if t.map.get("style") == "circuit":
		_tyre_walls(t)
	t.over = Features.crossing(pts)
	t.cuts = Shortcuts.find(t, t.over) if cuts else []
	if Props.HEROES.has(d.theme):   # big set pieces first, while there is room
		_scatter(t, Props.HEROES[d.theme].map(func(h): return [h[0], 1, float(h[1]) * 0.92, h[1], h[2]]), rng)
		_scatter(t, Props.SCATTER[d.theme], rng)
	_scatter(t, d.scatter, rng)
	Features.add_jumps(t)
	return t

# ---------------------------------------------------------------- centreline
static func _centreline(cp: Array) -> PackedVector2Array:
	var n := cp.size()
	var raw := PackedVector2Array()
	for i in n:
		var a: Vector2 = cp[(i - 1 + n) % n]
		var b: Vector2 = cp[i]
		var c: Vector2 = cp[(i + 1) % n]
		var e: Vector2 = cp[(i + 2) % n]
		for k in 40:
			raw.append(b.cubic_interpolate_in_time(c, a, e, k / 40.0, sqrt(b.distance_to(c)), -sqrt(a.distance_to(b)), sqrt(b.distance_to(c)) + sqrt(c.distance_to(e))))
	var pts := _resample(raw)
	# Relax only where a bend is tighter than MIN_RADIUS.
	for pass_i in 400:
		var m := pts.size()
		var w := PackedFloat32Array()
		w.resize(m)
		var tight := false
		for i in m:
			if radius_at(pts, i) < MIN_RADIUS:
				tight = true
				for k in range(-6, 7):
					var j := posmod(i + k, m)
					w[j] = maxf(w[j], 1.0 - absf(k) / 7.0)
		if not tight:
			break
		var q := pts.duplicate()
		for i in m:
			if w[i] > 0.0:
				q[i] = pts[i].lerp((pts[(i - 1 + m) % m] + pts[(i + 1) % m]) * 0.5, w[i])
		pts = _resample(q)
	return pts

static func radius_at(pts: PackedVector2Array, i: int) -> float:
	var m := pts.size()
	var u := pts[i] - pts[(i - 3 + m) % m]
	var v := pts[(i + 3) % m] - pts[i]
	return (u.length() + v.length()) * 0.5 / maxf(absf(u.angle_to(v)), 0.0001)

static func _resample(raw: PackedVector2Array) -> PackedVector2Array:
	var total := 0.0
	var m := raw.size()
	for i in m:
		total += raw[i].distance_to(raw[(i + 1) % m])
	var count := roundi(total / STEP)
	var step := total / count
	var out := PackedVector2Array([raw[0]])
	var acc := 0.0
	for i in m:
		var a := raw[i]
		var b := raw[(i + 1) % m]
		var l := a.distance_to(b)
		while out.size() < count and acc + l >= step * out.size():
			out.append(a.lerp(b, (step * out.size() - acc) / l))
		acc += l
	return out

static func normal_at(pts: PackedVector2Array, i: int) -> Vector2:
	var m := pts.size()
	return (pts[posmod(i + 1, m)] - pts[posmod(i - 1, m)]).normalized().orthogonal()

# ---------------------------------------------------------------- things on the road
static func _items(pts: PackedVector2Array) -> Array[int]:
	var out: Array[int] = []
	var m := pts.size()
	var rows := maxi(6, m / 108)   # longer laps get more presents
	for k in rows:
		var base := int((k + 0.6) * m / float(rows))
		var best := base
		var best_v := -1.0
		for o in range(-22, 23):
			var v := 1e9
			for s in range(-5, 6):
				v = minf(v, radius_at(pts, posmod(base + o + s, m)))
			v = minf(v, 1500.0) - absf(o) * 4.0
			if v > best_v:
				best_v = v
				best = posmod(base + o, m)
		out.append(best)
	out.sort()
	return out

static func _gap(a: int, b: int, m: int) -> int:
	var d := absi(a - b)
	return mini(d, m - d)

static func _puddles(t: Dictionary, rng: RandomNumberGenerator) -> void:
	var pts: PackedVector2Array = t.pts
	var items: Array = t.items
	var m := pts.size()
	var side := 1.0
	for k in items.size() - 1:
		var a: int = items[k]
		var b: int = items[k + 1]
		var i := int(lerpf(a, b, rng.randf_range(0.45, 0.6)))
		var r := rng.randf_range(48, 60)
		var pos := pts[i % m] + normal_at(pts, i) * side * rng.randf_range(48, 62)
		t.puddles.append({pos = pos, r = r, kind = "slip" if k % 2 == 0 else "slow"})
		side = -side

static func _edge_obstacles(t: Dictionary, kinds: Array, rng: RandomNumberGenerator) -> void:
	var pts: PackedVector2Array = t.pts
	var m := pts.size()
	var used: Array[int] = []
	for tries in 400:
		if used.size() == 5:
			break
		var i := rng.randi_range(40, m - 40)
		var r := rng.randf_range(18, 23)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var pos := pts[i] + normal_at(pts, i) * side * (float(t.width) * 0.5 - r - 2.0)
		var ok := true
		for u in used:
			ok = ok and _gap(i, u, m) > 45
		for u: int in t.items:
			ok = ok and _gap(i, u, m) > 9
		for p: Dictionary in t.puddles:
			ok = ok and pos.distance_to(p.pos) > 260.0
		if ok:
			used.append(i)
			t.obstacles.append({a = pos, b = pos, r = r, kind = kinds[used.size() % kinds.size()]})

## Free spot for the map credit, as close to the start line as possible.
static func _credit_rect(t: Dictionary) -> Rect2:
	var pts: PackedVector2Array = t.pts
	var inner: Rect2 = (t.table as Rect2).grow(-24.0)
	var need := pow(float(t.width) * 0.5 + 40.0, 2)
	for reach: Vector2i in [Vector2i(200, 900), Vector2i(900, 5000)]:
		for k: float in [1.0, 0.8, 0.65]:
			var size := Vector2(860, 84) * k
			for d in range(reach.x, reach.y, 50):
				for a in 32:
					var r := Rect2(pts[0] + Vector2.from_angle(TAU * a / 32.0) * d - size * 0.5, size)
					if not inner.encloses(r):
						continue
					var ok := true
					for o: Dictionary in t.obstacles + t.keep:
						if o.get("kind", "poi") == "poi" and _hits_box(o, r):
							ok = false
							break
					if not ok:
						continue
					for q in range(0, pts.size(), 2):
						if pts[q].clamp(r.position, r.end).distance_squared_to(pts[q]) < need:
							ok = false
							break
					if ok:
						return r
	return Rect2(inner.position, Vector2(559, 55))

static func _hits_box(o: Dictionary, r: Rect2) -> bool:
	for k in 5:
		var q := (o.a as Vector2).lerp(o.b, k / 4.0)
		if q.distance_to(q.clamp(r.position, r.end)) < float(o.r) + 10.0:
			return true
	return false

# ---------------------------------------------------------------- real map: landmarks, names, bends
static func text_width(s: String, size: int) -> float:
	return ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

static func _road_free(pts: PackedVector2Array, a: Vector2, b: Vector2, need: float) -> bool:
	for p in pts:
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_squared_to(p) < need * need:
			return false
	return true

static func _free_of(list: Array, a: Vector2, b: Vector2, r: float) -> bool:
	for o: Dictionary in list:
		if seg_dist(a, b, o.a, o.b) < r + float(o.r):
			return false
	return true

## Landmarks become solid; their name ribbons and the street names are kept free of scatter (t.keep).
static func _places(t: Dictionary) -> void:
	var pts: PackedVector2Array = t.pts
	var half := float(t.width) * 0.5
	var tb: Rect2 = t.table
	var pois := []
	for p: Dictionary in t.map.pois:
		if tb.grow(-10.0).has_point(p.pos) and _road_free(pts, p.pos, p.pos, half + p.r + 25.0) and _free_of(pois, p.pos, p.pos, p.r):
			pois.append({a = p.pos, b = p.pos, r = p.r, kind = "poi", poi = p.kind, name = p.name})
	for o: Dictionary in pois:
		if o.name == "":
			continue
		var w := text_width(o.name, TAG_SIZE) + 40.0
		var reach := Vector2(maxf(0.0, w * 0.5 - 22.0), 0)
		var spots := []
		for dy: float in [o.r + 30.0, -o.r - 30.0]:
			for dx: float in [0.0, -0.3, 0.3]:
				spots.append(Vector2(dx * w, dy))
		for dx: float in [1.0, -1.0]:
			spots.append(Vector2(dx * (o.r + w * 0.5 + 8.0), 0))
		var others := pois.filter(func(q): return not is_same(q, o))
		var tag := Vector2(0, float(o.r) * 0.7)   # nowhere free: on the landmark itself
		for s: Vector2 in spots:
			var c: Vector2 = o.a + s
			if tb.grow(-34.0).has_point(c - reach) and tb.grow(-34.0).has_point(c + reach) \
					and _road_free(pts, c - reach, c + reach, half + 44.0) and _free_of(others + t.keep, c - reach, c + reach, 28.0):
				tag = s
				break
		o.tag = o.a + tag
		o.tag_w = w
		reach.x += 24.0   # ribbon ends
		t.keep.append({a = o.tag - reach, b = o.tag + reach, r = 26.0})
	t.obstacles.append_array(pois)
	var labels := []
	for l: Dictionary in t.map.labels:
		var reach := Vector2.from_angle(l.angle) * text_width(l.text, LABEL_SIZE) * 0.5
		var a: Vector2 = l.pos - reach
		var b: Vector2 = l.pos + reach
		if tb.grow(-30.0).has_point(a) and tb.grow(-30.0).has_point(b) and _road_free(pts, a, b, half + 26.0) \
				and _free_of(pois + t.keep, a, b, 22.0):
			labels.append(l)
			t.keep.append({a = a, b = b, r = 22.0})
	t.map.labels = labels

## Runs of samples that turn tighter than rmax: {from, to (may pass the end), side (+1/-1: normal_at * side is the outside), r}
static func bends(pts: PackedVector2Array, rmax: float, least := 5) -> Array:
	var m := pts.size()
	var k := PackedFloat32Array()
	for i in m:
		k.append((pts[i] - pts[posmod(i - 5, m)]).angle_to(pts[(i + 5) % m] - pts[i]) / (5.0 * STEP))
	var out := []
	var first := 0
	while first < m and absf(k[first]) * rmax > 1.0:
		first += 1
	var i := first
	while i < first + m:
		var c := k[i % m]
		if absf(c) * rmax <= 1.0:
			i += 1
			continue
		var j := i
		var top := 0.0
		while j < first + m and absf(k[j % m]) * rmax > 1.0 and signf(k[j % m]) == signf(c):
			top = maxf(top, absf(k[j % m]))
			j += 1
		if j - i >= least:
			out.append({from = i, to = j - 1, side = signf(c), r = 1.0 / top})
		i = j
	return out

## Solid tyre walls behind the gravel of the tighter bends.
static func _tyre_walls(t: Dictionary) -> void:
	var pts: PackedVector2Array = t.pts
	var m := pts.size()
	for b: Dictionary in bends(pts, 520.0, 8):
		var i: int = b.from + 3
		while i + 4 <= b.to:
			var p := pts[i % m] + normal_at(pts, i) * float(b.side) * (float(t.width) * 0.5 + 205.0)
			var q := pts[(i + 4) % m] + normal_at(pts, i + 4) * float(b.side) * (float(t.width) * 0.5 + 205.0)
			var inner: Rect2 = (t.table as Rect2).grow(-40.0)
			if inner.has_point(p) and inner.has_point(q) and p.distance_to(q) < 260.0 and _clear(t, pts, p, q, 22.0) and not _wet(t, p, 30.0) and not _wet(t, q, 30.0):
				t.obstacles.append({a = p, b = q, r = 22.0, kind = "tyrewall"})
			i += 7
	for b: Dictionary in bends(pts, 520.0, 8):   # nothing else lies in the gravel
		for i in range(b.from, b.to + 1, 4):
			var p := pts[i % m] + normal_at(pts, i) * float(b.side) * (float(t.width) * 0.5 + 90.0)
			t.keep.append({a = p, b = p, r = 70.0})

static func _wet(t: Dictionary, p: Vector2, r: float) -> bool:
	for w: PackedVector2Array in t.map.get("water", []):
		if Geometry2D.is_point_in_polygon(p, w):
			return true
		for i in w.size():
			if Geometry2D.get_closest_point_to_segment(p, w[i], w[(i + 1) % w.size()]).distance_to(p) < r:
				return true
	return false

## Without park data (hand-made tracks, old files) ponds may lie anywhere.
static func _in_park(t: Dictionary, p: Vector2) -> bool:
	return false if not t.map.has("green") else (t.map.green as Array).any(func(g): return Geometry2D.is_point_in_polygon(p, g))

static func _on_street(t: Dictionary, p: Vector2, r: float) -> bool:
	for l: PackedVector2Array in t.map.get("streets", []):
		for i in l.size() - 1:
			if Geometry2D.get_closest_point_to_segment(p, l[i], l[i + 1]).distance_to(p) < r:
				return true
	return false

# ---------------------------------------------------------------- scatter
static func _scatter(t: Dictionary, defs: Array, rng: RandomNumberGenerator) -> void:
	var pts: PackedVector2Array = t.pts
	for d: Array in defs:
		var made := 0
		for tries in maxi(700 if float(d[2]) > 130.0 else 160, int(d[1]) * 12 if t.theme == "map" else 0):
			if made == int(d[1]):
				break
			var r := rng.randf_range(d[2], d[3])
			var half := Vector2.from_angle(rng.randf() * TAU) * float(d[4])
			var c := Vector2(rng.randf_range(0, t.table.size.x), rng.randf_range(0, t.table.size.y))
			if d[0] == "toycar" and not (t.map.get("streets", []) as Array).is_empty():   # parked in a real street
				var l: PackedVector2Array = t.map.streets[rng.randi() % t.map.streets.size()]
				var s := rng.randi() % (l.size() - 1)
				c = l[s].lerp(l[s + 1], rng.randf())
				half = (l[s + 1] - l[s]).normalized() * float(d[4])
			var a := c - half
			var b := c + half
			var inner: Rect2 = (t.table as Rect2).grow(-r - 14.0)
			if not (inner.has_point(a) and inner.has_point(b)):
				continue
			if _clear(t, pts, a, b, r):
				var park := _in_park(t, c)
				if (d[0] in ["house", "flats"] and park) or (d[0] == "pond" and not park and t.map.has("green")):
					continue
				if not (t.map as Dictionary).is_empty() and (_wet(t, c, r + 14.0) or (d[0] != "toycar" and _on_street(t, c, r + 10.0))):
					continue
				made += 1
				t.obstacles.append({a = a, b = b, r = r, kind = d[0]})

static func _clear(t: Dictionary, pts: PackedVector2Array, a: Vector2, b: Vector2, r: float) -> bool:
	var need := float(t.width) * 0.5 + r + 30.0
	var need2 := need * need
	for k in range(0, pts.size(), 2):
		if Geometry2D.get_closest_point_to_segment(pts[k], a, b).distance_squared_to(pts[k]) < need2:
			return false
	if t.has("credit"):
		var box: Rect2 = (t.credit.rect as Rect2).grow(r + 10.0)
		if box.has_point(a) or box.has_point(b) or box.has_point((a + b) * 0.5):
			return false
	for o: Dictionary in t.obstacles + t.keep:
		if seg_dist(a, b, o.a, o.b) < r + float(o.r) + 14.0:
			return false
	return true

static func seg_dist(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> float:
	if a != b and c != d and Geometry2D.segment_intersects_segment(a, b, c, d) != null:
		return 0.0
	return minf(minf(Geometry2D.get_closest_point_to_segment(a, c, d).distance_to(a), Geometry2D.get_closest_point_to_segment(b, c, d).distance_to(b)),
		minf(Geometry2D.get_closest_point_to_segment(c, a, b).distance_to(c), Geometry2D.get_closest_point_to_segment(d, a, b).distance_to(d)))
