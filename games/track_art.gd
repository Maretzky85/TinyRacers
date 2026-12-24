extends Node2D
## Draws one whole track (see tracks.gd) in a single cached _draw().
const Props = preload("res://games/props.gd")
var track: Dictionary
const Tracks = preload("res://games/tracks.gd")
const LANDMARKS = "res://games/landmarks.gd"   # optional

## Real-map colours, chosen from the track's name.
const TINTS = {
	"WARSZAWA": {ground = "e3e9f0", block = "c3cfdd", block2 = "aebdd0", street = "ffffff", casing = "adb9c9", rim = "7488a3", green = "bcd9b8", water = "74aede", ribbon = "33507a"},
	"KRAK": {ground = "f9ead3", block = "eab795", block2 = "dc9a78", street = "fffaf0", casing = "d8b48e", rim = "a65d3c", green = "c5d79a", water = "79b8d6", ribbon = "8e3b26"},
	"POZNA": {ground = "f5f5da", block = "f0d978", block2 = "d3dc84", street = "ffffff", casing = "cbc98c", rim = "6f9440", green = "a5d67d", water = "6cc0dd", ribbon = "33702f"},
	"": {ground = "f8f3e6", block = "e0d6c0", block2 = "d3c8b0", street = "ffffff", casing = "cbbfa6", rim = "a08d6a", green = "c9e0ae", water = "7ab9e0", ribbon = "4a4f5c"},
}
var _tint: Dictionary
var _map: Dictionary
var _water: Array = []   # clipped to the table
var _green: Array = []

const THEMES = {
	breakfast = {floor_a = "7d5a42", floor_b = "6f4e39", road = "54392d", road2 = "5e4134", edge = "fff3d6", edge2 = "f0b352", dash = "ffe9bf"},
	workshop = {floor_a = "5b6068", floor_b = "52575f", road = "383b42", road2 = "41454d", edge = "ffd23c", edge2 = "1d1e22", dash = "f4f4f0"},
	christmas = {floor_a = "4a2c25", floor_b = "40251f", road = "dfe9f4", road2 = "edf4fb", edge = "ffffff", edge2 = "d92b3a", dash = "8fb0d0"},
	desk = {floor_a = "6a6f7c", floor_b = "5f6470", road = "353947", road2 = "3e4353", edge = "ffffff", edge2 = "ff8a3c", dash = "eef4ff"},
	garden = {floor_a = "8d8478", floor_b = "7d7468", road = "7b6553", road2 = "866f5c", edge = "4c3a2a", edge2 = "d9d3c6", dash = "f7e6bf"},
	darkroom = {floor_a = "3a1512", floor_b = "30110f", road = "39363c", road2 = "444047", edge = "120d0c", edge2 = "f3d9bd", dash = "f6e2cc"},
	bath = {floor_a = "7f9aa8", floor_b = "6f8a99", road = "393d4b", road2 = "444858", edge = "ffffff", edge2 = "14a3b4", dash = "dff7ff"},
	pool = {floor_a = "4a3550", floor_b = "433049", road = "37333f", road2 = "423d4b", edge = "fff3d6", edge2 = "d8372f", dash = "ffe6a8"},
	map = {floor_a = "7a5a40", floor_b = "6c4f38", road = "4a4e57", road2 = "545963", edge = "cfc8b8", edge2 = "ffffff", dash = "ffffff"},
}
var _th: Dictionary
var _pts: PackedVector2Array
var _w := 240.0
var _xf := Transform2D()   # current obstacle
var _rng := RandomNumberGenerator.new()

## Landmarks are detailed, so each one is its own node: those off screen cost nothing.
func _ready() -> void:
	_tint = TINTS[""]
	for k: String in TINTS:
		if k != "" and String(track.get("name", "")).contains(k):
			_tint = TINTS[k]
	var pois: Array = track.get("obstacles", []).filter(func(o): return o.kind == "poi")
	pois.sort_custom(func(p, q): return p.a.y < q.a.y)
	for layer: Callable in [_landmark, _ribbon]:   # names above all landmarks
		for o: Dictionary in pois:
			var node := Node2D.new()
			node.draw.connect(func(): layer.call(node, o))
			add_child(node)

func _draw() -> void:
	if track.is_empty():
		return
	_th = THEMES.get(track.theme, Props.KIDS_THEME)
	_pts = track.pts
	_w = track.width
	_rng.seed = 77
	_map = track.get("map", {})
	if not _map.is_empty():
		_map_prep()
	_floor()
	_table()
	if Props.SCATTER.has(track.theme):
		Props.decals(self, track.theme, track.table, 5)
		draw_set_transform(Vector2.ZERO)
	_road()
	if not _map.is_empty():
		_street_names()   # after the bridges, whose railings would hide them
	if track.has("credit"):
		var cr: Rect2 = track.credit.rect
		_box(cr, Color(1, 1, 1, 0.8), 14)
		Minigame.text(self, cr.get_center(), track.credit.text, int(cr.size.y * 0.62), Color("2c3440"), Color(1, 1, 1, 0.9))
	for p: Dictionary in track.puddles:
		_puddle(p)
	for o: Dictionary in track.obstacles:
		if o.kind != "poi" and has_method("_o_" + String(o.kind)):
			_shadow(o)
	for o: Dictionary in track.obstacles:
		if o.kind != "poi":
			_obstacle(o)
	draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- small helpers
func _c(k: String) -> Color:
	return Color(_th[k])

func _disc(p: Vector2, r: float, c: Color) -> void:
	draw_circle(p, r, c, true, -1.0, r > 30.0)

func _ring(p: Vector2, r: float, w: float, c: Color) -> void:
	draw_arc(p, r, 0, TAU, 48, c, w, true)

func _poly(p: PackedVector2Array, c: Color) -> void:
	draw_colored_polygon(p, c)

func _capsule(a: Vector2, b: Vector2, r: float, c: Color) -> void:
	if a.is_equal_approx(b):
		draw_circle(a, r, c)
		return
	var ang := (b - a).angle()
	var p := PackedVector2Array()
	for i in 13:
		p.append(b + Vector2.from_angle(ang - PI / 2 + PI * i / 12.0) * r)
	for i in 13:
		p.append(a + Vector2.from_angle(ang + PI / 2 + PI * i / 12.0) * r)
	draw_colored_polygon(p, c)

func _box(r: Rect2, c: Color, rad := 6) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(rad)
	draw_style_box(sb, r)

## Wobbly round outline: a = lobe height, n = lobes.
func _blob(p: Vector2, r: float, a: float, n: int, ph := 0.0, steps := 48) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps:
		var t := TAU * i / steps
		out.append(p + Vector2.from_angle(t) * r * (1.0 + a * sin(t * n + ph) + a * 0.5 * sin(t * (n - 1) + ph * 2.3)))
	return out

