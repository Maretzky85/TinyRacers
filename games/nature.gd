extends Node2D
## Trees, grass, street life, boats and race-day clutter for the real-road maps, plus grass and
## flowers for the garden. Pure decoration: nothing here is solid. Set `track` (get_track result)
## before add_child. All sprites come from one atlas, so neighbours batch into few draw calls.
## The atlas and the table below are made by tools/bake_nature.sh; never edit them by hand.
##
## Side effect: trees that stand in city blocks are added to track.keep, so that track_art,
## which draws later, prints no house under them.

# ATLAS begin
const ATLAS := {
	autumn = [Rect2(1328, 292, 200, 220), Rect2(1112, 292, 200, 220), Rect2(896, 292, 200, 220)],
	barge = [Rect2(1192, 760, 472, 152), Rect2(704, 760, 472, 152)],
	bench = [Rect2(236, 1736, 108, 72), Rect2(112, 1736, 108, 72)],
	bicycle = [Rect2(644, 1736, 96, 72), Rect2(532, 1736, 96, 72)],
	birch = [Rect2(1592, 8, 156, 236), Rect2(1420, 8, 156, 236)],
	blossom = [Rect2(8, 544, 184, 200), Rect2(1716, 292, 184, 200)],
	board = [Rect2(848, 1392, 312, 108), Rect2(520, 1392, 312, 108), Rect2(192, 1392, 312, 108), Rect2(172, 1264, 312, 108)],
	bus_k = [Rect2(1288, 1264, 292, 108)],
	bus_p = [Rect2(980, 1264, 292, 108)],
	bus_w = [Rect2(1596, 1264, 292, 108)],
	bush = [Rect2(1648, 1516, 124, 96), Rect2(1508, 1516, 124, 96), Rect2(1368, 1516, 124, 96)],
	bush_flower = [Rect2(1088, 1516, 124, 96), Rect2(1228, 1516, 124, 96)],
	camper = [Rect2(268, 944, 248, 148), Rect2(532, 944, 248, 148)],
	carriage = [Rect2(1680, 760, 268, 152)],
	cart = [Rect2(1892, 944, 148, 140)],
	clover = [Rect2(704, 1828, 68, 52), Rect2(788, 1828, 68, 52)],
	couple = [Rect2(1172, 1632, 88, 84)],
	crowd = [Rect2(1392, 544, 352, 184), Rect2(1024, 544, 352, 184), Rect2(656, 544, 352, 184)],
	duck = [Rect2(1628, 1828, 56, 44), Rect2(1700, 1828, 56, 44), Rect2(1772, 1828, 56, 44)],
	fir = [Rect2(8, 292, 156, 236), Rect2(180, 292, 156, 236), Rect2(1764, 8, 156, 236)],
	flag = [Rect2(104, 760, 96, 164), Rect2(216, 760, 96, 164), Rect2(328, 760, 96, 164), Rect2(440, 760, 96, 164)],
	flowerbed = [Rect2(500, 1264, 168, 108), Rect2(684, 1264, 168, 108), Rect2(8, 1392, 168, 108)],
	flowers = [Rect2(428, 1828, 76, 56), Rect2(612, 1828, 76, 56), Rect2(520, 1828, 76, 56), Rect2(336, 1828, 76, 56), Rect2(244, 1828, 76, 56), Rect2(8, 1828, 76, 56)],
	goat = [Rect2(1068, 1632, 88, 84), Rect2(964, 1632, 88, 84)],
	grass = [Rect2(1752, 1736, 148, 68), Rect2(1588, 1736, 148, 68), Rect2(1424, 1736, 148, 68), Rect2(756, 1736, 148, 68)],
	hay = [Rect2(1788, 1516, 116, 88), Rect2(1208, 1108, 168, 124)],
	hedge = [Rect2(920, 1736, 184, 68), Rect2(1120, 1736, 184, 68)],
	hut = [Rect2(552, 760, 136, 156)],
	lamp = [Rect2(1984, 544, 56, 168), Rect2(8, 760, 80, 168)],
	lilies = [Rect2(672, 1632, 132, 88), Rect2(524, 1632, 132, 88), Rect2(376, 1632, 132, 88)],
	log = [Rect2(360, 1736, 156, 72)],
	marquee = [Rect2(380, 544, 260, 192)],
	mushroom = [Rect2(100, 1828, 56, 56), Rect2(172, 1828, 56, 56)],
	parasol = [Rect2(328, 1108, 144, 140), Rect2(168, 1108, 144, 140), Rect2(8, 1108, 144, 140)],
	person = [Rect2(1752, 1632, 52, 80), Rect2(1684, 1632, 52, 80), Rect2(1616, 1632, 52, 80), Rect2(1548, 1632, 52, 80), Rect2(1480, 1632, 52, 80), Rect2(1412, 1632, 52, 80), Rect2(1344, 1632, 52, 80), Rect2(1276, 1632, 52, 80)],
	picnic = [Rect2(8, 1264, 148, 112)],
	pigeon = [Rect2(1844, 1828, 48, 36), Rect2(1908, 1828, 48, 36), Rect2(1972, 1828, 48, 36)],
	poplar = [Rect2(128, 8, 104, 268), Rect2(8, 8, 104, 268)],
	reeds = [Rect2(1576, 1108, 104, 112), Rect2(1696, 1108, 104, 112), Rect2(1816, 1108, 104, 112), Rect2(1936, 1108, 104, 112)],
	rock = [Rect2(1916, 1736, 80, 64), Rect2(1820, 1632, 104, 80), Rect2(872, 1828, 68, 52), Rect2(820, 1632, 128, 88)],
	rowboat = [Rect2(8, 1632, 168, 88), Rect2(192, 1632, 168, 88)],
	sailboat = [Rect2(1544, 292, 156, 200), Rect2(208, 544, 156, 200)],
	smallfir = [Rect2(156, 944, 96, 148), Rect2(1092, 944, 96, 148)],
	smalltree = [Rect2(944, 944, 132, 148), Rect2(796, 944, 132, 148), Rect2(8, 944, 132, 148)],
	stall = [Rect2(1720, 944, 156, 144), Rect2(1548, 944, 156, 144), Rect2(1376, 944, 156, 144), Rect2(1204, 944, 156, 144)],
	statue = [Rect2(1760, 544, 96, 176), Rect2(1872, 544, 96, 176)],
	stump = [Rect2(1320, 1736, 88, 68)],
	swan = [Rect2(8, 1736, 88, 76), Rect2(1940, 1632, 88, 76)],
	tent = [Rect2(488, 1108, 164, 124), Rect2(668, 1108, 164, 124), Rect2(848, 1108, 164, 124), Rect2(1028, 1108, 164, 124)],
	tram_k = [Rect2(8, 1516, 524, 100)],
	tram_p = [Rect2(548, 1516, 524, 100)],
	tram_w = [Rect2(1176, 1392, 524, 100)],
	tree = [Rect2(412, 8, 236, 256), Rect2(664, 8, 236, 256), Rect2(916, 8, 236, 256), Rect2(1168, 8, 236, 256)],
	tuft = [Rect2(1544, 1828, 68, 48), Rect2(1460, 1828, 68, 48), Rect2(1376, 1828, 68, 48), Rect2(1292, 1828, 68, 48), Rect2(1208, 1828, 68, 48), Rect2(1124, 1828, 68, 48), Rect2(1040, 1828, 68, 48), Rect2(956, 1828, 68, 48)],
	tvtower = [Rect2(248, 8, 148, 260)],
	tyres = [Rect2(868, 1264, 96, 108), Rect2(1392, 1108, 168, 112)],
	willow = [Rect2(352, 292, 256, 232), Rect2(624, 292, 256, 232)],
}
# ATLAS end
const TEX := "res://art/nature.png"
const K := 2.0          # atlas px per game px
const CELL := 1024.0    # one node per cell: Godot skips those off screen
const NEAR := 40.0      # grid of nearest road samples
const REACH := 300.0    # beyond this the road does not matter
const HASH := 160.0     # grid of occupied circles