func _ngon(p: Vector2, r: float, n: int, ph := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		out.append(p + Vector2.from_angle(ph + TAU * i / n) * r)
	return out

func _star(p: Vector2, r1: float, r2: float, n: int, ph := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n * 2:
		out.append(p + Vector2.from_angle(ph + PI * i / n) * (r1 if i % 2 == 0 else r2))
	return out

func _gear(r: float, n: int, depth: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var s := TAU / n
	for i in n:
		for q: Vector2 in [Vector2(0.0, r - depth), Vector2(0.18, r), Vector2(0.5, r), Vector2(0.68, r - depth)]:
			out.append(Vector2.from_angle((i + q.x) * s) * q.y)
	return out

# ---------------------------------------------------------------- floor + table
func _floor() -> void:
	var tb: Rect2 = track.table
	var f := tb.grow(1400)
	draw_rect(f, _c("floor_a"))
	if track.theme in ["workshop", "garden", "bath"]:
		var l := PackedVector2Array()
		for x in range(int(f.position.x), int(f.end.x), 400):
			l.append_array([Vector2(x, f.position.y), Vector2(x, f.end.y)])
		for y in range(int(f.position.y), int(f.end.y), 400):
			l.append_array([Vector2(f.position.x, y), Vector2(f.end.x, y)])
		draw_multiline(l, _c("floor_b"), 14)
	else:
		var k := 0
		for y in range(int(f.position.y), int(f.end.y), 180):
			if k % 2 == 0:
				draw_rect(Rect2(f.position.x, y, f.size.x, 180), _c("floor_b"))
			k += 1
		var l := PackedVector2Array()
		k = 0
		for y in range(int(f.position.y), int(f.end.y), 180):
			for x in range(int(f.position.x) + (k * 370) % 900, int(f.end.x), 900):
				l.append_array([Vector2(x, y), Vector2(x, y + 180)])
			l.append_array([Vector2(f.position.x, y), Vector2(f.end.x, y)])
			k += 1
		draw_multiline(l, _c("floor_a").darkened(0.35), 6)
	# The floor is far below: darken it and drop a big soft table shadow.
	draw_rect(f, Color(0, 0, 0.05, 0.38))
	for i in 5:
		_box(Rect2(tb.position + Vector2(40, 70), tb.size).grow(110 - i * 24), Color(0, 0, 0, 0.13), 120 - i * 16)

func _table() -> void:
	var tb: Rect2 = track.table
	if track.theme == "kids":
		Props.kids_table(self, tb)
		draw_set_transform(Vector2.ZERO)
		return
	var s := tb.size
	match String(track.theme):
		"breakfast":
			_box(tb.grow(26), Color("b9cfe6"), 34)
			_box(tb.grow(14), Color("ffffff"), 24)
			draw_rect(tb, Color("f3f8fd"))
			for x in range(0, int(s.x), 160):
				draw_rect(Rect2(x, 0, 80, s.y), Color(0.33, 0.6, 0.86, 0.33))
			for y in range(0, int(s.y), 160):
				draw_rect(Rect2(0, y, s.x, 80), Color(0.33, 0.6, 0.86, 0.33))
		"workshop":
			_box(tb.grow(24), Color("6b4526"), 10)
			var cols := [Color("c9955c"), Color("bf8a51"), Color("d19e66"), Color("c48f58")]
			var grain := PackedVector2Array()
			for k in 10:
				var y := k * 280.0
				draw_rect(Rect2(0, y, s.x, 280), cols[k % 4])
				for g in 26:
					var gx := _rng.randf_range(0, s.x - 700)
					var gy := y + _rng.randf_range(14, 266)
					grain.append_array([Vector2(gx, gy), Vector2(gx + _rng.randf_range(150, 700), gy + _rng.randf_range(-4, 4))])
			draw_multiline(grain, Color(0.42, 0.25, 0.1, 0.22), 4)
			var seams := PackedVector2Array()
			for k in range(1, 10):
				seams.append_array([Vector2(0, k * 280), Vector2(s.x, k * 280)])
			draw_multiline(seams, Color("7d5230"), 7)
			for k in 26:
				var p := Vector2(_rng.randf_range(80, s.x - 80), _rng.randf_range(80, s.y - 80))
				if k % 2 == 0:   # knots
					draw_set_transform(p, 0, Vector2(1.7, 1))
					_disc(Vector2.ZERO, 22, Color(0.42, 0.25, 0.1, 0.35))
					_disc(Vector2.ZERO, 11, Color(0.35, 0.2, 0.08, 0.5))
					draw_set_transform(Vector2.ZERO)
				else:            # old oil rings
					_ring(p, _rng.randf_range(50, 90), 9, Color(0.2, 0.12, 0.05, 0.16))
		"christmas":
			_box(tb.grow(26), Color("d8b04a"), 30)
			_box(tb.grow(14), Color("8e1f2b"), 20)
			draw_rect(tb, Color("14523a"))
			var dots := PackedVector2Array()
			var row := 0
			for y in range(50, int(s.y), 100):
				for x in range(50 + (row % 2) * 70, int(s.x), 140):
					dots.append_array([Vector2(x - 4, y - 4), Vector2(x + 4, y + 4)])
				row += 1
			draw_multiline(dots, Color("d9b24c"), 12)
			draw_rect(tb.grow(-40), Color("d9b24c"), false, 8)
		"map":
			if _map.is_empty(): _table_map(tb)
			elif _map.style == "circuit": _table_circuit(tb)
			else: _table_city(tb)
		"desk":
			_table_desk(tb)
		"garden":
			_table_garden(tb)
		"darkroom":
			_table_darkroom(tb)
		"bath":
			Props.bath_table(self, tb)
		"pool":
			Props.pool_table(self, tb)

## Light wooden desk with a big desk mat; the print on the mat is source code.
func _table_desk(tb: Rect2) -> void:
	var s := tb.size
	_box(tb.grow(24), Color("a88557"), 26)
	_box(tb, Color("e3cda3"), 12)
	var grain := PackedVector2Array()
	for g in 150:
		var p := Vector2(_rng.randf_range(0, s.x - 700), _rng.randf_range(10, s.y - 10))
		grain.append_array([p, p + Vector2(_rng.randf_range(200, 700), _rng.randf_range(-4, 4))])
	draw_multiline(grain, Color(0.55, 0.38, 0.18, 0.2), 4)
	var mat := tb.grow(-110)
	_box(mat.grow(8), Color("2c5a63"), 46)
	_box(mat, Color("4a8a90"), 40)
	draw_rect(mat.grow(-26), Color(1, 1, 1, 0.16), false, 5)
	var ink := [Color("ffd6a0"), Color("c8f0ff"), Color("f6b8dc"), Color("d8f5b8"), Color("ffffff")]
	var indent := 0
	var y := mat.position.y + 70.0
	while y < mat.end.y - 60.0:
		var x := mat.position.x + 170.0 + indent * 90.0
		draw_rect(Rect2(mat.position.x + 60, y, 46, 18), Color(1, 1, 1, 0.12))   # line number
		var stop := x + _rng.randf_range(500, mat.size.x - 700)
		while x < stop and _rng.randf() > 0.03:
			var w := _rng.randf_range(50, 260)
			_box(Rect2(x, y, w, 20), Color(ink[_rng.randi() % 5], 0.17), 8)
			x += w + 26.0
		indent = clampi(indent + _rng.randi_range(-1, 1), 0, 4)
		y += 58.0

func _table_garden(tb: Rect2) -> void:
	var s := tb.size
	_box(tb.grow(34), Color("5d4630"), 30)
	_box(tb.grow(24), Color("a07a4e"), 24)
	draw_rect(tb, Color("6aa544"))
	for x in range(0, int(s.x), 400):   # mowing stripes
		draw_rect(Rect2(x, 0, 200, s.y), Color("77b34e"))
	var dark := PackedVector2Array()
	var light := PackedVector2Array()
	for k in 1500:
		var p := Vector2(_rng.randf_range(20, s.x - 20), _rng.randf_range(30, s.y - 14))
		var blade := PackedVector2Array([p, p + Vector2(-7, -20), p, p + Vector2(8, -18)])
		if k % 2 == 0:
			dark.append_array(blade)
		else:
			light.append_array(blade)
	draw_multiline(dark, Color("4d8433"), 5)
	draw_multiline(light, Color("93cb62"), 5)

## Dark bench under a red safelight.
func _table_darkroom(tb: Rect2) -> void:
	var s := tb.size
	_box(tb.grow(24), Color("1c0807"), 16)
	draw_rect(tb, Color("511612"))
	for q: Vector2 in [Vector2(0.3, 0.42), Vector2(0.74, 0.5)]:
		for k in 9:
			_disc(q * s, s.y * (0.44 - k * 0.045), Color(1.0, 0.22, 0.12, 0.028))
	var l := PackedVector2Array()
	for x in range(400, int(s.x), 400):
		l.append_array([Vector2(x, 0), Vector2(x, s.y)])
	for y in range(400, int(s.y), 400):
		l.append_array([Vector2(0, y), Vector2(s.x, y)])
	draw_multiline(l, Color(0.1, 0.0, 0.0, 0.35), 7)
	for k in 40:   # old splashes
		_disc(Vector2(_rng.randf_range(60, s.x - 60), _rng.randf_range(60, s.y - 60)), _rng.randf_range(5, 16), Color(1, 0.5, 0.35, 0.1))
	draw_rect(tb.grow(-10), Color(1, 0.35, 0.2, 0.25), false, 8)

## Printed city map: pale streets between soft blocks, fold lines, grid letters.
func _table_map(tb: Rect2) -> void:
	var s := tb.size
	_box(tb.grow(22), Color("cbbf9f"), 12)
	draw_rect(tb, Color("fbf6e6"))
	var greens := [Color("cfe3b4"), Color("bfdaa2"), Color("dbe8c2")]
	var sands := [Color("eadfc2"), Color("f0e6cd"), Color("e3d6b8"), Color("e9dccb")]
	var y := 30.0
	while y < s.y - 60.0:
		var h := minf(_rng.randf_range(230, 420), s.y - 30.0 - y)
		var x := 30.0
		while x < s.x - 60.0:
			var w := minf(_rng.randf_range(260, 620), s.x - 30.0 - x)
			var park := _rng.randf() < 0.42
			var c: Color = greens[_rng.randi() % 3] if park else sands[_rng.randi() % 4]
			var r := Rect2(x, y, w, h)
			_box(r, c, 22)
			if park and w > 200 and h > 160:   # printed footpath
				draw_dashed_line(r.position + Vector2(26, h * 0.7), r.position + Vector2(w - 26, h * 0.3), Color(1, 1, 1, 0.75), 7, 22)
			elif w > 200 and h > 160:          # printed plots
				var n := int(w / 110.0)
				for k in n:
					for q in 2:
						_box(Rect2(x + 26 + k * (w - 40) / n, y + 24 + q * (h - 40) * 0.5, (w - 40) / n - 16, (h - 40) * 0.5 - 18), c.darkened(0.055), 6)
			x += w + 34.0
		y += h + 34.0
	var folds := maxi(3, roundi(s.x / 1100.0))
	for k in range(1, folds):
		var fx := s.x * k / folds
		draw_rect(Rect2(fx - 16, 0, 16, s.y), Color(0.3, 0.25, 0.1, 0.07))
		draw_rect(Rect2(fx, 0, 10, s.y), Color(1, 1, 1, 0.4))
	draw_rect(Rect2(0, s.y * 0.5 - 14, s.x, 14), Color(0.3, 0.25, 0.1, 0.07))
	draw_rect(Rect2(0, s.y * 0.5, s.x, 10), Color(1, 1, 1, 0.4))
	draw_rect(tb.grow(-12), Color("a58f63"), false, 6)

# ---------------------------------------------------------------- real map data
func _map_prep() -> void:
	_water = _clip(_union(_map.water))
	_green = _clip(_map.green)

func _t(k: String) -> Color:
	return Color(_tint[k])

func _corners(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])

func _bounds(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	return r

## Fill that quietly skips polygons that cannot be triangulated.
func _fill(p: PackedVector2Array, c: Color) -> void:
	if p.size() >= 3 and not Geometry2D.triangulate_polygon(p).is_empty():
		draw_colored_polygon(p, c)

func _clip(polys: Array) -> Array:
	var out := []
	var box := _corners(track.table)
	for p: PackedVector2Array in polys:
		for q: PackedVector2Array in Geometry2D.intersect_polygons(p, box):
			if q.size() >= 3 and not Geometry2D.is_polygon_clockwise(q) and not Geometry2D.triangulate_polygon(q).is_empty():
				out.append(q)
	return out

## Join touching areas, so that no shoreline runs across the middle of a river.
func _union(polys: Array) -> Array:
	var out := []
	for p: PackedVector2Array in polys:
		var cur := p
		var i := 0
		while i < out.size():
			if _bounds(cur).grow(2.0).intersects(_bounds(out[i])):
				var r := Geometry2D.merge_polygons(out[i], cur)
				if r.size() == 1:
					cur = r[0]
					out.remove_at(i)
					i = 0
					continue
			i += 1
		out.append(cur)
	return out

func _inside(polys: Array, p: Vector2) -> bool:
	for q: PackedVector2Array in polys:
		if Geometry2D.is_point_in_polygon(p, q):
			return true
	return false

## Jittered grid of points inside the areas, step px apart.
func _dots(polys: Array, step: float, limit: int, edge: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for poly: PackedVector2Array in polys:
		for q: PackedVector2Array in Geometry2D.offset_polygon(poly, -edge):
			var b := _bounds(q)
			var y := b.position.y + step * 0.5
			while y < b.end.y:
				var x := b.position.x + step * 0.5
				while x < b.end.x:
					var p := Vector2(x, y) + Vector2(_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.35, 0.35)) * step
					if Geometry2D.is_point_in_polygon(p, q):
						out.append(p)
					x += step
				y += step
	while out.size() > limit:   # thin out evenly
		var half := PackedVector2Array()
		for i in range(0, out.size(), 2):
			half.append(out[i])
		out = half
	return out

func _draw_green(c: Color, tree: Color, step: float, limit: int) -> void:
	for p: PackedVector2Array in _green:
		_fill(p, c.darkened(0.07))
		for q: PackedVector2Array in Geometry2D.offset_polygon(p, -12.0, Geometry2D.JOIN_ROUND):
			_fill(q, c)
	if preload("res://games/nature.gd").wanted(track): return   # real tree sprites instead of dots
	for p in _dots(_green, step, limit, 30.0):
		if _inside(_water, p):
			continue
		var r := _rng.randf_range(15, 25)
		draw_circle(p + Vector2(4, 6), r, Color(0, 0, 0, 0.08))
		draw_circle(p, r, tree)
		draw_circle(p + Vector2(-r, -r) * 0.25, r * 0.55, tree.lightened(0.16))

func _draw_water(c: Color) -> void:
	for p: PackedVector2Array in _water:
		_fill(p, c.darkened(0.24))
	for p: PackedVector2Array in _water:
		for q: PackedVector2Array in Geometry2D.offset_polygon(p, -11.0, Geometry2D.JOIN_ROUND):
			_fill(q, c)
		for q: PackedVector2Array in Geometry2D.offset_polygon(p, -55.0, Geometry2D.JOIN_ROUND):
			_fill(q, c.lightened(0.1))
	var waves := PackedVector2Array()
	for p in _dots(_water, 170.0, 500, 45.0):
		var last := p + Vector2(-33, 0)
		for k in range(1, 9):
			var q := p + Vector2(-33 + k * 8.25, -9.0 * absf(sin(k * PI / 4.0)))
			waves.append_array([last, q])
			last = q
	if not waves.is_empty():
		draw_multiline(waves, Color(1, 1, 1, 0.6), 5)

func _streets(fill: Color, casing: Color, w: float) -> void:
	var box := _corners((track.table as Rect2))
	var lines := []
	for l: PackedVector2Array in _map.streets:
		lines.append_array(Geometry2D.intersect_polyline_with_polygon(l, box))
	# One draw call for all: every piece is made a little longer, just enough to close the bends.
	var segs := PackedVector2Array()
	for l: PackedVector2Array in lines:
		for i in l.size() - 1:
			var d := (l[i + 1] - l[i]).normalized()
			var before := absf(d.angle_to(l[i] - l[i - 1])) if i > 0 else PI * 0.5
			var after := absf(d.angle_to(l[i + 2] - l[i + 1])) if i + 2 < l.size() else PI * 0.5
			segs.append(l[i] - d * w * 0.5 * minf(1.0, tan(minf(before, PI * 0.5) * 0.5)))
			segs.append(l[i + 1] + d * w * 0.5 * minf(1.0, tan(minf(after, PI * 0.5) * 0.5)))
	if not segs.is_empty():
		draw_multiline(segs, casing, w + 8.0)
		draw_multiline(segs, fill, w)

## Printed building footprints along both sides of the real streets.
func _footprints() -> void:
	const CELL := 16.0
	var tb: Rect2 = track.table
	var gw := int(tb.size.x / CELL) + 1
	var gh := int(tb.size.y / CELL) + 1
	var used := PackedByteArray()
	used.resize(gw * gh)
	var full: Array[Vector3] = []   # x, y, half size of squares to keep empty
	for i in range(0, _pts.size(), 3):
		full.append(Vector3(_pts[i].x, _pts[i].y, _w * 0.5 + 14.0))
	for l: PackedVector2Array in _map.streets:
		for i in l.size() - 1:
			var steps := int(l[i].distance_to(l[i + 1]) / 10.0) + 1
			for k in steps + 1:
				var q := l[i].lerp(l[i + 1], k / float(steps))
				if tb.has_point(q):
					used[int(q.y / CELL) * gw + int(q.x / CELL)] = 1
	for o: Dictionary in track.get("keep", []):
		for k in 9:
			var q := (o.a as Vector2).lerp(o.b, k / 8.0)
			full.append(Vector3(q.x, q.y, 18.0))
	for o: Dictionary in track.obstacles:
		full.append(Vector3((o.a.x + o.b.x) * 0.5, (o.a.y + o.b.y) * 0.5, o.r))
	for f in full:
		for y in range(maxi(0, int((f.y - f.z) / CELL)), mini(gh - 1, int((f.y + f.z) / CELL)) + 1):
			for x in range(maxi(0, int((f.x - f.z) / CELL)), mini(gw - 1, int((f.x + f.z) / CELL)) + 1):
				if Vector2((x + 0.5) * CELL - f.x, (y + 0.5) * CELL - f.y).length_squared() < f.z * f.z:
					used[y * gw + x] = 1
	var pale := PackedVector2Array()
	var strong := PackedVector2Array()
	var inner := tb.grow(-34.0)
	var made := 0
	var race := PackedVector2Array()   # the race road gets houses too
	for i in range(0, _pts.size() + 6, 6):
		race.append(_pts[i % _pts.size()])
	for l: PackedVector2Array in [race] + _map.streets:
		var first := 46.0 if l != race else _w * 0.5 + 54.0
		for i in l.size() - 1:
			var len := l[i].distance_to(l[i + 1])
			var d := (l[i + 1] - l[i]) / maxf(len, 0.01)
			for side: float in [-1.0, 1.0]:
				var nrm := d.orthogonal() * side
				for row in 4:   # front houses, then more rows behind
					var x := 4.0
					while x < len and made < 5000:
						var bl := _rng.randf_range(34, 86)
						if x + bl > len + 14.0:
							if x > 5.0 or len < 40.0:
								break
							bl = len - 8.0
						var a := l[i] + d * x + nrm * (first + row * 54.0)
						var b := a + d * bl
						x += bl + 13.0
						if not (inner.has_point(a) and inner.has_point(b)):
							continue
						var ok := true
						var cells := PackedInt32Array()
						for u in 4:
							for v: float in [-20.0, 0.0, 20.0]:
								var q := a.lerp(b, u / 3.0) + nrm * v
								var c := int(q.y / CELL) * gw + int(q.x / CELL)
								ok = ok and used[c] == 0
								cells.append(c)
							if not ok:
								break
						if not ok or _inside(_green, (a + b) * 0.5):
							continue
						for q: Vector2 in [a - nrm * 24.0, a + nrm * 24.0, b - nrm * 24.0, b + nrm * 24.0]:
							ok = ok and not _inside(_water, q)
						if not ok:
							continue
						for c in cells:
							used[c] = 1
						made += 1
						if _rng.randf() < 0.65: pale.append_array([a, b])
						else: strong.append_array([a, b])
	for k in 2:
		var s := pale if k == 0 else strong
		if s.is_empty():
			continue
		var c := _t("block" if k == 0 else "block2")
		var off := Transform2D(0.0, Vector2(3, 5))
		draw_multiline(off * s, c.darkened(0.2), 40)
		draw_multiline(s, c, 40)

func _street_names() -> void:
	var f := ThemeDB.fallback_font
	for l: Dictionary in _map.labels:
		draw_set_transform(l.pos, l.angle)
		var at := Vector2(-Tracks.text_width(l.text, Tracks.LABEL_SIZE) * 0.5, Tracks.LABEL_SIZE * 0.36)
		draw_string_outline(f, at, l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Tracks.LABEL_SIZE, 11, Color(1, 1, 1, 0.95))
		draw_string(f, at, l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Tracks.LABEL_SIZE, Color("3d434d"))
	draw_set_transform(Vector2.ZERO)

func _frame(tb: Rect2, c: Color) -> void:   # also hides line ends at the edge
	draw_rect(tb.grow(9), c, false, 26)
	draw_rect(tb.grow(-7), c.lightened(0.45), false, 5)

func _table_city(tb: Rect2) -> void:
	draw_rect(tb, _t("ground"))
	_draw_green(_t("green"), _t("green").darkened(0.2), 150.0, 260)
	_draw_water(_t("water"))
	_footprints()
	_streets(_t("street"), _t("casing"), 20.0)
	_frame(tb, _t("rim"))

func _table_circuit(tb: Rect2) -> void:
	draw_rect(tb, Color("6fae4c"))
	var box := _corners(tb)
	var x := tb.position.x - tb.size.y * 0.5
	while x < tb.end.x:   # diagonal mown stripes
		var lean := tb.size.y * 0.5
		for q: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array([Vector2(x + lean, tb.position.y), Vector2(x + lean + 170, tb.position.y), Vector2(x + 170, tb.end.y), Vector2(x, tb.end.y)]), box):
			_fill(q, Color("7dbb57"))
		x += 340.0
	_draw_green(Color("4f8d41"), Color("3b7436"), 120.0, 420)
	_draw_water(Color("62b2dc"))
	_streets(Color("c9ccc6"), Color("8fa07f"), 18.0)
	_gravel()
	_frame(tb, Color("e9e9e4"))

## Gravel traps on the outside of the tighter bends.
func _gravel() -> void:
	var m := _pts.size()
	var box := _corners((track.table as Rect2))
	for b: Dictionary in Tracks.bends(_pts, 520.0, 8):
		var near := PackedVector2Array()
		var far := PackedVector2Array()
		var n: int = b.to - b.from + 8
		for k in n + 1:
			var i: int = b.from - 4 + k
			var p := _pts[posmod(i, m)]
			var o := _nrm(i) * float(b.side)
			near.append(p + o * (_w * 0.5 - 10.0))
			far.append(p + o * (_w * 0.5 + 10.0 + 150.0 * pow(sin(PI * k / n), 0.6)))
		far.reverse()
		near.append_array(far)
		for q: PackedVector2Array in Geometry2D.intersect_polygons(near, box):
			_fill(q, Color("b89f6c"))
			for u: PackedVector2Array in Geometry2D.offset_polygon(q, -9.0, Geometry2D.JOIN_ROUND):
				_fill(u, Color("dcc794"))
			var pebbles := PackedVector2Array()
			for s in _dots([q], 26.0, 500, 14.0):
				pebbles.append_array([s, s + Vector2(6, 2)])
			if not pebbles.is_empty():
				draw_multiline(pebbles, Color("b79c66"), 6)

func _kerb_bends() -> void:
	var m := _pts.size()
	for b: Dictionary in Tracks.bends(_pts, 700.0):
		for side: float in [-1.0, 1.0]:
			var line := PackedVector2Array()
			for i in range(b.from - 3, b.to + 4):
				line.append(_pts[posmod(i, m)] + _nrm(i) * side * (_w * 0.5 + 6.0))
			draw_polyline(line, Color("7f8a72"), 32)
			draw_polyline(line, Color("ffffff"), 26)
			for k in range(0, line.size() - 1, 4):
				draw_polyline(line.slice(k, k + 3), Color("dc2f2b"), 26)

## Stretches of road above water, as [first, last] sample (last may pass the end).
func _spans() -> Array:
	var m := _pts.size()
	var wet := []
	for p in _pts:
		wet.append(_inside(_water, p))
	var first := wet.find(false)
	var out := []
	if first < 0:
		return out
	var i := first
	while i < first + m:
		if wet[i % m]:
			var j := i
			while j + 1 < first + m and (wet[(j + 1) % m] or wet[(j + 2) % m] or wet[(j + 3) % m]):
				j += 1
			if not out.is_empty() and i - int(out[-1][1]) < 8:
				out[-1][1] = j + 2
			elif j - i >= 2:
				out.append([i - 2, j + 2])
			i = j
		i += 1
	return out

func _strip(span: Array, off: float, shift := Vector2.ZERO) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(span[0], span[1] + 1):
		out.append(_pts[posmod(i, _pts.size())] + _nrm(i) * off + shift)
	return out

func _bridge_shadows() -> void:
	for s: Array in _spans():
		for i in range(s[0], s[1]):   # short pieces, so that sharp bends cannot break the outline
			if i % 6 != posmod(s[0], 6) and i != s[0]:
				continue
			var part := [i, mini(i + 6, s[1])]
			var p := _strip(part, _w * 0.5 + 34.0, Vector2(26, 46))
			var back := _strip(part, -_w * 0.5 - 34.0, Vector2(26, 46))
			back.reverse()
			p.append_array(back)
			for w: PackedVector2Array in _water:
				for q: PackedVector2Array in Geometry2D.intersect_polygons(p, w):
					_fill(q, Color(0.02, 0.1, 0.25, 0.32))

func _bridges() -> void:
	var steel: bool = _tint.water == TINTS["WARSZAWA"].water
	var stone := Color("a9b4c2") if steel else Color("cdb898")
	for s: Array in _spans():
		for side: float in [-1.0, 1.0]:
			var e := _strip(s, side * (_w * 0.5 + 17.0))
			draw_polyline(e, stone.darkened(0.45), 38, true)
			draw_polyline(e, stone, 30, true)
			draw_polyline(_strip(s, side * (_w * 0.5 + 4.0)), stone.darkened(0.3), 5, true)
			var rail := _strip(s, side * (_w * 0.5 + 24.0))
			draw_polyline(_strip(s, side * (_w * 0.5 + 24.0), Vector2(3, 5)), Color(0, 0, 0, 0.25), 8)
			draw_polyline(rail, Color("3e6ea8") if steel else stone.lightened(0.45), 8, true)
			for k in range(0, rail.size(), 3):
				_disc(rail[k], 10, stone.darkened(0.5))
				_disc(rail[k], 7, Color("eaf1f8") if steel else Color("fff3da"))
			for k: int in [0, rail.size() - 1]:   # corner pillars
				draw_set_transform(e[k], (e[mini(k + 1, e.size() - 1)] - e[maxi(k - 1, 0)]).angle())
				_box(Rect2(-24, -24, 48, 48), stone.darkened(0.5), 6)
				_box(Rect2(-19, -19, 38, 38), stone.lightened(0.2), 5)
				_disc(Vector2.ZERO, 10, stone.darkened(0.25))
				draw_set_transform(Vector2.ZERO)

func _landmark(ci: CanvasItem, o: Dictionary) -> void:
	if ResourceLoader.exists(LANDMARKS):
		load(LANDMARKS).draw(ci, o.poi, o.a, o.r, int(o.a.x * 3.0 + o.a.y * 7.0))
	else:
		ci.draw_circle(o.a + Vector2(8, 12), o.r, Color(0, 0, 0, 0.25))
		ci.draw_circle(o.a, o.r, Color("6b7280"))
		ci.draw_circle(o.a, o.r - 9.0, Color("cfd6e0"))

func _ribbon(ci: CanvasItem, o: Dictionary) -> void:
	if not o.has("tag"):
		return
	var c: Vector2 = o.tag
	var w: float = o.tag_w
	var col := _t("ribbon")
	for side: float in [-1.0, 1.0]:   # tails
		var x := c.x + side * (w * 0.5 - 10.0)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(x, c.y - 14), Vector2(x + side * 26, c.y - 14), Vector2(x + side * 16, c.y + 6), Vector2(x + side * 26, c.y + 26), Vector2(x, c.y + 26)]), col.darkened(0.35))
	ci.draw_rect(Rect2(c.x - w * 0.5 + 3, c.y - 17, w, 44), Color(0, 0, 0, 0.22))
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(6)
	ci.draw_style_box(sb, Rect2(c.x - w * 0.5, c.y - 22, w, 44))
	Minigame.text(ci, c, o.name, Tracks.TAG_SIZE, Color.WHITE, col.darkened(0.3))

# ---------------------------------------------------------------- road
func _loop(off := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var m := _pts.size()
	for i in m + 2:
		out.append(_pts[i % m] + (_nrm(i) * off if off != 0.0 else Vector2.ZERO))
	return out

func _nrm(i: int) -> Vector2:
	var m := _pts.size()
	return (_pts[posmod(i + 1, m)] - _pts[posmod(i - 1, m)]).normalized().orthogonal()

func _road() -> void:
	var m := _pts.size()
	var mid := _loop()
	var sh := PackedVector2Array()
	for i in m + 1:   # no overlap, or the see-through shadow doubles up
		sh.append(mid[i] + Vector2(8, 12))
	draw_polyline(sh, Color(0, 0, 0, 0.13), _w + 62)
	draw_polyline(sh, Color(0, 0, 0, 0.16), _w + 40)
	if not _map.is_empty():
		_bridge_shadows()
	if _map.get("style") == "circuit":
		draw_polyline(mid, Color("f4f4ee"), _w + 8, true)
	else:
		draw_polyline(mid, _c("edge"), _w + (56 if track.theme == "darkroom" else 32), true)
	draw_polyline(mid, _c("road"), _w, true)
	if track.theme == "map":   # solid white edge lines
		for side: float in [-1.0, 1.0]:
			draw_polyline(_loop(side * (_w * 0.5 - 9.0)), _c("edge2"), 9, true)
		if _map.get("style") == "circuit":
			_kerb_bends()
		if not _map.is_empty():
			_bridges()
	else:
		draw_polyline(mid, _c("road2"), _w - 70)
		match String(track.theme):
			"garden": _kerb_stones()
			"darkroom": _kerb_film()
			_: _kerb()
	_road_marks()

func _kerb() -> void:
	var m := _pts.size()
	# Striped kerb: every other 40 px of the edge, both sides.
	var kerb := PackedVector2Array()
	for side: float in [-1.0, 1.0]:
		var e := _loop(side * (_w * 0.5 + 8.0))
		for i in range(0, m - 1, 4):
			for k in 2:
				var ext := (e[i + k + 1] - e[i + k]).normalized() * 1.5
				kerb.append_array([e[i + k] - ext, e[i + k + 1] + ext])
	draw_multiline(kerb, _c("edge2"), 16)

func _kerb_stones() -> void:
	var m := _pts.size()
	for side: float in [-1.0, 1.0]:
		for i in range(0, m - 1, 2):
			var p := _pts[i] + _nrm(i) * side * (_w * 0.5 + 9.0)
			var c := _c("edge2").darkened(_rng.randf_range(0.0, 0.28))
			draw_set_transform(p, (_pts[(i + 1) % m] - _pts[i]).angle())
			_box(Rect2(-17, -12, 34, 25), c.darkened(0.35), 10)
			_box(Rect2(-17, -12, 32, 20), c, 9)
	draw_set_transform(Vector2.ZERO)

## Film strip on both sides: black, with light sprocket holes and frame lines.
func _kerb_film() -> void:
	var m := _pts.size()
	for side: float in [-1.0, 1.0]:
		draw_set_transform(Vector2.ZERO)
		draw_polyline(_loop(side * (_w * 0.5 + 1.0)), _c("edge2"), 5, true)
		for i in range(0, m - 1, 2):
			draw_set_transform(_pts[i] + _nrm(i) * side * (_w * 0.5 + 15.0), (_pts[(i + 1) % m] - _pts[i]).angle())
			_box(Rect2(-9, -7, 18, 14), _c("edge2"), 4)
	draw_set_transform(Vector2.ZERO)

func _road_marks() -> void:
	var m := _pts.size()
	# Speckle, so that speed can be felt.
	var specks := PackedVector2Array()
	for i in range(0, m, 2):
		for k in 2:
			var p := _pts[i] + _nrm(i) * _rng.randf_range(-_w * 0.45, _w * 0.45)
			var d := (_pts[(i + 1) % m] - _pts[i]).normalized() * _rng.randf_range(4, 9)
			specks.append_array([p - d, p + d])
	var dark := String(track.theme) == "christmas"
	draw_multiline(specks, Color(0.45, 0.6, 0.8, 0.35) if dark else Color(1, 1, 1, 0.1), 6)
	var dash := PackedVector2Array()
	for i in range(6, m - 5, 6):
		for k in 3:
			dash.append_array([_pts[i + k], _pts[i + k + 1]])
	draw_multiline(dash, Color(_c("dash"), 0.75), 9)
	_arrows()
	_start()

func _arrows() -> void:
	var m := _pts.size()
	for i in range(24, m - 24, 36):
		var clash := false
		for it: int in track.items:
			clash = clash or absi(it - i) < 7
		for p: Dictionary in track.puddles:
			clash = clash or _pts[i].distance_to(p.pos) < 170.0
		if clash:
			continue
		draw_set_transform(_pts[i], (_pts[(i + 1) % m] - _pts[i - 1]).angle())
		for k in 2:
			var x := k * 44.0 - 30.0
			var ch := PackedVector2Array([Vector2(x - 20, -46), Vector2(x + 4, -46), Vector2(x + 34, 0), Vector2(x + 4, 46), Vector2(x - 20, 46), Vector2(x + 10, 0)])
			_poly(ch, _c("dash"))
	draw_set_transform(Vector2.ZERO)

func _start() -> void:
	draw_set_transform(_pts[0], (_pts[1] - _pts[_pts.size() - 1]).angle())
	var cell := _w / 10.0
	draw_rect(Rect2(-cell * 1.5 - 5, -_w / 2, cell * 3 + 10, _w), Color("16161c"))
	for x in 3:
		for y in 10:
			if (x + y) % 2 == 0:
				draw_rect(Rect2((x - 1.5) * cell, -_w / 2 + y * cell, cell, cell), Color.WHITE)
	draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- puddles
func _puddle(p: Dictionary) -> void:
	var c: Vector2 = p.pos
	var r: float = p.r
	var ph := c.x * 0.013
	var slip: bool = p.kind == "slip"
	var base: Color
	var rim: Color
	match String(track.theme):
		"breakfast":
			base = Color("fbfdff") if slip else Color("c22a4c")
			rim = Color("b9d2ea") if slip else Color("7d1230")
		"workshop":
			base = Color("0c0d14") if slip else Color("c98a1e")
			rim = Color("6a7390") if slip else Color("7a4e0c")
		"desk":
			base = Color("7a4726") if slip else Color("f58fc0")
			rim = Color("d9b48a") if slip else Color("b54a82")
		"darkroom":
			base = Color("b9632f") if slip else Color("efe6e0")
			rim = Color("f0a868") if slip else Color("9a8f8c")
		"bath":
			base = Color("8fdcf7") if slip else Color("f6fffd")
			rim = Color("2f8fc4") if slip else Color("4f9f98")
		"pool":
			base = Color("a8541f") if slip else Color("5aa6ea")
			rim = Color("f0b070") if slip else Color("1f5a9c")
		"map", "garden":
			base = Color("63b9ee") if slip else Color("7a4f2a")
			rim = Color("2f7fc0") if slip else Color("4b2e16")
		_:
			base = Color("86d0f5") if slip else Color("eb9a14")
			rim = Color("3c8fc9") if slip else Color("a35d05")
	_poly(_blob(c, r * 1.07, 0.045, 3, ph), rim)
	_poly(_blob(c, r * 0.97, 0.045, 3, ph), base)
	if track.theme == "workshop" and slip:   # petrol rainbow
		for k in 4:
			var col: Color = [Color("d04fc0"), Color("4f7be0"), Color("3fc9a0"), Color("e0c04f")][k]
			_poly(_blob(c + Vector2(-4, 3), r * (0.72 - k * 0.16), 0.08, 3, ph + k * 0.4, 32), Color(col, 0.42))
	elif track.theme == "christmas" and slip:  # skate scratches
		draw_multiline(PackedVector2Array([c + Vector2(-30, -8), c + Vector2(18, -26), c + Vector2(-22, 22), c + Vector2(30, 4), c + Vector2(-6, 30), c + Vector2(22, 20)]), Color(1, 1, 1, 0.9), 5)
	elif track.theme == "darkroom" and not slip:   # fixer crystals
		for k in 11:
			var q := c + Vector2.from_angle(ph + k * 2.4) * r * (0.1 + 0.075 * k)
			_poly(_ngon(q + Vector2(2, 3), 13, 4 + k % 2, k), rim)
			_poly(_ngon(q, 11, 4 + k % 2, k), Color("ffffff") if k % 3 else Color("cfe0ee"))
		return
	elif track.theme == "desk" and not slip:   # chewed gum: folds and strings
		for k in 3:
			draw_arc(c + Vector2.from_angle(ph + k * 2.1) * r * 0.3, r * 0.3, k * 2.0, k * 2.0 + 2.6, 10, rim, 6)
	elif track.theme == "bath":
		if slip:   # soapy water
			for k in 9:
				var q := c + Vector2.from_angle(ph + k * 2.4) * r * (0.3 + 0.075 * k)
				_disc(q, 13 - k * 0.7, Color("ffffff"))
				draw_arc(q, 10 - k * 0.6, 0.2, 2.0, 6, Color("8fc8e0"), 2.5)
		else:      # toothpaste with a stripe
			var sw := PackedVector2Array()
			for k in 40:
				sw.append(c + Vector2.from_angle(ph + k * 0.33) * r * (0.08 + 0.019 * k))
			draw_polyline(sw, Color("9fe0d6"), 15)
			draw_polyline(sw, Color("f0587c"), 6)
	elif track.theme == "pool":
		if slip:   # spilled cola with ice cubes
			for k in 3:
				draw_set_transform(c + Vector2.from_angle(ph + k * 2.1) * r * 0.42, ph + k * 1.3)
				_box(Rect2(-13, -13, 26, 26), Color(0.8, 0.94, 1.0, 0.75), 6)
				draw_line(Vector2(-7, -7), Vector2(5, -7), Color.WHITE, 4.0)
			draw_set_transform(Vector2.ZERO)
		else:      # a heap of crushed chalk
			for k in 12:
				var q := c + Vector2.from_angle(ph + k * 2.4) * r * (0.12 + 0.068 * k)
				draw_set_transform(q, k * 1.1)
				_box(Rect2(-9, -8, 20, 19), rim, 4)
				_box(Rect2(-9, -9, 18, 17), Color("8cc8fa") if k % 2 else Color("3f8fdc"), 4)
			draw_set_transform(Vector2.ZERO)
			return
	elif not slip:
		for k in 6:   # pips / lumps
			_disc(c + Vector2.from_angle(ph + k * 2.4) * r * (0.2 + 0.1 * k), 5, rim)
	draw_arc(c, r * 0.72, PI * 1.05, PI * 1.45, 10, Color(1, 1, 1, 0.8) if not (track.theme == "breakfast" and slip) else Color("b9d2ea"), 8)

# ---------------------------------------------------------------- obstacles
func _shadow(o: Dictionary) -> void:
	var r: float = o.r
	var h := clampf(r * 0.22, 7.0, 22.0)
	var d := Vector2(h * 0.7, h)
	for k in 3:
		_capsule(o.a + d, o.b + d, r + 7.0 - k * 5.0, Color(0, 0, 0, 0.13))

func _obstacle(o: Dictionary) -> void:
	var a: Vector2 = o.a
	var b: Vector2 = o.b
	var c := (a + b) * 0.5
	var seed_v := int(c.x * 3.0 + c.y * 7.0)
	var rot := (b - a).angle() if a != b else fmod(seed_v * 0.37, TAU)
	_xf = Transform2D(rot, c)
	if not has_method("_o_" + String(o.kind)):
		draw_set_transform(Vector2.ZERO)
		Props.draw(self, o.kind, a, b, o.r, seed_v)
		return
	draw_set_transform(c, rot)
	call("_o_" + String(o.kind), float(o.r), a.distance_to(b) * 0.5, seed_v)

func _pick(arr: Array, v: int) -> Color:
	return Color(arr[posmod(v, arr.size())])

# ---- breakfast
func _o_plate(r: float, _h: float, v: int) -> void:
	_disc(Vector2.ZERO, r, Color("cfdbe8"))
	_disc(Vector2(-3, -3), r - 4, Color("ffffff"))
	_ring(Vector2.ZERO, r - 20, 9, _pick(["e8505b", "3f7fd0", "f0a030"], v))
	_disc(Vector2.ZERO, r * 0.7, Color("dfe8f2"))
	_disc(Vector2(3, 4), r * 0.68, Color("f8fbff"))
	match posmod(v, 3):
		0:   # fried eggs and bacon
			for k in 2:
				var p := Vector2(-r * 0.22 + k * r * 0.4, -r * 0.2 + k * r * 0.12)
				_poly(_blob(p + Vector2(3, 5), r * 0.29, 0.09, 5, k * 2.0), Color(0, 0, 0, 0.15))
				_poly(_blob(p, r * 0.28, 0.09, 5, k * 2.0), Color("ffffff"))
				_disc(p, r * 0.12, Color("ffb51f"))
				_disc(p + Vector2(-5, -6), r * 0.035, Color("ffe9a8"))
			for k in 2:
				var w := PackedVector2Array()
				for i in 13:
					w.append(Vector2(-r * 0.45 + i * r * 0.075, r * (0.28 + k * 0.17) + sin(i * 1.3) * 7))
				draw_polyline(w, Color("a8322b"), 26)
				draw_polyline(w, Color("f3b09a"), 8)
		1:   # pancakes
			for k in 3:
				_disc(Vector2(k * 5 - 5, 8 - k * 7), r * 0.5, Color("b8702c"))
				_disc(Vector2(k * 5 - 6, 5 - k * 7), r * 0.48, Color("e8a85a"))
			_poly(_blob(Vector2(4, -8), r * 0.33, 0.14, 5, 1.0), Color("a5490f"))
			_box(Rect2(-22, -34, 50, 44), Color("ffe680"), 7)
			_box(Rect2(-22, -34, 50, 34), Color("fff3b0"), 7)
		_:   # croissant
			for k in 7:
				var t := -1.25 + k * 0.417
				var p := Vector2(sin(t) * r * 0.42, -cos(t) * r * 0.42 + r * 0.18)
				_disc(p, r * (0.24 - absf(k - 3) * 0.035), Color("a85f1c"))
				_disc(p + Vector2(-3, -4), r * (0.21 - absf(k - 3) * 0.035), Color("e39a3f") if k % 2 == 0 else Color("d4872f"))

func _o_mug(r: float, _h: float, v: int) -> void:
	var col := _pick(["7a4fc4", "e86a3a", "2aa7a0", "e0568f"], v)
	draw_arc(Vector2(r * 0.95, 0), r * 0.34, -PI * 0.62, PI * 0.62, 16, col.darkened(0.25), 22)
	_disc(Vector2.ZERO, r, col.darkened(0.3))
	_disc(Vector2(-3, -3), r * 0.95, col)
	_disc(Vector2.ZERO, r * 0.8, col.darkened(0.45))
	_disc(Vector2(3, 4), r * 0.75, Color("5b3118"))
	_disc(Vector2(3, 4), r * 0.62, Color("7a4726"))
	draw_arc(Vector2(3, 4), r * 0.4, 0.3, 2.2, 14, Color("c99a6b"), 8)
	draw_arc(Vector2(3, 4), r * 0.24, 3.0, 5.0, 12, Color("c99a6b"), 7)
	draw_arc(Vector2.ZERO, r * 0.88, PI, PI * 1.5, 14, Color(1, 1, 1, 0.6), 7)

func _o_jam(r: float, _h: float, v: int) -> void:
	var col := _pick(["d02848", "7a3fb0", "f08a1c"], v)
	_disc(Vector2.ZERO, r, col.darkened(0.35))
	_poly(_gear(r * 0.96, 24, 5), Color("f4f0e6"))
	_disc(Vector2.ZERO, r * 0.82, col)
	for k in range(-2, 3):
		var y := k * r * 0.3
		var x := sqrt(maxf(0.0, r * r * 0.62 - y * y))
		draw_line(Vector2(-x, y), Vector2(x, y), Color(1, 1, 1, 0.35), r * 0.13)
		draw_line(Vector2(y, -x), Vector2(y, x), Color(1, 1, 1, 0.35), r * 0.13)
	draw_arc(Vector2.ZERO, r * 0.72, PI, PI * 1.4, 12, Color(1, 1, 1, 0.7), 7)

func _o_toast(r: float, _h: float, _v: int) -> void:
	_box(Rect2(-r * 0.82, -r * 0.8, r * 1.64, r * 1.6), Color("a5642a"), int(r * 0.34))
	_box(Rect2(-r * 0.72, -r * 0.7, r * 1.44, r * 1.4), Color("eebf78"), int(r * 0.28))
	_poly(_blob(Vector2(0, 2), r * 0.5, 0.1, 5, 1.0), Color("ffe46b"))
	_box(Rect2(-r * 0.2, -r * 0.25, r * 0.42, r * 0.36), Color("fff6b8"), 5)

func _metal(a: Vector2, b: Vector2, r: float, c := Color("aab4c2")) -> void:
	_capsule(a, b, r, c.darkened(0.35))
	_capsule(a + Vector2(0, -1), b + Vector2(0, -1), r - 3.0, c)
	draw_line(a + Vector2(0, -r * 0.35), b + Vector2(0, -r * 0.35), Color(1, 1, 1, 0.75), maxf(3.0, r * 0.28))

func _o_fork(r: float, h: float, _v: int) -> void:
	_metal(Vector2(-h, 0), Vector2(h * 0.35, 0), r * 0.55)
	_disc(Vector2(-h, 0), r * 0.8, Color("aab4c2"))
	_box(Rect2(h * 0.3, -r, h * 0.38, r * 2), Color("6f7885"), 14)
	_box(Rect2(h * 0.3 + 3, -r + 3, h * 0.38 - 3, r * 2 - 6), Color("c0c9d6"), 12)
	for k in 4:
		var y := -r + 7 + k * (r * 2 - 14) / 3.0
		_metal(Vector2(h * 0.6, y), Vector2(h + r * 0.6, y), 6)

func _o_knife(r: float, h: float, v: int) -> void:
	_box(Rect2(-h * 0.15, -r * 0.8, h * 1.15 + r, r * 1.6), Color("7b8593"), int(r * 0.8))
	_box(Rect2(-h * 0.15, -r * 0.65, h * 1.1 + r, r * 1.2), Color("d5dde8"), int(r * 0.6))
	draw_line(Vector2(0, r * 0.2), Vector2(h, r * 0.2), Color("a3afbd"), 4)
	var c := _pick(["d8434f", "3a6fc0", "3a3f4c"], v)
	_capsule(Vector2(-h, 0), Vector2(-h * 0.2, 0), r, c.darkened(0.35))
	_capsule(Vector2(-h, -2), Vector2(-h * 0.2, -2), r * 0.8, c)
	for k in 3:
		_disc(Vector2(-h * (0.35 + k * 0.25), -1), 5, Color("f0f0f0"))

func _o_spoon(r: float, h: float, _v: int) -> void:
	_metal(Vector2(-h, 0), Vector2(h * 0.6, 0), r * 0.45)
	_disc(Vector2(-h, 0), r * 0.7, Color("aab4c2"))
	draw_set_transform_matrix(_stretched(h * 0.78, 1.55))
	_disc(Vector2.ZERO, r, Color("737d8a"))
	_disc(Vector2.ZERO, r * 0.88, Color("cdd6e2"))
	_disc(Vector2(2, 3), r * 0.68, Color("9aa5b4"))
	draw_arc(Vector2.ZERO, r * 0.6, PI, PI * 1.6, 12, Color(1, 1, 1, 0.9), 5)

## Current obstacle transform, moved along x and stretched in x.
func _stretched(x: float, sx: float) -> Transform2D:
	return _xf * Transform2D(0.0, Vector2(sx, 1), 0.0, Vector2(x, 0))

func _o_egg(r: float, _h: float, v: int) -> void:
	var c := _pick(["4fb0c8", "f2b632", "ee7f9a"], v)
	_disc(Vector2.ZERO, r, c.darkened(0.3))
	_disc(Vector2(-2, -2), r * 0.93, c)
	_disc(Vector2.ZERO, r * 0.74, Color("d9a774"))
	_disc(Vector2(-3, -4), r * 0.66, Color("f6d3a8"))
	_disc(Vector2(-r * 0.22, -r * 0.26), r * 0.17, Color("fff3e2"))

func _o_sugar(r: float, _h: float, _v: int) -> void:
	_box(Rect2(-r * 0.84, -r * 0.84, r * 1.68, r * 1.68), Color("a9b7c8"), 6)
	_box(Rect2(-r * 0.84, -r * 0.84, r * 1.5, r * 1.5), Color("ffffff"), 6)
	for q: Vector2 in [Vector2(-0.4, -0.3), Vector2(0.2, 0.1), Vector2(-0.2, 0.4), Vector2(0.3, -0.5)]:
		_disc(q * r, 3, Color("cdd8e6"))

func _o_cereal(r: float, _h: float, v: int) -> void:
	var c := _pick(["e8a33c", "f07f3c", "d98ac8", "8cc65a", "e8a33c"], v)
	_disc(Vector2.ZERO, r, c.darkened(0.35))
	_ring(Vector2(-1, -1), r * 0.65, r * 0.55, c)
	_disc(Vector2.ZERO, r * 0.36, Color("5d4630"))
	draw_arc(Vector2.ZERO, r * 0.7, PI, PI * 1.6, 10, Color(1, 1, 1, 0.55), 5)

# ---- workshop
func _o_tape(r: float, _h: float, v: int) -> void:
	var c := _pick(["d8dde4", "e85a3a", "3a70c8"], v)
	_disc(Vector2.ZERO, r, c.darkened(0.4))
	_disc(Vector2(-2, -2), r * 0.96, c)
	for k in 3:
		_ring(Vector2.ZERO, r * (0.88 - k * 0.1), 3, c.darkened(0.18))
	_disc(Vector2.ZERO, r * 0.58, Color("8a6238"))
	_disc(Vector2.ZERO, r * 0.5, Color("6b4526"))
	_disc(Vector2(4, 6), r * 0.45, Color("b98550"))

func _o_gear(r: float, _h: float, v: int) -> void:
	var c := _pick(["9aa3b0", "c2a04a", "8c95a5"], v)
	var n := 16 + posmod(v, 3) * 2
	_poly(_gear(r, n, r * 0.15), c.darkened(0.4))
	_poly(_gear(r * 0.965, n, r * 0.15), c)
	_ring(Vector2.ZERO, r * 0.7, 6, c.darkened(0.25))
	for k in 5:
		_disc(Vector2.from_angle(TAU * k / 5) * r * 0.48, r * 0.14, c.darkened(0.55))
	_disc(Vector2.ZERO, r * 0.24, c.lightened(0.25))
	_disc(Vector2.ZERO, r * 0.14, Color("2a2c33"))
	draw_arc(Vector2.ZERO, r * 0.77, PI, PI * 1.5, 16, Color(1, 1, 1, 0.5), 7)

func _o_piston(r: float, _h: float, _v: int) -> void:
	_disc(Vector2.ZERO, r, Color("4a4f58"))
	_disc(Vector2.ZERO, r * 0.95, Color("d2d8e0"))
	_ring(Vector2.ZERO, r * 0.86, 4, Color("7d8592"))
	_disc(Vector2.ZERO, r * 0.76, Color("b0b8c3"))
	# valve reliefs, two big + two small, like the real thing
	for q: Vector3 in [Vector3(-0.33, -0.3, 0.3), Vector3(0.33, -0.3, 0.3), Vector3(-0.3, 0.34, 0.24), Vector3(0.3, 0.34, 0.24)]:
		_disc(Vector2(q.x, q.y) * r, q.z * r, Color("868f9c"))
		_disc(Vector2(q.x, q.y) * r + Vector2(3, 4), q.z * r * 0.86, Color("9da6b2"))
	_disc(Vector2(0, -r * 0.68), 6, Color("3a3e46"))
	draw_arc(Vector2.ZERO, r * 0.9, PI, PI * 1.5, 16, Color(1, 1, 1, 0.8), 6)

func _o_wrench(r: float, h: float, v: int) -> void:
	var c := _pick(["b4becb", "a8b2c0", "c3cad4"], v)
	_box(Rect2(-h, -r * 0.45, h * 2, r * 0.9), c.darkened(0.4), 8)
	_box(Rect2(-h, -r * 0.45 + 3, h * 2, r * 0.9 - 7), c, 8)
	_box(Rect2(-h * 0.6, -r * 0.2, h * 1.2, r * 0.36), c.darkened(0.18), 6)
	Minigame.text(self, Vector2(0, 0), str([10, 12, 14, 17, 19][posmod(v, 5)]), int(r * 0.5), Color("e8edf4"), c.darkened(0.55))
	# ring end
	_disc(Vector2(-h, 0), r, c.darkened(0.4))
	_disc(Vector2(-h, -1), r * 0.92, c)
	_poly(_star(Vector2(-h, 0), r * 0.58, r * 0.48, 12), Color("55391f"))
	# open end: jaws around a slot
	draw_arc(Vector2(h, 0), r * 0.72, 0.6, TAU - 0.6, 24, c.darkened(0.4), r * 0.62)
	draw_arc(Vector2(h, 0), r * 0.72, 0.68, TAU - 0.68, 24, c, r * 0.42)

func _o_hammer(r: float, h: float, _v: int) -> void:
	_capsule(Vector2(-h, 0), Vector2(h, 0), r * 0.5, Color("7a4a1f"))
	_capsule(Vector2(-h, -2), Vector2(h, -2), r * 0.38, Color("dba35c"))
	_capsule(Vector2(-h, 0), Vector2(-h * 0.35, 0), r * 0.55, Color("a52a2a"))
	_capsule(Vector2(-h, -2), Vector2(-h * 0.35, -2), r * 0.42, Color("d8433c"))
	_box(Rect2(h - r * 0.55, -r * 1.35, r * 1.2, r * 2.7), Color("3a3e46"), 10)
	_box(Rect2(h - r * 0.45, -r * 1.27, r, r * 2.5), Color("8b94a2"), 8)
	_box(Rect2(h - r * 0.65, r * 0.75, r * 1.4, r * 0.6), Color("aab3c0"), 8)
	_disc(Vector2(h, 0), r * 0.26, Color("dba35c"))

func _o_screwdriver(r: float, h: float, v: int) -> void:
	_metal(Vector2(0, 0), Vector2(h + r * 0.5, 0), r * 0.27)
	_poly(PackedVector2Array([Vector2(h - 4, -r * 0.27), Vector2(h + r * 0.7, -r * 0.45), Vector2(h + r, -r * 0.4), Vector2(h + r, r * 0.4), Vector2(h + r * 0.7, r * 0.45), Vector2(h - 4, r * 0.27)]), Color("7f8896"))
	var c := _pick(["e8402f", "f2a51e", "2b8fd8", "35a85a"], v)
	_capsule(Vector2(-h, 0), Vector2(-r * 0.2, 0), r, c.darkened(0.4))
	_capsule(Vector2(-h, -1), Vector2(-r * 0.2, -1), r * 0.88, c)
	for k in 3:
		var y := (k - 1) * r * 0.5
		draw_line(Vector2(-h * 0.92, y), Vector2(-h * 0.2, y), c.darkened(0.3) if k != 0 else c.lightened(0.45), 6)
	_box(Rect2(-r * 0.2, -r * 0.6, r * 0.9, r * 1.2), Color("23252b"), 5)

func _o_oilcan(r: float, _h: float, _v: int) -> void:
	_disc(Vector2.ZERO, r, Color("7c1d18"))
	_disc(Vector2(-2, -2), r * 0.94, Color("d2382c"))
	_ring(Vector2.ZERO, r * 0.74, 5, Color("8f231c"))
	_box(Rect2(-r * 0.62, -r * 0.24, r * 1.24, r * 0.48), Color("fff2d0"), 8)
	Minigame.text(self, Vector2(0, 0), "OIL", int(r * 0.42), Color("d2382c"), Color("fff2d0"))
	_disc(Vector2(0, -r * 0.56), r * 0.17, Color("23252b"))
	_disc(Vector2(-2, -r * 0.56 - 2), r * 0.11, Color("f2b632"))
	draw_arc(Vector2.ZERO, r * 0.86, PI, PI * 1.5, 14, Color(1, 1, 1, 0.55), 7)

func _o_bearing(r: float, _h: float, _v: int) -> void:
	_disc(Vector2.ZERO, r, Color("575e69"))
	_disc(Vector2(-1, -1), r * 0.94, Color("c5ccd6"))
	_disc(Vector2.ZERO, r * 0.78, Color("3a3e46"))
	for k in 9:
		var p := Vector2.from_angle(TAU * k / 9) * r * 0.62
		_disc(p, r * 0.15, Color("e4e9f0"))
	_disc(Vector2.ZERO, r * 0.46, Color("c5ccd6"))
	_disc(Vector2.ZERO, r * 0.3, Color("6b4526"))

func _o_sparkplug(r: float, h: float, _v: int) -> void:
	_box(Rect2(-h - r, -r * 0.3, r * 0.9, r * 0.6), Color("8b94a2"), 4)
	_box(Rect2(-h - r * 0.4, -r * 0.6, h + r * 0.4, r * 1.2), Color("b9bcc4"), 8)
	_box(Rect2(-h - r * 0.4, -r * 0.5, h + r * 0.4, r * 0.9), Color("ffffff"), 8)
	for k in 3:
		draw_line(Vector2(-h + 6 + k * 14, -r * 0.5), Vector2(-h + 6 + k * 14, r * 0.45), Color("c9ced8"), 4)
	_box(Rect2(-4, -r, r * 1.3, r * 2), Color("5a616d"), 5)
	_box(Rect2(-1, -r + 4, r * 1.1, r * 2 - 8), Color("aab3c0"), 4)
	_box(Rect2(r * 1.2, -r * 0.6, h - r * 0.7, r * 1.2), Color("7d8592"), 3)
	for k in 4:
		draw_line(Vector2(r * 1.3 + k * 9, -r * 0.6), Vector2(r * 1.3 + k * 9 + 3, r * 0.6), Color("d0d6df"), 3)
	draw_polyline(PackedVector2Array([Vector2(h + r * 0.5, -r * 0.5), Vector2(h + r, -r * 0.5), Vector2(h + r, 2)]), Color("5a616d"), 6)

func _o_pencil(r: float, h: float, _v: int) -> void:
	_box(Rect2(-h - r, -r, r * 2.2, r * 2), Color("e8808c"), 6)
	_box(Rect2(-h + r, -r, r, r * 2), Color("aab3c0"), 0)
	draw_rect(Rect2(-h + r * 2, -r, h * 2 - r * 4, r * 2), Color("c23b2e"))
	draw_rect(Rect2(-h + r * 2, -r, h * 2 - r * 4, r * 0.8), Color("e65a48"))
	_poly(PackedVector2Array([Vector2(h - r * 2, -r), Vector2(h + r, 0), Vector2(h - r * 2, r)]), Color("f0cf9a"))
	_poly(PackedVector2Array([Vector2(h, -r * 0.34), Vector2(h + r, 0), Vector2(h, r * 0.34)]), Color("2a2c33"))

func _o_socket(r: float, _h: float, _v: int) -> void:
	_disc(Vector2.ZERO, r, Color("4a505a"))
	_disc(Vector2(-1, -2), r * 0.92, Color("cdd4dd"))
	_disc(Vector2.ZERO, r * 0.72, Color("8b94a2"))
	_poly(_star(Vector2.ZERO, r * 0.62, r * 0.5, 6), Color("22242a"))
	draw_arc(Vector2.ZERO, r * 0.82, PI, PI * 1.6, 12, Color.WHITE, 5)

func _o_bolt(r: float, h: float, _v: int) -> void:
	_box(Rect2(-h * 0.3, -r * 0.55, h * 1.3 + r, r * 1.1), Color("5f6773"), 4)
	for k in 6:
		var x := -h * 0.1 + k * (h * 1.1 + r * 0.8) / 6.0
		draw_line(Vector2(x, -r * 0.55), Vector2(x + 4, r * 0.55), Color("ccd3dc"), 5)
	_box(Rect2(-h - r, -r, r + h * 0.75, r * 2), Color("4a505a"), 5)
	_box(Rect2(-h - r + 3, -r + 3, r + h * 0.75 - 6, r * 2 - 6), Color("b4bcc8"), 4)
	draw_line(Vector2(-h - r + 6, -r * 0.35), Vector2(-h * 0.35, -r * 0.35), Color("e8edf3"), 5)

func _o_nut(r: float, _h: float, v: int) -> void:
	var c := _pick(["b4bcc8", "d9b04c", "a5aebb"], v)
	_poly(_ngon(Vector2.ZERO, r * 1.08, 6), c.darkened(0.45))
	_poly(_ngon(Vector2(-1, -1), r * 0.96, 6), c)
	_disc(Vector2.ZERO, r * 0.72, c.lightened(0.3))
	_disc(Vector2.ZERO, r * 0.5, Color("2a2420"))
	_ring(Vector2.ZERO, r * 0.52, 3, c.darkened(0.3))

# ---- christmas
func _o_cookies(r: float, _h: float, _v: int) -> void:
	_disc(Vector2.ZERO, r, Color("9c1f2c"))
	_disc(Vector2(-3, -3), r - 5, Color("d63a45"))
	_ring(Vector2.ZERO, r - 18, 8, Color("f6d98a"))
	_disc(Vector2.ZERO, r * 0.72, Color("b52a36"))
	for k in 7:
		var p := Vector2.from_angle(TAU * k / 6) * r * 0.45 if k < 6 else Vector2.ZERO
		_disc(p + Vector2(4, 6), r * 0.23, Color(0, 0, 0, 0.25))
		_disc(p, r * 0.23, Color("b4712f"))
		_disc(p + Vector2(-2, -2), r * 0.205, Color("dda055"))
		if k % 2 == 0:
			_poly(_star(p, r * 0.16, r * 0.07, 5, k), Color("fff8ec"))
			_disc(p, r * 0.035, Color("d92b3a"))
		else:
			for q in 5:
				_disc(p + Vector2.from_angle(q * 1.9 + k) * r * 0.11, r * 0.032, Color("4f2a14"))

func _o_gift(r: float, _h: float, v: int) -> void:
	var c := _pick(["7b46b8", "d8b04a", "2a8fa8", "e4e8f0"], v)
	var rib := _pick(["ffd966", "c62a38", "ffffff", "c62a38"], v)
	var s := r * 0.8
	_box(Rect2(-s, -s, s * 2, s * 2), c.darkened(0.35), 8)
	_box(Rect2(-s, -s, s * 2 - 7, s * 2 - 7), c, 8)
	for x in range(-2, 3):
		for y in range(-2, 3):
			if x != 0 and y != 0:
				_disc(Vector2(x, y) * s * 0.37, 6, c.lightened(0.4))
	draw_rect(Rect2(-s, -r * 0.13, s * 2 - 7, r * 0.26), rib)
	draw_rect(Rect2(-r * 0.13, -s, r * 0.26, s * 2 - 7), rib)
	for k in 4:
		var d := Vector2.from_angle(PI / 4 + k * PI / 2)
		_capsule(d * r * 0.12, d * r * 0.36, r * 0.15, rib.darkened(0.3))
		_capsule(d * r * 0.12, d * r * 0.34, r * 0.1, rib)
	_disc(Vector2.ZERO, r * 0.14, rib.darkened(0.15))

func _o_candle(r: float, _h: float, _v: int) -> void:
	_disc(Vector2.ZERO, r * 2.1, Color(1, 0.8, 0.3, 0.07))
	_disc(Vector2.ZERO, r * 1.6, Color(1, 0.8, 0.3, 0.1))
	_disc(Vector2.ZERO, r, Color("b08a2e"))
	_disc(Vector2(-2, -2), r * 0.92, Color("f0cf6a"))
	_disc(Vector2.ZERO, r * 0.72, Color("a81f2d"))
	_disc(Vector2.ZERO, r * 0.64, Color("e0414c"))
	_disc(Vector2.ZERO, r * 0.4, Color("ffb09a"))
	_poly(_blob(Vector2.ZERO, r * 0.24, 0.12, 3, 1.0, 24), Color("ffb51f"))
	_disc(Vector2.ZERO, r * 0.13, Color("fffbe0"))

func _o_gingerbread(r: float, h: float, v: int) -> void:
	var dough := Color("b5692a")
	var rim := Color("7a4116")
	var limbs := [[Vector2(-h * 0.1, 0), Vector2(-h - r * 0.35, -r * 0.58)], [Vector2(-h * 0.1, 0), Vector2(-h - r * 0.35, r * 0.58)], [Vector2(h * 0.2, 0), Vector2(h * 0.05, -r * 0.8)], [Vector2(h * 0.2, 0), Vector2(h * 0.05, r * 0.8)]]
	for pass_i in 2:
		var g := 0.0 if pass_i == 0 else -5.0
		var c := rim if pass_i == 0 else dough
		for l: Array in limbs:
			_capsule(l[0], l[1], r * 0.36 + g, c)
		_capsule(Vector2(-h * 0.35, 0), Vector2(h * 0.25, 0), r * 0.5 + g, c)
		_disc(Vector2(h + r * 0.15, 0), r * 0.72 + g, c)
	var ice := Color("fff8ec")
	for l: Array in limbs:
		var e: Vector2 = l[1]
		var n := (e - (l[0] as Vector2)).normalized().orthogonal() * r * 0.24
		draw_line(e - n, e + n, ice, 6)
	var hd := Vector2(h + r * 0.15, 0)
	_disc(hd + Vector2(r * 0.18, -r * 0.25), 6, ice)
	_disc(hd + Vector2(r * 0.18, r * 0.25), 6, ice)
	draw_arc(hd, r * 0.38, PI * 0.68, PI * 1.32, 10, ice, 6)
	for k in 2:
		_disc(Vector2(h * 0.25 - k * r * 0.45, 0), 8, _pick(["d92b3a", "3fae5a", "f2c230"], v + k))

func _o_bauble(r: float, _h: float, v: int) -> void:
	var c := _pick(["d92b3a", "e2b23a", "3a78d0", "b0409c", "c9d2de"], v)
	_box(Rect2(r * 0.86, -r * 0.2, r * 0.26, r * 0.4), Color("c79a34"), 4)
	draw_arc(Vector2(r * 1.2, 0), r * 0.12, 0, TAU, 14, Color("f0cf6a"), 5)
	_disc(Vector2.ZERO, r, c.darkened(0.45))
	_disc(Vector2(-r * 0.03, -r * 0.03), r * 0.94, c)
	if posmod(v, 2) == 0:
		draw_line(Vector2(0, -r * 0.88), Vector2(0, r * 0.88), c.lightened(0.65), r * 0.16)
		for x: float in [-0.32, 0.32]:
			draw_line(Vector2(x * r, -r * 0.82), Vector2(x * r, r * 0.82), Color("ffe9a8"), r * 0.07)
	else:
		_poly(_star(Vector2.ZERO, r * 0.52, r * 0.2, 6), c.lightened(0.65))
	draw_set_transform(_xf.origin, 0.0)
	_disc(Vector2(-r * 0.38, -r * 0.42), r * 0.2, Color(1, 1, 1, 0.75))
	_disc(Vector2(-r * 0.14, -r * 0.62), r * 0.08, Color(1, 1, 1, 0.75))

func _o_orange(r: float, _h: float, v: int) -> void:
	if posmod(v, 2) == 0:   # sliced
		_disc(Vector2.ZERO, r, Color("d06a08"))
		_disc(Vector2.ZERO, r * 0.92, Color("ffe9c2"))
		for k in 9:
			var a := TAU * k / 9
			var p := PackedVector2Array([Vector2.from_angle(a + TAU / 18) * r * 0.1])
			for q in 5:
				p.append(Vector2.from_angle(a + 0.06 + (TAU / 9 - 0.12) * q / 4.0) * r * 0.82)
			_poly(p, Color("ff9a1f"))
		return
	_disc(Vector2.ZERO, r, Color("b85a05"))
	_disc(Vector2(-2, -3), r * 0.95, Color("f98e1a"))
	_disc(Vector2(-r * 0.2, -r * 0.22), r * 0.6, Color("ffa53a"))
	for k in 10:   # cloves
		_disc(Vector2.from_angle(k * 2.4) * r * (0.25 + 0.055 * k), 4, Color("8a4206"))
	_poly(_star(Vector2.ZERO, r * 0.2, r * 0.08, 5), Color("3f7a35"))

func _o_candycane(r: float, h: float, _v: int) -> void:
	# Straight stick with a hook whose outline stays near the capsule.
	draw_set_transform_matrix(_xf * Transform2D(0.0, Vector2(0, -r * 0.6)))
	var p := PackedVector2Array([Vector2(-h - r * 0.5, 0)])
	var w := r * 0.95
	var x := -h
	while x < h * 0.8:
		p.append(Vector2(x, 0))
		x += 12.0
	for k in 11:
		p.append(Vector2(h * 0.8, r) + Vector2.from_angle(-PI / 2 + PI * k / 10.0) * r)
	p.append(Vector2(h * 0.55, r * 2))
	draw_polyline(p, Color("a9b4c4"), w + 7)
	draw_polyline(p, Color("ffffff"), w)
	var red := PackedVector2Array()
	for i in range(1, p.size() - 1, 3):
		red.append_array([p[i], p[i + 1]])
	draw_multiline(red, Color("dc2a3a"), w)

func _o_cinnamon(r: float, h: float, _v: int) -> void:
	for y: float in [-0.45, 0.45]:
		_capsule(Vector2(-h, y * r), Vector2(h, y * r), r * 0.52, Color("5f2f12"))
		_capsule(Vector2(-h, y * r - 2), Vector2(h, y * r - 2), r * 0.38, Color("a35a28"))
		draw_line(Vector2(-h, y * r - 4), Vector2(h, y * r - 4), Color("c98350"), 4)
	draw_line(Vector2(0, -r), Vector2(0, r), Color("d92b3a"), 14)
	_disc(Vector2(0, 0), 10, Color("ff5a66"))

func _o_star(r: float, _h: float, v: int) -> void:
	_poly(_star(Vector2.ZERO, r * 1.1, r * 0.62, 5), Color("9a5a22"))
	_poly(_star(Vector2.ZERO, r * 0.98, r * 0.55, 5), Color("e0a55a"))
	_poly(_star(Vector2.ZERO, r * 0.78, r * 0.43, 5), _pick(["fff8ec", "f7b6c0", "bfe3f2"], v))
	for k in 5:
		_disc(Vector2.from_angle(TAU * k / 5) * r * 0.45, 5, _pick(["d92b3a", "3fae5a", "f2c230"], v + k))

func _o_walnut(r: float, _h: float, _v: int) -> void:
	_disc(Vector2.ZERO, r, Color("6b4320"))
	_disc(Vector2(-1, -2), r * 0.92, Color("bd8748"))
	draw_line(Vector2(-r * 0.9, 0), Vector2(r * 0.9, 0), Color("6b4320"), 6)
	for k in 4:
		var s := 1.0 if k % 2 == 0 else -1.0
		draw_arc(Vector2((k - 1.5) * r * 0.4, s * r * 0.42), r * 0.22, k, k + 3.6, 8, Color("7d5228"), 4)
	draw_arc(Vector2.ZERO, r * 0.7, PI * 1.1, PI * 1.5, 8, Color("e6bb82"), 5)

func _o_mint(r: float, _h: float, _v: int) -> void:
	_disc(Vector2.ZERO, r, Color("9c1f2c"))
	_disc(Vector2.ZERO, r * 0.9, Color("ffffff"))
	for k in 5:
		var a := TAU * k / 5
		_poly(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(a + 0.1) * r * 0.5, Vector2.from_angle(a + 0.35) * r * 0.9, Vector2.from_angle(a + 0.65) * r * 0.92, Vector2.from_angle(a + 0.95) * r * 0.9, Vector2.from_angle(a + 0.6) * r * 0.45]), Color("dc2a3a"))