## Trees, bushes and extras per place, most common first (repeats = weight).
const CITY := {
	"WARSZAWA": {trees = ["tree", "tree", "tree", "birch", "birch", "poplar"], alley = ["smalltree"], tram = "tram_w", bus = "bus_w",
		square = ["bench", "parasol", "bicycle", "flowerbed", "statue", "stall"]},
	"KRAK": {trees = ["tree", "tree", "tree", "autumn", "blossom", "willow"], alley = ["smalltree"], tram = "tram_k", bus = "bus_k",
		square = ["cart", "carriage", "parasol", "stall", "cart", "bench", "flowerbed"]},
	"POZNA": {trees = ["tree", "tree", "tree", "poplar", "blossom", "birch"], alley = ["smalltree"], tram = "tram_p", bus = "bus_p",
		square = ["goat", "goat", "bicycle", "stall", "parasol", "bench", "flowerbed"]},
	"": {trees = ["tree", "tree", "tree", "birch", "autumn", "fir"], alley = ["smalltree"], tram = "", bus = "bus_k",
		square = ["bench", "parasol", "stall", "bicycle", "flowerbed"]},
}

var track: Dictionary
var stats := {}

var _tex: Texture2D
var _g := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _tb: Rect2
var _half := 120.0
var _road := PackedVector2Array()   # every second centreline sample
var _near := PackedInt32Array()     # per NEAR cell: index into _road, -1 = far away
var _nw := 0
var _full: Array[PackedVector3Array] = []   # per HASH cell: circles (x, y, r) that touch it
var _hw := 0
var _hh := 0
var _water: Array = []   # [polygon, bounds]
var _green: Array = []
var _cells := {}
var _count := 0
var _city: Dictionary
var _style := ""