# ---- map
func _o_pond(r: float, _h: float, _v: int) -> void:
	_poly(_blob(Vector2.ZERO, r * 0.97, 0.03, 4, 1.0), Color("d9c791"))
	_poly(_blob(Vector2.ZERO, r * 0.88, 0.035, 4, 1.0), Color("3f97cf"))
	_poly(_blob(Vector2(4, 6), r * 0.76, 0.04, 4, 1.0), Color("62b7e6"))
	for k in 3:
		draw_arc(Vector2(-r * 0.2 + k * r * 0.22, -r * 0.3 + k * r * 0.26), r * 0.16, PI * 1.15, PI * 1.85, 8, Color(1, 1, 1, 0.75), 7)
	for q: Vector2 in [Vector2(0.45, -0.35), Vector2(0.58, -0.12), Vector2(-0.5, 0.35)]:   # lily pads
		_disc(q * r, r * 0.1, Color("4d9a4a"))
		_disc(q * r + Vector2(3, -3), r * 0.035, Color("ffd3e2"))

## Roof with a ridge, seen from above.
func _roof(r: Rect2, c: Color) -> void:
	_box(r, c.darkened(0.4), 5)
	var i := r.grow(-4)
	draw_rect(Rect2(i.position, Vector2(i.size.x, i.size.y * 0.5)), c.lightened(0.14))
	draw_rect(Rect2(i.position + Vector2(0, i.size.y * 0.5), Vector2(i.size.x, i.size.y * 0.5)), c)
	draw_line(i.position + Vector2(0, i.size.y * 0.5), i.position + Vector2(i.size.x, i.size.y * 0.5), c.darkened(0.3), 5)

func _o_house(r: float, _h: float, v: int) -> void:
	var c := _pick(["b5654a", "8d8f9b", "a9744f", "c98f63", "77808f"], v)
	if posmod(v, 3) == 0:
		_roof(Rect2(-r * 0.1, -r * 0.2, r * 0.62, r * 0.98), c.darkened(0.12))
	_roof(Rect2(-r * 0.88, -r * 0.6, r * 1.76, r * 1.08), c)
	_box(Rect2(r * 0.36, -r * 0.42, r * 0.26, r * 0.26), Color("5a4038"), 3)
	_box(Rect2(r * 0.41, -r * 0.37, r * 0.16, r * 0.16), Color("2b2422"), 2)
	for k in 2:
		_box(Rect2(-r * 0.6 + k * r * 0.45, r * 0.12, r * 0.24, r * 0.2), Color("dff0fa"), 3)

func _o_flats(r: float, _h: float, v: int) -> void:
	var c := _pick(["d6d2cb", "c9b7a2", "b9bfca"], v)
	var s := r * 0.8
	_box(Rect2(-s, -s, s * 2, s * 2), c.darkened(0.4), 8)
	_box(Rect2(-s + 5, -s + 5, s * 2 - 10, s * 2 - 10), c, 6)
	_box(Rect2(-s + 18, -s + 18, s * 2 - 36, s * 2 - 36), c.darkened(0.13), 4)
	for k in 3:
		_box(Rect2(-s * 0.66, -s * 0.6 + k * s * 0.4, s * 0.6, s * 0.28), Color("3d5878"), 3)
		draw_line(Vector2(-s * 0.36, -s * 0.6 + k * s * 0.4), Vector2(-s * 0.36, -s * 0.32 + k * s * 0.4), Color("8fb0cf"), 4)
	_disc(Vector2(s * 0.36, -s * 0.32), s * 0.24, c.darkened(0.4))
	_disc(Vector2(s * 0.36, -s * 0.32), s * 0.18, Color("eef1f4"))
	_box(Rect2(s * 0.1, s * 0.2, s * 0.5, s * 0.4), c.lightened(0.35), 4)