static func wanted(t: Dictionary) -> bool:
	return t.get("theme", "") in ["map", "garden"]

func _ready() -> void:
	if track.is_empty() or not wanted(track):
		return
	_tex = _texture()
	if _tex == null:
		return
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var t0 := Time.get_ticks_usec()
	_prepare()
	if track.theme == "garden":
		_garden()
	else:
		_solid_trees()
		if _style == "city":
			_traffic()
		_sights()
		if _style == "circuit":
			_raceday()
		_banks()
		if _style == "city":
			_avenues()
		_fill()
		_verge()
	_build()
	stats = {sprites = _count, ms = (Time.get_ticks_usec() - t0) / 1000.0, cells = _cells.size()}

func _texture() -> Texture2D:
	if ResourceLoader.exists(TEX):
		return load(TEX)
	var img := Image.load_from_file(TEX)   # not imported yet
	if img == null:
		return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# ---------------------------------------------------------------- what is where
func _prepare() -> void:
	_tb = track.table
	_half = float(track.width) * 0.5
	var id: String = track.get("name", "")
	_g.seed = hash(id)
	_noise.seed = hash(id) & 0xffff
	_noise.frequency = 1.0 / 620.0
	_noise.fractal_octaves = 2
	_city = CITY[""]
	for k: String in CITY:
		if k != "" and id.contains(k):
			_city = CITY[k]
	var map: Dictionary = track.get("map", {})
	_style = map.get("style", "")
	for w: PackedVector2Array in map.get("water", []):
		_water.append([w, _bounds(w)])
	for w: PackedVector2Array in map.get("green", []):
		_green.append([w, _bounds(w)])
	# nearest road sample around the road
	var pts: PackedVector2Array = track.pts
	for i in range(0, pts.size(), 2):
		_road.append(pts[i])
	_nw = int(_tb.size.x / NEAR) + 1
	var nh := int(_tb.size.y / NEAR) + 1
	_near.resize(_nw * nh)
	_near.fill(-1)
	var best := PackedFloat32Array()
	best.resize(_nw * nh)
	best.fill(REACH * REACH)
	var span := int(REACH / NEAR)
	for i in _road.size():
		var p := _road[i] / NEAR
		var cx := int(p.x)
		var x0 := maxi(0, cx - span)
		var x1 := mini(_nw - 1, cx + span)
		for y in range(maxi(0, int(p.y) - span), mini(nh - 1, int(p.y) + span) + 1):
			var dy := (y + 0.5 - p.y) * NEAR
			dy *= dy
			var c := y * _nw + x0
			for x in range(x0, x1 + 1):
				var dx := (x + 0.5 - p.x) * NEAR
				var d := dx * dx + dy
				if d < best[c]:
					best[c] = d
					_near[c] = i
				c += 1
	# solid things, name ribbons, street names, credit
	_hw = int(_tb.size.x / HASH) + 1
	_hh = int(_tb.size.y / HASH) + 1
	_full.resize(_hw * _hh)
	for o: Dictionary in track.obstacles:
		_block_line(o.a, o.b, float(o.r) * (1.12 if o.kind == "poi" else 1.0) + 6.0)
		_block_line(o.a + CROWN, o.b + CROWN, minf(float(o.r), 40.0))   # no crown in front of it
		if o.kind == "poi":   # towers and roofs
			_block_line(o.a - Vector2(0, o.r * 0.6), o.a - Vector2(0, o.r * 0.95), float(o.r) * 0.75)
	for o: Dictionary in track.get("keep", []):
		_block_line(o.a, o.b, float(o.r) + 8.0)
		_block_line(o.a + CROWN, o.b + CROWN, float(o.r))
	if track.has("credit"):
		var r: Rect2 = track.credit.rect
		var h := r.size.y * 0.5
		_block_line(r.position + Vector2(h, h), r.end - Vector2(h, h), h + 14.0)