func _o_tree(r: float, _h: float, v: int) -> void:
	var c := _pick(["4f8f45", "5f9f4c", "3f7d48", "6f9a3e"], v)
	_poly(_blob(Vector2.ZERO, r * 0.95, 0.07, 7, v), c.darkened(0.35))
	_poly(_blob(Vector2(-2, -3), r * 0.84, 0.07, 7, v), c)
	draw_set_transform(_xf.origin, 0.0)
	_disc(Vector2(-r * 0.24, -r * 0.28), r * 0.36, c.lightened(0.2))
	_disc(Vector2(-r * 0.32, -r * 0.36), r * 0.16, c.lightened(0.38))

func _o_toycar(r: float, h: float, v: int) -> void:
	var c := _pick(["8f959e", "f2f2f0", "8a62b8", "3b3e46", "b79f86"], v)
	var l := h + r * 0.9
	for x: float in [-0.58, 0.58]:
		_box(Rect2(x * l - 11, -r * 0.98, 22, r * 1.96), Color("1c1d22"), 5)
	_box(Rect2(-l, -r * 0.82, l * 2, r * 1.64), c.darkened(0.4), 15)
	_box(Rect2(-l + 3, -r * 0.82 + 3, l * 2 - 6, r * 1.64 - 6), c, 13)
	_box(Rect2(-l * 0.56, -r * 0.62, l * 1.0, r * 1.24), Color("2a3340"), 9)
	_box(Rect2(-l * 0.36, -r * 0.6, l * 0.56, r * 1.2), c.lightened(0.15), 6)
	for y: float in [-0.52, 0.52]:
		_disc(Vector2(l - 7, y * r), 5, Color("fff6cf"))

func _o_pin(r: float, _h: float, v: int) -> void:
	var c := _pick(["e0559a", "8a4fc0", "f07f35", "2aa7a0"], v)
	draw_set_transform(_xf.origin, 0.0)
	draw_line(Vector2(0, 0), Vector2(r * 0.55, r * 0.85), Color("7d8592"), 6)
	_disc(Vector2(-r * 0.05, -r * 0.05), r * 0.92, c.darkened(0.35))
	_disc(Vector2(-r * 0.09, -r * 0.1), r * 0.82, c)
	_disc(Vector2(-r * 0.36, -r * 0.38), r * 0.24, Color(1, 1, 1, 0.8))

func _o_cone(r: float, _h: float, _v: int) -> void:
	_box(Rect2(-r * 0.86, -r * 0.86, r * 1.72, r * 1.72), Color("8f3d0c"), 6)
	_box(Rect2(-r * 0.76, -r * 0.76, r * 1.52, r * 1.52), Color("f0701c"), 5)
	_disc(Vector2.ZERO, r * 0.62, Color("ffffff"))
	_disc(Vector2.ZERO, r * 0.42, Color("ff8a3c"))
	_disc(Vector2.ZERO, r * 0.2, Color("7a3208"))

func _tyre(p: Vector2, r: float, c: Color) -> void:
	_disc(p, r, Color("17181c"))
	draw_arc(p, r * 0.74, 0, TAU, 20, c, r * 0.24)
	_disc(p, r * 0.4, Color("3a3c44"))

func _o_tyres(r: float, _h: float, v: int) -> void:   # a pile of loose tyres
	for k in 3:
		_tyre(Vector2.from_angle(TAU * k / 3.0) * r * 0.5, r * 0.5, Color("e8e8e4") if (v + k) % 3 else Color("d8342c"))
	_tyre(Vector2.ZERO, r * 0.52, Color("4a4c55"))

func _o_tyrewall(r: float, h: float, _v: int) -> void:
	var n := maxi(1, roundi(h / r))
	for k in n + 1:
		_tyre(Vector2(lerpf(-h, h, k / float(n)), 0), r, Color("d8342c") if k % 2 == 0 else Color("f2f2ee"))

func _o_marshal(r: float, _h: float, v: int) -> void:   # hut with an orange roof and a flag
	draw_set_transform(_xf.origin, 0.0)
	_roof(Rect2(-r * 0.75, -r * 0.6, r * 1.5, r * 1.3), Color("f28a1e"))
	_disc(Vector2(r * 0.55, -r * 0.5), 5, Color("5a5f6a"))
	draw_line(Vector2(r * 0.55, -r * 0.5), Vector2(r * 0.55, -r * 1.7), Color("5a5f6a"), 5)
	var fl := Vector2(r * 0.55, -r * 1.7)
	_poly(PackedVector2Array([fl, fl + Vector2(r * 0.95, r * 0.12), fl + Vector2(r * 0.8, r * 0.62), fl + Vector2(0, r * 0.55)]), _pick(["ffd21f", "3fae4a", "ffd21f", "3a7fe0"], v))

# ---- desk
func _o_keyboard(r: float, h: float, _v: int) -> void:
	var x := h + r * 0.66
	var y := r * 0.86
	_box(Rect2(-x, -y, x * 2, y * 2), Color("1d2028"), 20)
	_box(Rect2(-x + 4, -y + 3, x * 2 - 8, y * 2 - 12), Color("d9dce3"), 17)
	_box(Rect2(-x + 16, -y + 14, x * 2 - 32, y * 2 - 34), Color("3a3f4c"), 9)
	var u := (x * 2 - 44) / 15.0
	var v := (y * 2 - 44) / 5.0
	for row in 5:
		var k := 0.0
		while k < 14.9:
			var w := 1.0
			if row == 4 and k == 4.0:
				w = 6.0
			elif k == 0.0 or k >= 13.0:
				w = [1.0, 1.0, 2.0, 2.0, 2.0][row] if k >= 13.0 else 1.0
			var c := Color("f4f5f8")
			if row == 0 and k == 0.0:
				c = Color("ff8a3c")
			elif k == 0.0 or k >= 13.0:
				c = Color("9fb0c4")
			w = minf(w, 15.0 - k)
			_box(Rect2(-x + 22 + k * u + 2, -y + 19 + row * v + 2, w * u - 4, v - 4), c, 6)
			k += w

func _o_mouse(r: float, h: float, _v: int) -> void:
	draw_polyline(PackedVector2Array([Vector2(h + r * 0.8, 0), Vector2(h + r * 1.15, 6), Vector2(h + r * 1.4, -4)]), Color("2a2d36"), 9)
	_capsule(Vector2(-h, 0), Vector2(h, 0), r, Color("23262e"))
	_capsule(Vector2(-h, -2), Vector2(h, -2), r * 0.93, Color("e9ebf0"))
	draw_line(Vector2(h * 0.2, -r * 0.92), Vector2(h * 0.2, r * 0.9), Color("a3a9b5"), 5)
	draw_line(Vector2(h * 0.2, 0), Vector2(h + r * 0.9, 0), Color("a3a9b5"), 5)
	_capsule(Vector2(h * 0.7, 0), Vector2(h * 0.7 + r * 0.35, 0), 11, Color("23262e"))
	_capsule(Vector2(h * 0.7, 0), Vector2(h * 0.7 + r * 0.35, 0), 6, Color("ff8a3c"))
	_disc(Vector2(-h, 0), r * 0.2, Color("c3c8d2"))

func _o_headphones(r: float, _h: float, _v: int) -> void:
	draw_arc(Vector2(0, r * 0.1), r * 0.84, PI * 0.93, TAU * 1.035, 40, Color("1f2129"), 34)
	draw_arc(Vector2(0, r * 0.1), r * 0.84, PI, TAU, 40, Color("565b69"), 18)
	for x: float in [-0.68, 0.68]:
		_box(Rect2(x * r - r * 0.24, -r * 0.05, r * 0.48, r * 0.8), Color("1f2129"), 26)
		_box(Rect2(x * r - r * 0.18, r * 0.02, r * 0.36, r * 0.66), Color("7d62b8"), 20)
		_box(Rect2(x * r - r * 0.09, r * 0.14, r * 0.18, r * 0.42), Color("2b2d38"), 12)

func _o_cable(r: float, _h: float, v: int) -> void:
	var c := _pick(["2b2e38", "f2f2f0", "7d62b8"], v)
	for k in 4:
		_ring(Vector2(k % 2 * 4 - 2, k % 3 * 3 - 3), r * (0.9 - k * 0.13), 11, c.darkened(0.45))
		_ring(Vector2(k % 2 * 4 - 3, k % 3 * 3 - 5), r * (0.9 - k * 0.13), 6, c.lightened(0.08))
	_box(Rect2(r * 0.42, -13, r * 0.56, 26), Color("e8642c"), 6)   # velcro tie
	_capsule(Vector2(-r * 0.25, r * 0.12), Vector2(r * 0.12, -r * 0.08), 13, c.darkened(0.3))
	draw_line(Vector2(r * 0.12, -r * 0.08), Vector2(r * 0.32, -r * 0.19), Color("c5ccd6"), 16)

func _o_sticky(r: float, _h: float, v: int) -> void:
	var c := _pick(["ffe873", "ffb3d1", "b8f0a0", "a8e4f5"], v)
	var s := r * 0.8
	draw_set_transform(_xf.origin, fmod(_xf.get_rotation(), 0.5))   # keep the writing upright
	_poly(PackedVector2Array([Vector2(-s, -s), Vector2(s, -s), Vector2(s, s * 0.62), Vector2(s * 0.62, s), Vector2(-s, s)]), c)
	draw_rect(Rect2(-s, -s, s * 2, s * 0.3), c.darkened(0.1))
	_poly(PackedVector2Array([Vector2(s, s * 0.62), Vector2(s * 0.62, s), Vector2(s * 0.58, s * 0.58)]), c.darkened(0.28))
	var words: Array = [["FIX", "BUG"], ["TO", "DO"], ["git", "push"], ["buy", "milk"], ["it", "works?"], ["NO", "MEET"]][posmod(v / 4, 6)]
	for k in 2:
		Minigame.text(self, Vector2(0, -s * 0.22 + k * s * 0.62), words[k], int(s * 0.56), Color("39405a"), c)

func _o_duck(r: float, _h: float, _v: int) -> void:
	_poly(_blob(Vector2(-r * 0.12, 0), r * 0.82, 0.05, 2, 1.5), Color("c98a10"))
	_poly(_blob(Vector2(-r * 0.13, -2), r * 0.76, 0.05, 2, 1.5), Color("ffcf33"))
	for y: float in [-0.5, 0.5]:
		_capsule(Vector2(-r * 0.45, y * r), Vector2(r * 0.02, y * r), r * 0.2, Color("eeb01f"))
	_poly(PackedVector2Array([Vector2(r * 0.7, -r * 0.24), Vector2(r * 1.02, 0), Vector2(r * 0.7, r * 0.24)]), Color("f0701c"))
	_disc(Vector2(r * 0.4, 0), r * 0.45, Color("d99a14"))
	_disc(Vector2(r * 0.4, -1), r * 0.41, Color("ffdc55"))
	for y: float in [-0.2, 0.2]:
		_disc(Vector2(r * 0.6, y * r), r * 0.08, Color("23262e"))

func _o_usb(r: float, h: float, v: int) -> void:
	var c := _pick(["2f3340", "e8642c", "f2f2f0", "7d62b8"], v)
	_box(Rect2(h * 0.4, -r * 0.62, h * 0.6 + r * 0.8, r * 1.24), Color("737d8a"), 3)
	_box(Rect2(h * 0.4, -r * 0.5, h * 0.6 + r * 0.7, r), Color("d2d8e0"), 2)
	for y: float in [-0.24, 0.24]:
		_box(Rect2(h * 0.95, y * r - 4, 11, 8), Color("4a505a"), 1)
	_box(Rect2(-h - r * 0.8, -r * 0.92, h * 1.4 + r * 0.8, r * 1.84), c.darkened(0.45), 10)
	_box(Rect2(-h - r * 0.8 + 3, -r * 0.92 + 2, h * 1.4 + r * 0.8 - 6, r * 1.84 - 8), c, 8)
	_disc(Vector2(-h - r * 0.2, 0), r * 0.26, c.darkened(0.55))
	_box(Rect2(-h * 0.55, -r * 0.4, h * 0.7, r * 0.7), Color("ffffff") if c.v < 0.95 else Color("c5ccd6"), 4)

func _o_chip(r: float, _h: float, _v: int) -> void:
	for k in 5:
		var q := (k - 2) * r * 0.27
		for d: float in [-1.0, 1.0]:
			_box(Rect2(q - 5, d * r * 0.78 - 8, 10, 16), Color("d9dee6"), 2)
			_box(Rect2(d * r * 0.78 - 8, q - 5, 16, 10), Color("d9dee6"), 2)
	_box(Rect2(-r * 0.74, -r * 0.74, r * 1.48, r * 1.48), Color("16181e"), 6)
	_box(Rect2(-r * 0.68, -r * 0.68, r * 1.36, r * 1.32), Color("30343f"), 5)
	_disc(Vector2(-r * 0.46, -r * 0.46), r * 0.09, Color("8b94a2"))
	Minigame.text(self, Vector2(0, r * 0.05), "8-BIT", int(r * 0.38), Color("c5ccd6"), Color("30343f"))

func _o_keycap(r: float, _h: float, v: int) -> void:
	var c := _pick(["f4f5f8", "ff8a3c", "9fb0c4", "f4f5f8", "b89ae0"], v)
	var s := r * 0.86
	_box(Rect2(-s, -s, s * 2, s * 2), c.darkened(0.42), 9)
	_box(Rect2(-s + 3, -s + 2, s * 2 - 6, s * 2 - 8), c.darkened(0.13), 8)
	_box(Rect2(-s * 0.7, -s * 0.78, s * 1.4, s * 1.36), c, 7)
	Minigame.text(self, Vector2(0, -s * 0.12), ["A", "Z", "{", "?", "Q", ";", "X", "#"][posmod(v / 5, 8)], int(s * 0.95), Color("2b2e38"), c)

# ---- garden
func _o_hose(r: float, _h: float, _v: int) -> void:
	draw_polyline(PackedVector2Array([Vector2(r * 0.1, r * 0.78), Vector2(r * 0.5, r * 0.8), Vector2(r * 0.82, r * 0.52)]), Color("1c5a4a"), 26)
	for k in 5:
		var c := Color("2a9478") if k % 2 == 0 else Color("33a688")
		_ring(Vector2.ZERO, r * (0.86 - k * 0.135), r * 0.13, Color("1c5a4a"))
		_ring(Vector2(-1, -2), r * (0.86 - k * 0.135), r * 0.088, c)
		draw_arc(Vector2(-1, -4), r * (0.875 - k * 0.135), PI * 1.05, PI * 1.45, 14, Color(1, 1, 1, 0.4), 5)
	_capsule(Vector2(r * 0.74, r * 0.5), Vector2(r * 0.86, r * 0.32), 17, Color("8a5a10"))
	_capsule(Vector2(r * 0.74, r * 0.5), Vector2(r * 0.86, r * 0.32), 12, Color("e8b04a"))

func _flower(p: Vector2, r: float, c: Color, n := 7) -> void:
	for k in n:
		var q := p + Vector2.from_angle(TAU * k / n) * r * 0.6
		_disc(q, r * 0.36, c.darkened(0.18))
		_disc(q, r * 0.29, c)
	_disc(p, r * 0.36, Color("d98a14"))
	_disc(p + Vector2(-1, -1), r * 0.27, Color("ffd24a"))

func _o_pot(r: float, _h: float, v: int) -> void:
	_disc(Vector2.ZERO, r, Color("8a4526"))
	_disc(Vector2(-2, -3), r * 0.95, Color("d0764a"))
	_disc(Vector2.ZERO, r * 0.8, Color("7d3d20"))
	_disc(Vector2(2, 3), r * 0.75, Color("4a3222"))
	for k in 7:   # leaves
		var d := Vector2.from_angle(TAU * k / 7 + 0.3)
		_capsule(d * r * 0.2, d * r * 0.6, r * 0.14, Color("3a7a33"))
		draw_line(d * r * 0.2, d * r * 0.66, Color("7cc05a"), 4)
	var c := _pick(["f58fc0", "ffffff", "b888e8", "ffb35c"], v)
	for k in 3:
		_flower(Vector2.from_angle(TAU * k / 3 + 0.6) * r * 0.34, r * 0.3, c)
	draw_arc(Vector2.ZERO, r * 0.88, PI, PI * 1.5, 14, Color(1, 1, 1, 0.45), 6)

func _o_daisy(r: float, _h: float, v: int) -> void:
	_flower(Vector2.ZERO, r, _pick(["ffffff", "ffffff", "f7b6d8", "d6b8f5"], v), 9)

func _o_bush(r: float, _h: float, v: int) -> void:
	_o_tree(r, 0.0, v)
	for k in 6:
		_disc(Vector2.from_angle(k * 2.4 + v) * r * (0.25 + 0.09 * k), 8, _pick(["f7b6d8", "ffffff", "c89af0"], v))

func _o_wateringcan(r: float, _h: float, _v: int) -> void:
	var c := Color("9aa7b5")
	draw_line(Vector2(r * 0.4, 0), Vector2(r * 0.94, 0), c.darkened(0.4), 26)
	draw_line(Vector2(r * 0.4, -2), Vector2(r * 0.94, -2), c, 17)
	_box(Rect2(r * 0.84, -r * 0.3, r * 0.17, r * 0.6), c.darkened(0.4), 7)
	_box(Rect2(r * 0.86, -r * 0.26, r * 0.11, r * 0.5), c.lightened(0.3), 5)
	_disc(Vector2(-r * 0.2, 0), r * 0.7, c.darkened(0.45))
	_disc(Vector2(-r * 0.22, -3), r * 0.65, c)
	_disc(Vector2(-r * 0.2, 0), r * 0.5, Color("2f7fc0"))
	_disc(Vector2(-r * 0.18, 4), r * 0.44, Color("63b9ee"))
	draw_line(Vector2(-r * 0.95, 0), Vector2(r * 0.42, 0), c.darkened(0.45), 20)
	draw_line(Vector2(-r * 0.95, -2), Vector2(r * 0.42, -2), c.lightened(0.35), 12)

func _o_rake(r: float, h: float, _v: int) -> void:
	_capsule(Vector2(-h, 0), Vector2(h, 0), r * 0.32, Color("7a4a1f"))
	_capsule(Vector2(-h, -2), Vector2(h, -2), r * 0.22, Color("dba35c"))
	_capsule(Vector2(-h, 0), Vector2(-h * 0.6, 0), r * 0.36, Color("e07030"))
	for k in 7:
		var y := (k - 3) * r * 0.42
		draw_line(Vector2(h, y), Vector2(h + r * 0.75, y), Color("4a505a"), 9)
	_box(Rect2(h - r * 0.22, -r * 1.4, r * 0.44, r * 2.8), Color("4a505a"), 7)
	_box(Rect2(h - r * 0.14, -r * 1.34, r * 0.22, r * 2.66), Color("aab3c0"), 5)

func _o_trowel(r: float, h: float, v: int) -> void:
	var c := _pick(["e07030", "8a62b8", "2aa7a0"], v)
	_metal(Vector2(-h * 0.3, 0), Vector2(h * 0.2, 0), r * 0.26)
	var blade := PackedVector2Array([Vector2(h * 0.05, -r * 0.8), Vector2(h * 0.6, -r * 0.86), Vector2(h + r * 0.5, -r * 0.35), Vector2(h + r * 0.95, 0), Vector2(h + r * 0.5, r * 0.35), Vector2(h * 0.6, r * 0.86), Vector2(h * 0.05, r * 0.8)])
	_poly(blade, Color("5f6773"))
	for i in blade.size():
		blade[i] = Vector2(h * 0.55, 0) + (blade[i] - Vector2(h * 0.55, 0)) * 0.87
	_poly(blade, Color("c3cad4"))
	draw_line(Vector2(h * 0.2, 0), Vector2(h + r * 0.4, 0), Color("8b94a2"), 6)
	_capsule(Vector2(-h, 0), Vector2(-h * 0.35, 0), r * 0.5, c.darkened(0.4))
	_capsule(Vector2(-h, -2), Vector2(-h * 0.35, -2), r * 0.39, c)
	_disc(Vector2(-h, 0), 6, Color("ffffff"))