func _bounds(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for v in p:
		r = r.expand(v)
	return r

func _in(polys: Array, p: Vector2) -> bool:
	for q: Array in polys:
		if (q[1] as Rect2).has_point(p) and Geometry2D.is_point_in_polygon(p, q[0]):
			return true
	return false

## Whole disc in water (want = true) or on land (want = false)?
func _all(p: Vector2, r: float, want: bool) -> bool:
	if _water.is_empty():
		return not want
	if _in(_water, p) != want:
		return false
	for k in 6:
		if _in(_water, p + Vector2.from_angle(TAU * k / 6.0) * r) != want:
			return false
	return true

func _road_dist(p: Vector2) -> float:
	if not _tb.has_point(p):
		return 0.0
	var i := _near[int(p.y / NEAR) * _nw + int(p.x / NEAR)]
	return REACH if i < 0 else p.distance_to(_road[i])

func _block_line(a: Vector2, b: Vector2, r: float) -> void:
	var n := ceili(a.distance_to(b) / maxf(r, 20.0))
	for k in n + 1:
		_block(a.lerp(b, k / maxf(n, 1.0)), r)

func _block(p: Vector2, r: float) -> void:
	var v := Vector3(p.x, p.y, r)
	for y in range(clampi(int((p.y - r) / HASH), 0, _hh - 1), clampi(int((p.y + r) / HASH), 0, _hh - 1) + 1):
		for x in range(clampi(int((p.x - r) / HASH), 0, _hw - 1), clampi(int((p.x + r) / HASH), 0, _hw - 1) + 1):
			_full[y * _hw + x].append(v)

func _hits(p: Vector2, r: float) -> bool:
	for y in range(clampi(int((p.y - r) / HASH), 0, _hh - 1), clampi(int((p.y + r) / HASH), 0, _hh - 1) + 1):
		for x in range(clampi(int((p.x - r) / HASH), 0, _hw - 1), clampi(int((p.x + r) / HASH), 0, _hw - 1) + 1):
			for v in _full[y * _hw + x]:
				var dx := v.x - p.x
				var dy := v.y - p.y
				var d := v.z + r
				if dx * dx + dy * dy < d * d:
					return true
	return false

# ---------------------------------------------------------------- placing
const CROWN := Vector2(0, 42)   # a tree this far below something would hide it
const LOW := {tuft = 14.0, flowers = 14.0, clover = 14.0, grass = 20.0}   # flat things may come close to the kerb

## Tries to stand sprite `name` with its foot at p. pack < 1 lets crowns overlap. Returns success.
func _put(name: String, p: Vector2, scale := 1.0, pack := 1.0, wet := false) -> bool:
	var regs: Array = ATLAS[name]
	var reg: Rect2 = regs[_g.randi() % regs.size()]
	var s := reg.size / K * scale
	var low := LOW.has(name)
	var c := p if low or wet else p - Vector2(0, s.y * 0.36)
	var r := maxf(s.x, s.y) * 0.46
	if not _tb.grow(-r - 16.0).has_point(c):
		return false
	if _road_dist(c) < _half + (float(LOW[name]) + s.x * 0.4 if low else r + (70.0 if wet else 24.0)):   # wet: also out of the bridge's shadow
		return false
	var room := s.x * (0.3 if low else 0.42) * pack
	if _hits(p if not low else c, room) or (not low and s.y > s.x * 1.3 and _hits(c - Vector2(0, s.y * 0.2), room * 0.8)):
		return false
	if not wet and not _all(p, s.x * 0.4, false):
		return false
	_block(p, room)
	_stamp(reg, c, s, 0.0, _g.randf() < 0.5 and not name in ["board", "cart"])
	return true

## Seen from straight above: may be turned. Checks its whole length.
func _put_long(name: String, p: Vector2, ang: float, wet: bool, gap := 45.0) -> bool:
	var regs: Array = ATLAS[name]
	var reg: Rect2 = regs[_g.randi() % regs.size()]
	var s := reg.size / K
	var d := Vector2.from_angle(ang)
	var n := maxi(1, ceili(s.x / s.y))
	for k in n + 1:
		var q := p + d * s.x * (k / float(n) - 0.5) * 0.92
		if not _tb.grow(-s.y).has_point(q) or _road_dist(q) < _half + gap + s.y * 0.5 or _hits(q, s.y * 0.42):
			return false
		if (wet and not _all(q, s.y * 0.6, true)) or (not wet and _in(_water, q)):
			return false
	_block_line(p - d * s.x * 0.42, p + d * s.x * 0.42, s.y * 0.45)
	_stamp(reg, p, s, ang, false)
	return true

func _stamp(reg: Rect2, c: Vector2, s: Vector2, ang: float, flip: bool) -> void:
	var cell := Vector2i(c / CELL)
	if not _cells.has(cell):
		_cells[cell] = []
	if ATLAS.lamp.has(reg):   # for night races
		if not track.has("lamps"): track.lamps = PackedVector2Array()
		track.lamps.append(c - Vector2(0, s.y * 0.35))
	_count += 1
	var v := _g.randf_range(0.93, 1.03)
	_cells[cell].append([c.y + (s.y * 0.4 if ang == 0.0 else 0.0), _count, reg, c, s, ang, flip, Color(v, v, v)])

func _build() -> void:
	var keys := _cells.keys()
	keys.sort_custom(func(a, b): return a.y < b.y or (a.y == b.y and a.x < b.x))
	for k: Vector2i in keys:
		var list: Array = _cells[k]
		list.sort()   # by foot, back to front
		var node := Node2D.new()
		node.draw.connect(_draw_cell.bind(node, list))
		add_child(node)

func _draw_cell(ci: Node2D, list: Array) -> void:
	for o: Array in list:
		var s: Vector2 = o[4]
		if o[5] != 0.0:
			ci.draw_set_transform(o[3], o[5])
			ci.draw_texture_rect_region(_tex, Rect2(-s * 0.5, s), o[2], o[7])
			ci.draw_set_transform(Vector2.ZERO)
		else:
			ci.draw_texture_rect_region(_tex, Rect2(o[3] - s * 0.5, Vector2(-s.x if o[6] else s.x, s.y)), o[2], o[7])

func _pick(a: Array) -> String:
	return a[_g.randi() % a.size()]

func _around(p: Vector2, r0: float, r1: float) -> Vector2:
	return p + Vector2.from_angle(_g.randf() * TAU) * Vector2(1.0, 0.8) * _g.randf_range(r0, r1)

func _try(name: String, p: Vector2, r0: float, r1: float, tries := 6, scale := 1.0) -> bool:
	for k in tries:
		if _put(name, _around(p, r0, r1), scale):
			return true
	return false

## The solid trees of the track get the same look: a sprite right over track_art's printed one.
func _solid_trees() -> void:
	var regs: Array = ATLAS.tree
	for o: Dictionary in track.obstacles:
		if o.kind == "tree":
			var reg: Rect2 = regs[_g.randi() % regs.size()]
			var k: float = float(o.r) / 47.0
			_stamp(reg, o.a + Vector2(0, 8.0 * k), reg.size / K * k, 0.0, _g.randf() < 0.5)

# ---------------------------------------------------------------- city
func _traffic() -> void:
	var runs := []   # straight stretches, longest first
	for l: PackedVector2Array in track.map.get("streets", []):
		var i := 0
		while i < l.size() - 1:
			var j := i + 1
			while j + 1 < l.size() and absf((l[i + 1] - l[i]).angle_to(l[j + 1] - l[j])) < 0.12:
				j += 1
			var len := l[i].distance_to(l[j])
			if len > 190.0:
				runs.append([-len, runs.size(), l[i], l[j]])
			i = j
	runs.sort()
	var made: Array[Vector2] = []
	var want := clampi(int(_tb.get_area() / 2.6e6), 5, 16)
	for r: Array in runs:
		if made.size() >= want:
			break
		var name: String = _city.tram if made.size() % 5 < 3 and _city.tram != "" and r[0] < -300.0 else _city.bus
		for u: float in [0.5, 0.3, 0.7]:
			var p: Vector2 = (r[2] as Vector2).lerp(r[3], u)
			if made.any(func(q): return q.distance_to(p) < 620.0):
				continue
			var a: float = (r[3] - r[2]).angle() + (PI if _g.randf() < 0.5 else 0.0)
			if _put_long(name, p, a, false):
				made.append(p)
				break

func _avenues() -> void:
	for l: PackedVector2Array in track.map.get("streets", []):
		var total := 0.0
		for i in l.size() - 1:
			total += l[i].distance_to(l[i + 1])
		if total < 260.0:
			continue
		var leafy := _noise.get_noise_2dv(l[l.size() / 2] * 1.7) > -0.08
		var step := 88.0 if leafy else 210.0
		var at := step * 0.5
		var k := _g.randi() % 4
		for i in l.size() - 1:
			var len := l[i].distance_to(l[i + 1])
			var d := (l[i + 1] - l[i]) / maxf(len, 0.01)
			while at < len:
				var side := 1.0 if k % 2 == 0 else -1.0
				var p := l[i] + d * at + d.orthogonal() * side * 27.0 + Vector2(0, 6)
				k += 1
				at += step
				var name := "lamp" if k % 5 == 0 or not leafy else "smalltree"
				if _put(name, p, 1.3 if name == "lamp" else _g.randf_range(0.8, 1.0), 0.8):
					_clear_houses(p)
			at -= len

func _clear_houses(p: Vector2) -> void:
	if track.has("keep"):
		track.keep.append({a = p, b = p, r = 18.0})

## People, stalls, pigeons and the like around the landmarks; crowds at the grandstands.
func _sights() -> void:
	for o: Dictionary in track.obstacles.filter(func(q): return q.kind == "poi"):
		var r: float = o.r
		var p: Vector2 = o.a + Vector2(0, r * 0.25)
		if _style == "circuit":
			match o.poi:
				"grandstand":
					for k in 2: _try("crowd", p, r + 90, r + 230, 8)
					for k in 2: _try("flag", p, r + 40, r + 160)
					for k in 5: _try("tent", p, r + 120, r + 420)
					_try("camper", p, r + 120, r + 380)
					_try("marquee", p, r + 110, r + 330)
				"pit_building", "paddock":
					for k in 4: _try("camper", p, r + 80, r + 330)
					for k in 2: _try("marquee", p, r + 90, r + 300)
					for k in 2: _try("flag", p, r + 40, r + 150)
					_try("tvtower", p, r + 80, r + 300)
				"forest":
					for k in 9: _try(_pick(["fir", "fir", "smallfir"]), p, r + 10, r + 170, 3)
					continue
			for k in 7: _try(_pick(["person", "person", "couple"]), p, r + 30, r + 260, 3)
			continue
		var mixed: Array = _city.square
		for k in 3: _try(mixed[(k + _g.randi() % 2) % mixed.size()], p, r + 40, r + 170, 7)
		for k in 8: _try(_pick(["person", "person", "person", "couple"]), p, r + 18, r + 150, 3)
		var flock := _around(p, r + 40, r + 120)
		for k in 7: _put("pigeon", _around(flock, 4, 46))
		_try("lamp", p, r + 25, r + 110, 10, 1.7)
		_try(_pick(["bush_flower", "flowerbed", "bush"]), p, r + 35, r + 110)

# ---------------------------------------------------------------- circuits
func _raceday() -> void:
	var pts: PackedVector2Array = track.pts
	var m := pts.size()
	var kit := ["tyres", "board", "flag", "hay", "crowd", "board", "tyres", "tvtower", "flag", "hut", "hay", "tent", "crowd", "camper"]
	var i := 10
	var k := 0
	while i < m - 6:
		var d := (pts[(i + 1) % m] - pts[i - 1]).normalized()
		for side: float in [1.0, -1.0]:
			var name: String = kit[k % kit.size()]
			k += 1
			var s: Vector2 = (ATLAS[name][0] as Rect2).size / K
			var off := _half + maxf(s.x, s.y) * 0.46 + 34.0 + _g.randf() * 30.0
			for extra: float in [0.0, 45.0, 100.0]:
				var p := pts[i] + d.orthogonal() * side * (off + extra) + Vector2(0, s.y * 0.36)
				if _put(name, p):
					if name == "tent":
						for q in 3: _try("tent", p, 80, 190)
					elif name == "crowd":
						_try("person", p, 90, 140)
					break
		i += 13 + _g.randi() % 8

# ---------------------------------------------------------------- water
func _banks() -> void:
	for w: Array in _water:
		var poly: PackedVector2Array = w[0]
		var cw := Geometry2D.is_polygon_clockwise(poly)
		var at := 30.0
		for i in poly.size():
			var a := poly[i]
			var b := poly[(i + 1) % poly.size()]
			var len := a.distance_to(b)
			var d := (b - a) / maxf(len, 0.01)
			var inward := d.orthogonal() * (1.0 if cw else -1.0)
			while at < len:
				var p := a + d * at
				at += _g.randf_range(42, 88)
				if not _tb.has_point(p):
					continue
				if not _in(_water, p + inward * 8.0):
					inward = -inward
				if _in(_water, p - inward * 14.0):
					continue   # not a shore: two areas meet here
				var n := _noise.get_noise_2dv(p * 2.0)
				if n > -0.05:
					_put("reeds", p + inward * 8.0, _g.randf_range(0.8, 1.05), 0.6, true)
					if _g.randf() < 0.4:
						_put("lilies", p + inward * _g.randf_range(42, 70), 1.0, 0.9, true)
				elif _g.randf() < 0.55:
					_put(_pick(["willow", "bush", "bush", "tree", "rock"]), p - inward * 52.0, 0.9, 0.8)
				else:
					_put(_pick(["rock", "tuft", "grass", "bench"]), p - inward * 30.0)
			at -= len
		# out on the water
		var box: Rect2 = (w[1] as Rect2).intersection(_tb)
		var y := box.position.y + 60.0
		while y < box.end.y:
			var x := box.position.x + 60.0
			while x < box.end.x:
				var p := Vector2(x, y) + Vector2(_g.randf_range(-60, 60), _g.randf_range(-50, 50))
				x += 165.0
				if not Geometry2D.is_point_in_polygon(p, poly):
					continue
				var u := _g.randf()
				if u < 0.16:
					var a0 := _g.randf() * PI
					for k in 6:
						if _put_long("barge", p, a0 + PI * k / 6.0, true):
							break
				elif u < 0.34:
					if _all(p, 60, true): _put("sailboat", p, 1.0, 1.0, true)
				elif u < 0.52:
					_put_long("rowboat", p, _g.randf() * TAU, true)
				elif u < 0.68:
					for k in 2:
						var q := _around(p, 0, 44)
						if _all(q, 24, true): _put("swan", q, 1.0, 1.0, true)
				elif u < 0.86:
					for k in 4:
						var q := _around(p, 0, 48)
						if _all(q, 18, true): _put("duck", q, 1.0, 1.0, true)
			y += 150.0

# ---------------------------------------------------------------- everything else
func _fill() -> void:
	var step := 112.0 if _style == "circuit" else 96.0
	var margin := 380.0   # the forest thickens towards the table edge
	var y := 30.0
	while y < _tb.size.y - 20.0:
		var x := 30.0
		while x < _tb.size.x - 20.0:
			var p := Vector2(x + _g.randf_range(-0.42, 0.42) * step, y + _g.randf_range(-0.42, 0.42) * step)
			x += step
			var near := _road_dist(p)
			if near < _half + 24.0 or _in(_water, p):
				continue
			var n := _noise.get_noise_2dv(p) + _g.randf_range(-0.1, 0.1)
			var park := _in(_green, p)
			if _style == "circuit":
				var edge := minf(minf(p.x, _tb.size.x - p.x), minf(p.y, _tb.size.y - p.y))
				if park: n += 0.22
				if edge < margin: n += 0.35 * (1.0 - edge / margin)
				if n > 0.12: _wood(p, n)
				else: _meadow(p, 0.8, false)
			elif park:
				if n > -0.07: _grove(p)
				else: _meadow(p, 1.0, true)
			elif _style == "city":
				_yard(p, n)
			elif n > 0.1: _grove(p)
			else: _meadow(p, 0.6, false)
		y += step

## Grass and flowers right along the kerb, except between houses.
func _verge() -> void:
	var pts: PackedVector2Array = track.pts
	var m := pts.size()
	var i := 3
	while i < m:
		var d := (pts[(i + 1) % m] - pts[i - 1]).normalized().orthogonal()
		for side: float in [1.0, -1.0]:
			var p := pts[i] + d * side * (_half + _g.randf_range(30, 95))
			if _style != "city" or _in(_green, p):
				_put("tuft" if _g.randf() < 0.75 else _pick(["flowers", "grass"]), p, _g.randf_range(0.85, 1.15))
		i += 2 + _g.randi() % 5

func _wood(p: Vector2, n: float) -> void:
	var u := _g.randf()
	var name := "fir" if u < 0.5 else ("smallfir" if u < 0.64 else ("tree" if u < 0.86 else ("birch" if u < 0.94 else "bush")))
	if not _put(name, p, _g.randf_range(0.88, 1.14), 0.62):
		_put(_pick(["tuft", "grass"]), p)
	elif n > 0.3:
		_put(_pick(["fir", "smallfir", "tuft"]), _around(p, 48, 66), _g.randf_range(0.85, 1.0), 0.6)

func _grove(p: Vector2) -> void:
	var name := _pick(_city.trees)
	if _g.randf() < 0.14: name = _pick(["bush", "bush_flower"])
	if not _put(name, p, _g.randf_range(0.78, 1.05), 0.66):
		_put(_pick(["tuft", "flowers", "grass"]), p)

func _meadow(p: Vector2, fill: float, people: bool) -> void:
	if _g.randf() > fill:
		return
	var u := _g.randf()
	if people and u < 0.16:
		_put(_pick(["bench", "picnic", "person", "couple", "flowerbed", "person", "hedge"]), p)
	elif u < 0.52:
		for k in 1 + _g.randi() % 3: _put("tuft", _around(p, 0, 34), _g.randf_range(0.85, 1.15), 0.8)
	elif u < 0.66: _put("grass", p)
	elif u < 0.84:
		for k in 1 + _g.randi() % 2: _put("flowers", _around(p, 0, 30))
	elif u < 0.93: _put(_pick(["bush", "bush", "bush_flower"]), p)
	else: _put(_pick(["rock", "stump", "log", "rock"]), p)

## Between the houses: leafy courtyards here and there, bare blocks elsewhere.
func _yard(p: Vector2, n: float) -> void:
	var u := _g.randf()
	var name := ""
	if n > 0.06: name = "tree" if u < 0.18 else ("smalltree" if u < 0.55 else ("bush" if u < 0.7 else ("tuft" if u < 0.85 else "")))
	elif u < 0.1: name = "smalltree"
	elif u < 0.17: name = "bush"
	elif u < 0.24: name = "tuft"
	elif u < 0.27: name = "person"
	if name != "" and _put(name, p, _g.randf_range(0.75, 0.92) if name == "tree" else 1.0, 0.85):
		_clear_houses(p)

func _garden() -> void:
	var y := 40.0
	while y < _tb.size.y - 30.0:
		var x := 40.0
		while x < _tb.size.x - 30.0:
			var p := Vector2(x + _g.randf_range(-50, 50), y + _g.randf_range(-50, 50))
			x += 118.0
			if _road_dist(p) < _half + 24.0:
				continue
			var u := _g.randf()
			var n := _noise.get_noise_2dv(p * 1.5)
			if u < 0.45:
				for k in 1 + _g.randi() % 3: _put("tuft", _around(p, 0, 38), _g.randf_range(0.9, 1.3), 0.8)
			elif u < 0.6: _put("grass", p, _g.randf_range(0.9, 1.2))
			elif u < 0.78 and n > -0.1:
				for k in 3: _put("flowers", _around(p, 0, 48))
			elif u < 0.93:
				for k in 2: _put("clover", _around(p, 0, 34), _g.randf_range(0.9, 1.3))
			else:
				for k in 2: _put("mushroom", _around(p, 0, 26), _g.randf_range(0.8, 1.0))
		y += 112.0