func _o_stone(r: float, _h: float, v: int) -> void:
	var c := _pick(["a9a79f", "8f9399", "bcb3a2"], v)
	_poly(_blob(Vector2.ZERO, r * 0.95, 0.045, 3, v), c.darkened(0.4))
	_poly(_blob(Vector2(-2, -3), r * 0.86, 0.045, 3, v), c)
	_poly(_blob(Vector2(-r * 0.14, -r * 0.18), r * 0.5, 0.06, 3, v), c.lightened(0.2))
	for k in 4:
		_disc(Vector2.from_angle(k * 2.0 + v) * r * 0.55, 3.5, c.darkened(0.25))

func _o_mushroom(r: float, _h: float, v: int) -> void:
	var c := _pick(["b5713a", "d99a5a", "8d5a8f"], v)
	_disc(Vector2.ZERO, r, c.darkened(0.45))
	_disc(Vector2(-2, -3), r * 0.93, c)
	_disc(Vector2(-r * 0.16, -r * 0.18), r * 0.58, c.lightened(0.14))
	for k in 6:
		_disc(Vector2.from_angle(k * 2.4 + v) * r * (0.14 + 0.11 * k), r * (0.17 - k * 0.012), Color("fff3dc"))

func _o_snail(r: float, h: float, v: int) -> void:
	for y: float in [-0.34, 0.34]:
		draw_line(Vector2(h + r * 0.3, y * r * 0.5), Vector2(h + r * 0.95, y * r), Color("a08a5a"), 6)
		_disc(Vector2(h + r * 0.95, y * r), 6, Color("2b2e38"))
	_capsule(Vector2(-h - r * 0.4, 0), Vector2(h + r * 0.3, 0), r * 0.42, Color("8f7a4c"))
	_capsule(Vector2(-h - r * 0.3, -1), Vector2(h + r * 0.3, -1), r * 0.33, Color("d9c48a"))
	var c := _pick(["c9743a", "a8638f", "8a6a4a"], v)
	_disc(Vector2(-h * 0.35, 0), r * 0.92, c.darkened(0.4))
	_disc(Vector2(-h * 0.35 - 1, -2), r * 0.84, c)
	var sp := PackedVector2Array()
	for i in 26:
		sp.append(Vector2(-h * 0.35, -1) + Vector2.from_angle(i * 0.5) * r * (0.06 + i * 0.026))
	draw_polyline(sp, c.lightened(0.5), 5)

# ---- darkroom (everything lit by the safelight: warm greys, dim reds)
func _o_enlarger(r: float, _h: float, _v: int) -> void:
	var s := r * 0.78
	_box(Rect2(-s, -s, s * 2, s * 2), Color("1a0d0b"), 12)
	_box(Rect2(-s + 5, -s + 5, s * 2 - 10, s * 2 - 14), Color("7d5a4a"), 10)
	_box(Rect2(-s * 0.1, -s * 0.8, s * 0.98, s * 1.6), Color("f2dcc8"), 3)   # paper on the easel
	draw_rect(Rect2(0, -s * 0.7, s * 0.78, s * 1.4), Color("b89c8c"))
	_box(Rect2(-s * 0.94, -s * 0.22, s * 0.36, s * 0.44), Color("2b1c1a"), 6)
	_box(Rect2(-s * 0.86, -s * 0.13, s * 0.9, s * 0.26), Color("c9b2a4"), 5)
	_disc(Vector2(s * 0.3, 0), s * 0.5, Color("1a1010"))
	_disc(Vector2(s * 0.29, -3), s * 0.45, Color("4f4244"))
	_ring(Vector2(s * 0.3, 0), s * 0.32, 6, Color("2a1e1f"))
	_disc(Vector2(s * 0.3, 0), s * 0.2, Color("ff5a36"))
	_disc(Vector2(s * 0.3, 0), s * 0.11, Color("ffc09a"))

func _picture(w: float, h: float, v: int) -> void:
	draw_rect(Rect2(-w, -h, w * 2, h * 2), Color("c9b5a8"))
	match posmod(v, 4):
		0:   # mountains and moon
			_disc(Vector2(w * 0.45, -h * 0.45), h * 0.2, Color("fff2e6"))
			_poly(PackedVector2Array([Vector2(-w, h), Vector2(-w, h * 0.2), Vector2(-w * 0.45, -h * 0.5), Vector2(w * 0.1, h * 0.25), Vector2(w * 0.4, -h * 0.1), Vector2(w, h * 0.5), Vector2(w, h)]), Color("4a3b3a"))
			draw_rect(Rect2(-w, h * 0.62, w * 2, h * 0.38), Color("2a1f20"))
		1:   # portrait
			draw_rect(Rect2(-w, -h, w * 2, h * 2), Color("5a4a48"))
			_disc(Vector2(0, h * 0.86), h * 0.13, Color("2a1f20"))
			_box(Rect2(-h * 0.55, h * 0.3, h * 1.1, h * 0.7), Color("2a1f20"), 10)
			_disc(Vector2(0, -h * 0.14), h * 0.42, Color("2a1f20"))
			_disc(Vector2(0, -h * 0.06), h * 0.33, Color("ecd8c8"))
		2:   # a car, side view
			draw_rect(Rect2(-w, h * 0.45, w * 2, h * 0.55), Color("6d5a55"))
			_box(Rect2(-w * 0.42, -h * 0.35, w * 0.8, h * 0.5), Color("2a1f20"), 12)
			_box(Rect2(-w * 0.78, -h * 0.02, w * 1.56, h * 0.46), Color("2a1f20"), 10)
			for x: float in [-0.45, 0.45]:
				_disc(Vector2(x * w, h * 0.46), h * 0.2, Color("ecd8c8"))
				_disc(Vector2(x * w, h * 0.46), h * 0.13, Color("2a1f20"))
		_:   # lone tree
			draw_rect(Rect2(-w, h * 0.5, w * 2, h * 0.5), Color("4a3b3a"))
			draw_line(Vector2(0, h * 0.6), Vector2(0, -h * 0.1), Color("2a1f20"), 8)
			_disc(Vector2(0, -h * 0.25), h * 0.42, Color("2a1f20"))

func _o_tray(r: float, h: float, v: int) -> void:
	var x := h + r * 0.7
	var y := r * 0.8
	var c := _pick(["d9c4b6", "8f4a40", "6a5c5c"], v)
	_box(Rect2(-x, -y, x * 2, y * 2), c.darkened(0.45), 24)
	_box(Rect2(-x + 4, -y + 3, x * 2 - 8, y * 2 - 9), c, 22)
	_box(Rect2(-x + 20, -y + 20, x * 2 - 40, y * 2 - 40), Color("6e2a1c"), 14)
	_box(Rect2(-x + 24, -y + 28, x * 2 - 48, y * 2 - 52), Color("a34a2e"), 12)
	draw_set_transform_matrix(_xf * Transform2D(0.12, Vector2(-x * 0.08, 6)))
	draw_rect(Rect2(-x * 0.6, -y * 0.58, x * 1.2, y * 1.16), Color("f2dcc8"))
	_picture(x * 0.53, y * 0.49, v / 3)
	draw_set_transform_matrix(_xf)
	draw_rect(Rect2(-x + 30, -y + 34, x * 2 - 60, y * 2 - 64), Color(0.8, 0.25, 0.12, 0.22))   # under the liquid
	draw_arc(Vector2(-x * 0.62, -y * 0.45), y * 0.24, PI, PI * 1.6, 10, Color(1, 0.85, 0.75, 0.7), 7)

func _o_photo(r: float, h: float, v: int) -> void:
	var x := h + r * 0.72
	var y := r * 0.78
	_box(Rect2(-x, -y, x * 2, y * 2), Color("8a6a5c"), 4)
	_box(Rect2(-x, -y, x * 2 - 4, y * 2 - 4), Color("fbe6d4"), 4)
	_picture(x - 15, y - 15, v)

func _o_lens(r: float, _h: float, _v: int) -> void:
	_disc(Vector2.ZERO, r, Color("120b0b"))
	_disc(Vector2(-2, -2), r * 0.95, Color("5c4c4b"))
	for k in 40:
		var d := Vector2.from_angle(TAU * k / 40)
		draw_line(d * r * 0.84, d * r * 0.95, Color("2a1f20"), 5)
	_disc(Vector2.ZERO, r * 0.8, Color("241a1b"))
	for k in 6:
		_box(Rect2(Vector2.from_angle(TAU * k / 6) * r * 0.69 - Vector2(4, 4), Vector2(8, 8)), Color("f6e2cc"), 3)
	_disc(Vector2.ZERO, r * 0.56, Color("0f0a10"))
	_disc(Vector2.ZERO, r * 0.5, Color("4a2440"))
	_poly(_ngon(Vector2.ZERO, r * 0.3, 7), Color("120a14"))   # aperture
	_disc(Vector2(-r * 0.2, -r * 0.22), r * 0.12, Color(1, 0.75, 0.65, 0.85))
	draw_arc(Vector2.ZERO, r * 0.42, 0.3, 1.4, 12, Color(1, 0.45, 0.3, 0.6), 7)

func _o_bottle(r: float, _h: float, v: int) -> void:
	_disc(Vector2.ZERO, r, Color("2a1310"))
	_disc(Vector2(-2, -2), r * 0.94, Color("7a3a20"))
	_ring(Vector2.ZERO, r * 0.74, 8, Color("a8592f"))
	_disc(Vector2.ZERO, r * 0.52, Color("1c1212"))
	_disc(Vector2(-1, -2), r * 0.46, Color("e9d6c6"))
	Minigame.text(self, Vector2(0, 0), ["DEV", "FIX", "STOP"][posmod(v, 3)], int(r * 0.34), Color("2a1f20"), Color("e9d6c6"))
	draw_arc(Vector2.ZERO, r * 0.84, PI, PI * 1.5, 14, Color(1, 0.75, 0.6, 0.65), 7)

func _o_timer(r: float, _h: float, _v: int) -> void:
	_disc(Vector2.ZERO, r, Color("140c0c"))
	_disc(Vector2(-2, -2), r * 0.95, Color("8d7a72"))
	_disc(Vector2.ZERO, r * 0.8, Color("241a1b"))
	for k in 12:
		var d := Vector2.from_angle(TAU * k / 12)
		draw_line(d * r * (0.58 if k % 3 == 0 else 0.66), d * r * 0.75, Color("c8f58a"), 7 if k % 3 == 0 else 4)
	draw_line(Vector2.ZERO, Vector2.from_angle(-1.1) * r * 0.62, Color("c8f58a"), 7)
	draw_line(Vector2.ZERO, Vector2.from_angle(0.7) * r * 0.42, Color("c8f58a"), 9)
	_disc(Vector2.ZERO, r * 0.11, Color("f6e2cc"))

func _o_tongs(r: float, h: float, v: int) -> void:
	var tip := _pick(["e0785a", "e9d6c6", "6a5c5c"], v)
	for y: float in [-1.0, 1.0]:
		var p := PackedVector2Array([Vector2(-h - r * 0.3, y * r * 0.12), Vector2(-h * 0.2, y * r * 0.72), Vector2(h * 0.6, y * r * 0.62), Vector2(h + r * 0.5, y * r * 0.3)])
		draw_polyline(p, Color("4a2f22"), 19)
		draw_polyline(p, Color("d9ad84"), 12)
		_capsule(Vector2(h * 0.75, y * r * 0.52), Vector2(h + r * 0.5, y * r * 0.3), 13, tip.darkened(0.4))
		_capsule(Vector2(h * 0.75, y * r * 0.52), Vector2(h + r * 0.5, y * r * 0.3), 9, tip)
	_disc(Vector2(-h - r * 0.2, 0), r * 0.4, Color("4a2f22"))
	_disc(Vector2(-h - r * 0.2, 0), r * 0.28, Color("d9ad84"))

func _o_reel(r: float, _h: float, _v: int) -> void:
	_disc(Vector2.ZERO, r, Color("1c1212"))
	for k in 5:
		_ring(Vector2.ZERO, r * (0.92 - k * 0.12), 4, Color("d6c4b8"))
	for k in 4:
		var d := Vector2.from_angle(TAU * k / 4 + 0.4)
		draw_line(d * r * 0.2, d * r * 0.95, Color("f2e2d4"), 8)
	_disc(Vector2.ZERO, r * 0.27, Color("f2e2d4"))
	_disc(Vector2.ZERO, r * 0.14, Color("1c1212"))

## 35 mm cartridge lying on its side with the film leader hanging out.
func _o_canister(r: float, h: float, v: int) -> void:
	var c := _pick(["e9d6c6", "a8a09c", "c98a4a"], v)
	_box(Rect2(-h * 0.7, -r * 1.05, h * 1.4, r * 0.6), Color("2a1d1a"), 3)
	for k in 3:
		_box(Rect2(-h * 0.5 + k * h * 0.42, -r * 0.98, 8, 7), Color("f3d9bd"), 2)
	_box(Rect2(-h - r * 0.5, -r * 0.72, h * 2 + r, r * 1.5), Color("1c1212"), 7)
	_box(Rect2(-h - r * 0.4, -r * 0.62, h * 2 + r * 0.8, r * 1.26), c, 5)
	_box(Rect2(-h * 0.5, -r * 0.62, h, r * 1.26), Color("2a1f20"), 0)
	Minigame.text(self, Vector2(0, 0), ["400", "125", "50"][posmod(v / 3, 3)], int(r * 0.6), Color("f6e2cc"), Color("2a1f20"))
	_box(Rect2(h + r * 0.45, -r * 0.3, r * 0.34, r * 0.6), Color("4a3b3a"), 3)

func _o_filmcap(r: float, _h: float, _v: int) -> void:
	_disc(Vector2.ZERO, r, Color("120b0b"))
	_disc(Vector2(-1, -1), r * 0.92, Color("f0dccb"))
	_ring(Vector2.ZERO, r * 0.7, 3, Color("a08a7e"))
	_disc(Vector2.ZERO, r * 0.36, Color("3a2c2b"))

func _o_clothespeg(r: float, h: float, _v: int) -> void:
	for y: float in [-0.42, 0.42]:
		_capsule(Vector2(-h, y * r * 1.2), Vector2(h, y * r * 0.8), r * 0.42, Color("5f3a22"))
		_capsule(Vector2(-h, y * r * 1.2 - 1), Vector2(h, y * r * 0.8 - 1), r * 0.3, Color("dcae80"))
	_box(Rect2(-6, -r * 0.95, 13, r * 1.9), Color("c9bdb8"), 4)
