extends Node2D
## Offline tool: draws every nature / street-life sprite once into art/nature.png and writes
## the region table between the ATLAS markers of games/nature.gd. Run tools/bake_nature.sh.
## Sprites are drawn in game px around (0, 0) inside a box of the given size.
const SIZE := 2048
const K := 2.0        # atlas px per game px
const SS := 2.0       # supersampling
const PAD := 8.0      # atlas px on every side
const INK := Color("3a2723")
const LEAFINK := Color("2b3a28")
const WHITE := Color("fbf6ea")
const WOOD := Color("9a6b45")
const STONE := Color("c4baa8")
const GLASS := Color("56687c")
const RED := Color("c9473f")

var ci: Node2D
var q: Array = []
var g := RandomNumberGenerator.new()
var ink := INK
var defs: Array = []   # [name, w, h, Callable, index]

func _ready() -> void:
	_list()
	# shelf packing, tallest first
	var order := defs.duplicate()
	order.sort_custom(func(a, b): return a[2] > b[2])
	var x := 0.0
	var y := 0.0
	var row := 0.0
	var spots := []
	for d: Array in order:
		var s := Vector2(ceilf(d[1] * K), ceilf(d[2] * K)) + Vector2(PAD, PAD) * 2.0
		if x + s.x > SIZE:
			x = 0.0
			y += row
			row = 0.0
		row = maxf(row, s.y)
		spots.append([d, Rect2(x + PAD, y + PAD, s.x - PAD * 2.0, s.y - PAD * 2.0)])
		x += s.x
	var used := y + row
	var height := int(ceilf(used / 4.0)) * 4
	if used > SIZE:
		push_error("bake: atlas too small, needs %d" % int(used))
	var vp := SubViewport.new()
	vp.size = Vector2i(int(SIZE * SS), int(height * SS))
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	for s: Array in spots:
		var node := Node2D.new()
		var r: Rect2 = s[1]
		node.position = r.get_center() * SS
		node.scale = Vector2.ONE * K * SS
		node.draw.connect(func():
			ci = node
			ink = INK
			g.seed = hash("%s %d" % [s[0][0], s[0][4]])
			(s[0][3] as Callable).call()
			flush())
		vp.add_child(node)
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	# Everything was blended over transparent black, so colours are premultiplied: halve in that space, then divide.
	var big := img.get_data()
	var w := int(SIZE * SS)
	var out := PackedByteArray()
	out.resize(SIZE * height * 4)
	for py in height:
		for px in SIZE:
			var a := (py * 2 * w + px * 2) * 4
			var b := a + w * 4
			var al := big[a + 3] + big[a + 7] + big[b + 3] + big[b + 7]
			if al == 0:
				continue
			var o := (py * SIZE + px) * 4
			for c in 3:
				out[o + c] = mini(255, (big[a + c] + big[a + 4 + c] + big[b + c] + big[b + 4 + c]) * 255 / al)
			out[o + 3] = (al + 2) / 4
	Image.create_from_data(SIZE, height, false, Image.FORMAT_RGBA8, out).save_png("res://art/nature.png")
	var table := {}
	for s: Array in spots:
		if not table.has(s[0][0]):
			table[s[0][0]] = {}
		table[s[0][0]][s[0][4]] = s[1]
	var text := "const ATLAS := {\n"
	var names := table.keys()
	names.sort()
	for n: String in names:
		var ids: Array = table[n].keys()
		ids.sort()
		text += "\t%s = [%s],\n" % [n, ", ".join(ids.map(func(i): return "Rect2(%d, %d, %d, %d)" % [table[n][i].position.x, table[n][i].position.y, table[n][i].size.x, table[n][i].size.y]))]
	text += "}\n"
	var f := "res://games/nature.gd"
	if FileAccess.file_exists(f):
		var src := FileAccess.get_file_as_string(f)
		var a := src.find("# ATLAS begin")
		var b := src.find("# ATLAS end")
		if a >= 0 and b > a:
			a = src.find("\n", a) + 1
			FileAccess.open(f, FileAccess.WRITE).store_string(src.left(a) + text + src.substr(b))
	print("BAKED %d sprites, %d of %d px high" % [defs.size(), int(used), SIZE])
	get_tree().quit()

# ---------------------------------------------------------------- drawing queue (as in landmarks.gd, but in px)
func flush() -> void:
	for o: Array in q:
		if o[0] == 0 and o[3]:
			var src: PackedVector2Array = o[1].duplicate()
			if Geometry2D.is_polygon_clockwise(src):
				src.reverse()
			for ol: PackedVector2Array in Geometry2D.offset_polygon(src, 1.9, Geometry2D.JOIN_ROUND):
				if not Geometry2D.is_polygon_clockwise(ol):
					_fill(ol, o[5])
		elif o[0] == 1 and o[3]:
			ci.draw_polyline(o[1], o[5], o[4] + 3.4)
	for o: Array in q:
		match o[0]:
			0:
				_fill(o[1], o[2])
				if o[4] > 0.0:
					var ol: PackedVector2Array = o[1].duplicate()
					ol.append(ol[0])
					ci.draw_polyline(ol, o[5], o[4])
			1: ci.draw_polyline(o[1], o[2], o[4])
			2: ci.draw_string(ThemeDB.fallback_font, o[1], o[3], HORIZONTAL_ALIGNMENT_CENTER, o[4], o[5], o[2])
	q.clear()

func _fill(p: PackedVector2Array, c: Color) -> void:
	if not Geometry2D.triangulate_polygon(p).is_empty():
		ci.draw_colored_polygon(p, c)

func vec(a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, a.size(), 2):
		p.append(Vector2(a[i], a[i + 1]))
	return p

func P(a: Array, c: Color, m := true, w := 1.2) -> void:
	q.append([0, vec(a), c, m, w, ink])

func PV(p: PackedVector2Array, c: Color, m := true, w := 1.2) -> void:
	q.append([0, p, c, m, w, ink])

func L(a: Array, c: Color, w: float, m := false) -> void:
	q.append([1, vec(a), c, m, w, ink])

func ell(x: float, y: float, rx: float, ry: float, n := 28, rot := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		p.append(Vector2(cos(TAU * i / n) * rx, sin(TAU * i / n) * ry).rotated(rot) + Vector2(x, y))
	return p

func E(x: float, y: float, rx: float, ry: float, c: Color, m := true, w := 1.2) -> void:
	PV(ell(x, y, rx, ry), c, m, w)

func D(x: float, y: float, r: float, c: Color) -> void:
	PV(ell(x, y, r, r, 14), c, false, 0.0)

func rbox(x0: float, y0: float, x1: float, y1: float, r: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for c: Array in [[x1 - r, y0 + r, -90], [x1 - r, y1 - r, 0], [x0 + r, y1 - r, 90], [x0 + r, y0 + r, 180]]:
		for k in 5:
			p.append(Vector2(c[0], c[1]) + Vector2.from_angle(deg_to_rad(c[2] + k * 22.5)) * r)
	return p

func B(x0: float, y0: float, x1: float, y1: float, c: Color, m := true, w := 1.2, r := 0.0) -> void:
	if r > 0.0: PV(rbox(x0, y0, x1, y1, r), c, m, w)
	else: P([x0, y0, x1, y0, x1, y1, x0, y1], c, m, w)

func T(s: String, y: float, size: int, c: Color, w := 200.0) -> void:
	q.append([2, Vector2(-w * 0.5, y), c, s, w, size])

## Soft ground shadow, drawn right away and therefore under everything.
func shade(x: float, y: float, rx: float, ry: float, a := 0.3) -> void:
	for i in 16:
		var k := 1.04 - i * 0.045
		ci.draw_colored_polygon(ell(x, y, rx * k, ry * k, 32), Color(0.1, 0.09, 0.12, a / 10.5))

func shade_box(x0: float, y0: float, x1: float, y1: float, r: float) -> void:
	for i in 5:
		ci.draw_colored_polygon(rbox(x0 + i * 1.6, y0 + i * 1.6, x1 - i * 1.6, y1 - i * 1.6, maxf(1.0, r - i)), Color(0.1, 0.09, 0.12, 0.075))

func vary(c: Color, a := 0.03) -> Color:
	c.h = fposmod(c.h + g.randf_range(-a, a), 1.0)
	c.v = clampf(c.v + g.randf_range(-a, a), 0, 1)
	return c

# ---------------------------------------------------------------- list
func add(name: String, w: float, h: float, f: Callable) -> void:
	defs.append([name, w, h, f, defs.size()])

func _list() -> void:
	for c: String in ["6f9a4c", "5c8c4a", "86a850", "4f7f4d"]:
		add("tree", 118, 128, tree.bind(50.0, Color(c)))
	for c: String in ["779f50", "628f4e", "8dab58"]:
		add("smalltree", 66, 74, tree.bind(26.0, Color(c)))
	for c: String in ["e3a9b9", "f0dfe0"]:
		add("blossom", 92, 100, tree.bind(38.0, Color(c)))
	for c: String in ["cf8a3e", "b9603c", "d0a845"]:
		add("autumn", 100, 110, tree.bind(42.0, Color(c)))
	for c: String in ["42704e", "4d7a4a", "386354"]:
		add("fir", 78, 118, fir.bind(1.0, Color(c)))
	for c: String in ["4d7a52", "3f6b4c"]:
		add("smallfir", 48, 74, fir.bind(0.6, Color(c)))
	for k in 2: add("birch", 78, 118, birch)
	for k in 2: add("poplar", 52, 134, poplar)
	for k in 2: add("willow", 128, 116, willow)
	for c: String in ["6b954b", "557f49", "8aa455"]:
		add("bush", 62, 48, bush.bind(Color(c), 0))
	for c: String in ["d98ea0", "f4ecd8"]:
		add("bush_flower", 62, 48, bush.bind(Color("638f4b"), Color(c)))
	for k in 2: add("hedge", 92, 34, hedge)
	for k in 8: add("tuft", 34, 24, tuft.bind(k))
	for k in 4: add("grass", 74, 34, tallgrass.bind(k))
	for k in 6: add("flowers", 38, 28, flowers.bind(["e8c64b", "f4efe2", "cf6e7c", "8f82c4", "e29a4a", "7fa6d6"][k]))
	for k in 2: add("clover", 34, 26, clover)
	for k in 3: add("flowerbed", 84, 54, flowerbed.bind(k))
	for k in 4: add("rock", [40, 52, 34, 64][k], [32, 40, 26, 44][k], rock.bind([40, 52, 34, 64][k], [32, 40, 26, 44][k]))
	for k in 2: add("mushroom", 28, 28, mushroom.bind(k))
	add("stump", 44, 34, stump)
	add("log", 78, 36, wood_log)
	for k in 4: add("reeds", 52, 56, reeds)
	for k in 3: add("lilies", 66, 44, lilies.bind(k))
	add("bench", 54, 36, bench.bind(WOOD))
	add("bench", 54, 36, bench.bind(Color("5f8064")))
	add("lamp", 28, 84, lamp.bind(false))
	add("lamp", 40, 84, lamp.bind(true))
	add("tram_w", 262, 50, tram.bind(Color("e9b93c"), Color("c2473c"), Color("f1ddb0")))
	add("tram_k", 262, 50, tram.bind(Color("f3f0e6"), Color("3f6fae"), Color("d8e2ec")))
	add("tram_p", 262, 50, tram.bind(Color("4f9158"), Color("e6c650"), Color("cfdcaa")))
	add("bus_w", 146, 54, bus.bind(Color("e3b64a"), Color("b8483f")))
	add("bus_k", 146, 54, bus.bind(Color("eeeae0"), Color("4a78b2")))
	add("bus_p", 146, 54, bus.bind(Color("f0ecd8"), Color("5c9a5e")))
	for c: String in ["5a7d8c", "a4574a"]: add("bicycle", 48, 36, bicycle.bind(Color(c)))
	for c: String in ["c65a50", "5f9468", "5f85ad", "d9a548"]: add("stall", 78, 72, stall.bind(Color(c)))
	for c: String in ["cf6a5a", "eadfc2", "7ea08a"]: add("parasol", 72, 70, parasol.bind(Color(c)))
	for k in 2: add("statue", 48, 88, statue.bind(k))
	for k in 3: add("pigeon", 24, 18, pigeon.bind(k))
	for k in 8: add("person", 26, 40, func(): shade(1, 15, 9, 4); person(0, 16, 1.0, k))
	add("couple", 44, 42, func(): shade(1, 16, 18, 5); person(-8, 17, 1.0, 11); person(9, 16, 0.96, 5))
	add("cart", 74, 70, cart)
	add("carriage", 134, 76, carriage)
	for k in 2: add("goat", 44, 42, goat.bind(k))
	add("picnic", 74, 56, picnic)
	for c: String in ["a9754a", "7f8f6a"]: add("rowboat", 84, 44, rowboat.bind(Color(c)))
	for c: String in ["f3ead6", "d9a07c"]: add("sailboat", 78, 100, sailboat.bind(Color(c)))
	add("barge", 236, 76, barge.bind(0))
	add("barge", 236, 76, barge.bind(1))
	for k in 2: add("swan", 44, 38, swan.bind(k))
	for k in 3: add("duck", 28, 22, duck.bind(k))
	add("hut", 68, 78, hut)
	for k in 4: add("flag", 48, 82, flag.bind(k))
	for k in 3: add("crowd", 176, 92, crowd)
	for c: String in ["d08a4a", "7a9a68", "8a7bab", "c7b98f"]: add("tent", 82, 62, tent.bind(Color(c)))
	for c: String in ["c98a5a", "7f9fae"]: add("camper", 124, 74, camper.bind(Color(c)))
	for k in 4: add("board", 156, 54, board.bind(k))
	add("tyres", 48, 54, tyres.bind(1))
	add("tyres", 84, 56, tyres.bind(2))
	for k in 2: add("hay", [58, 84][k], [44, 62][k], hay.bind(k))
	add("tvtower", 74, 130, tvtower)
	add("marquee", 130, 96, marquee)

# ---------------------------------------------------------------- plants
func blobs(x: float, y: float, r: float, sy: float, n: int) -> Array:
	var out := [Vector3(x, y, r * 0.66)]
	var ph := g.randf() * TAU
	for i in n:
		var a := ph + TAU * i / n + g.randf_range(-0.15, 0.15)
		out.append(Vector3(x + cos(a) * r * 0.62, y + sin(a) * r * 0.62 * sy, r * g.randf_range(0.34, 0.44)))
	return out

func foliage(x: float, y: float, r: float, c: Color, sy := 0.9, n := 8) -> void:
	ink = LEAFINK if c.g > c.r else INK
	var bl := blobs(x, y, r, sy, n)
	var hull := PackedVector2Array()
	for b: Vector3 in bl:
		var e := ell(b.x, b.y, b.z, b.z * lerpf(1.0, sy, 0.6), 22)
		if hull.is_empty():
			hull = e
		else:
			var m := Geometry2D.merge_polygons(hull, e)
			if m.size() > 0:
				hull = m[0]
	PV(hull, c.darkened(0.24), true, 0.0)
	for b: Vector3 in bl:   # lit upper left of every clump
		D(b.x - b.z * 0.12, b.y - b.z * 0.16, b.z * 0.84, c)
	for b: Vector3 in bl:
		if b.x + b.y * 1.3 < x + y * 1.3 + r * 0.3:
			D(b.x - b.z * 0.26, b.y - b.z * 0.34, b.z * 0.5, c.lightened(0.13))
	for i in int(r * 0.55):   # leaf dabs
		var a := g.randf() * TAU
		var d := sqrt(g.randf()) * r * 0.78
		var p := Vector2(x + cos(a) * d, y + sin(a) * d * sy)
		var up := p.x + p.y * 1.3 < x + y * 1.3 + g.randf_range(-0.5, 0.5) * r
		var s := g.randf_range(2.0, 3.4)
		L([p.x - s, p.y + s * 0.4, p.x, p.y - s * 0.4, p.x + s, p.y + s * 0.3], c.lightened(0.27) if up else c.darkened(0.3), 1.5)
	ink = INK

func trunk(x: float, y0: float, y1: float, w: float, c := Color("7a5840")) -> void:
	P([x - w * 0.8, y1, x - w * 0.5, y0, x + w * 0.5, y0, x + w * 0.8, y1], c)
	L([x + w * 0.25, y0, x + w * 0.42, y1 - 1], c.darkened(0.25), w * 0.35)

func tree(r: float, c: Color) -> void:
	shade(r * 0.08, r * 0.98, r * 0.95, r * 0.3, 0.42)
	trunk(0, r * 0.4, r * 1.06, r * 0.17)
	foliage(0, -r * 0.16, r, c, 0.92, 8 if r > 30 else 6)
	if c.r > 0.85 and c.g > 0.6 and c.b > 0.6:
		for i in 26:
			var a := g.randf() * TAU
			var d := sqrt(g.randf()) * r * 0.8
			D(cos(a) * d, -r * 0.16 + sin(a) * d * 0.9, 1.7, Color("fff6f2"))

func fir(s: float, c: Color) -> void:
	ink = LEAFINK
	shade(3 * s, 48 * s, 32 * s, 9 * s, 0.42)
	trunk(0, 36 * s, 50 * s, 7 * s)
	for k in 4:   # bottom tier first
		var y := (40.0 - k * 22.0) * s
		var w := (34.0 - k * 6.6) * s
		var h := (36.0 - k * 1.5) * s
		var a := [0.0, y - h]
		var under := []
		var n := 5
		for i in n + 1:
			var x := w * (1.0 - 2.0 * i / n)
			a.append_array([x, y + (0.0 if i % 1 == 0 else 0.0) + absf(x) * -0.12])
			if i < n:
				a.append_array([x - w / n, y + 5.0 * s - absf(x - w / n) * 0.12])
		P(a, c.darkened(0.05 * (3 - k)))
		P([0, y - h + 3 * s, -w * 0.1, y - 1 * s, -w * 0.78, y - 4 * s], c.lightened(0.15 - 0.02 * (3 - k)), false, 0.0)
		L([w * 0.2, y - 6 * s, w * 0.42, y - 4 * s], c.darkened(0.3), 1.6)
	ink = INK

func birch() -> void:
	shade(3, 50, 28, 8, 0.4)
	P([-4, 52, -2.6, -10, 2.6, -10, 4, 52], Color("ece6d8"))
	for k in 6:
		var y := 46.0 - k * 7.5
		L([-3.0 if k % 2 == 0 else 0.0, y, 0.6 if k % 2 == 0 else 3.4, y - 1], Color("4a4440"), 1.8)
	var c := vary(Color("9ab25c"), 0.02)
	foliage(0, -12, 24, c.darkened(0.06), 1.25, 7)
	foliage(-1, -31, 18, c, 1.1, 6)

func poplar() -> void:
	shade(2, 58, 20, 7, 0.42)
	trunk(0, 40, 61, 6)
	var c := vary(Color("6d9150"), 0.015)
	ink = LEAFINK
	var p := PackedVector2Array()
	for i in 40:
		var a := TAU * i / 40
		var y := sin(a)
		p.append(Vector2(cos(a) * 19.0 * (0.8 + 0.25 * y) + sin(i * 2.4) * 1.6, -6 + y * 55.0))
	PV(p, c.darkened(0.24), true, 0.0)
	for k in 9:
		var y := 36.0 - k * 10.5
		var w := 15.0 * (1.0 - absf(k - 2.5) * 0.085)
		PV(ell(-2, y, w, 9.5), c.lightened(0.012 * k), false, 0.0)
	for k in 26:
		var y := g.randf_range(-54, 38)
		var x := g.randf_range(-12, 12) * (1.0 - absf(y - 12) / 110.0)
		L([x - 1.6, y + 3, x, y - 3], c.lightened(0.25) if x < 1 else c.darkened(0.28), 1.6)
	ink = INK

func willow() -> void:
	shade(3, 47, 46, 12, 0.42)
	trunk(0, 0, 51, 10)
	var c := vary(Color("93aa57"), 0.015)
	foliage(0, -14, 46, c.darkened(0.08), 0.72, 9)
	ink = LEAFINK
	for i in 13:
		var x := -48.0 + i * 8.0
		var len := g.randf_range(26, 44) * (1.0 - absf(x) / 180.0)
		var y := -6.0 - (48.0 - absf(x)) * 0.12
		P([x - 4.5, y, x + 4.5, y, x + 3.0 + x * 0.05, y + len * 0.7, x + x * 0.06, y + len, x - 3.0 + x * 0.05, y + len * 0.7], c if i % 2 == 0 else c.darkened(0.1), true, 0.0)
		L([x - 1.5, y, x - 1 + x * 0.05, y + len * 0.7], c.lightened(0.2), 1.6)
	foliage(0, -24, 32, c, 0.7, 7)
	ink = INK

func bush(c: Color, bloom: Variant) -> void:
	shade(1, 13, 27, 9, 0.4)
	foliage(-9, 0, 16, c.darkened(0.04), 0.9, 6)
	foliage(9, 2, 17, c, 0.88, 6)
	if bloom is Color:
		for i in 16:
			var x := g.randf_range(-21, 22)
			D(x, g.randf_range(-11, 10), 2.4, bloom)
			D(x, g.randf_range(-11, 10), 1.6, (bloom as Color).lightened(0.4))

func hedge() -> void:
	ink = LEAFINK
	shade_box(-42, -5, 45, 15, 6)
	var c := vary(Color("5d8a4c"), 0.02)
	B(-41, -10, 41, 11, c.darkened(0.2), true, 0.0, 6)
	B(-41, -12, 41, 1, c, true, 0.0, 6)
	for i in 34:
		var x := g.randf_range(-36, 36)
		var y := g.randf_range(-9, 8)
		L([x - 2, y + 1, x, y - 1, x + 2, y + 1], c.lightened(0.22) if y < 0 else c.darkened(0.32), 1.5)
	ink = INK

func blade(x: float, y: float, dx: float, h: float, w: float, c: Color) -> void:
	P([x - w, y, x + dx * 0.4 - w * 0.6, y - h * 0.6, x + dx, y - h, x + dx * 0.4 + w * 0.6, y - h * 0.55, x + w, y], c, false, 0.0)

const GRASSES := ["7d9f4e", "6b9150", "92a958", "5f8549"]
func tuft(k: int) -> void:
	shade(0, 8, 12, 3.5, 0.2)
	var c := Color(GRASSES[k % 4])
	var n := 5 + k % 3
	for i in n:
		var u := (i + 0.5) / n * 2.0 - 1.0
		blade(u * 7.0, 9, u * 7.0 + g.randf_range(-1.5, 1.5), g.randf_range(12, 18) * (1.15 - absf(u) * 0.45), 1.9, c.darkened(0.22) if i % 2 == 0 else c)
	blade(1, 9, 2, 13, 1.6, c.lightened(0.18))

func tallgrass(k: int) -> void:
	shade(0, 12, 30, 5, 0.2)
	var c := Color(GRASSES[k % 4])
	for i in 22:
		var x := g.randf_range(-28, 28)
		blade(x, 13 - absf(x) * 0.08, g.randf_range(-6, 6), g.randf_range(11, 25) * (1.0 - absf(x) / 60.0), 2.0, [c.darkened(0.22), c, c.lightened(0.14)][i % 3])

func flowers(col: String) -> void:
	shade(0, 9, 14, 4, 0.16)
	for i in 6:
		blade(-10 + i * 4, 10, g.randf_range(-3, 3), 9, 1.5, Color("6f9450"))
	for i in 6:
		var x := -13.0 + i * 5.2 + g.randf_range(-1, 1)
		var y := g.randf_range(-9, 5)
		L([x, y, x * 0.8, y + 7], Color("5f8549"), 1.3)
		for a in 5:
			D(x + cos(TAU * a / 5) * 2.3, y + sin(TAU * a / 5) * 2.3, 1.9, Color(col))
		D(x, y, 1.5, Color("e6b93f") if col != "e8c64b" else Color("a8702c"))

func clover() -> void:
	for i in 9:
		var x := g.randf_range(-11, 11)
		var y := g.randf_range(-7, 7)
		for a in 3:
			D(x + cos(TAU * a / 3 - 0.5) * 2.4, y + sin(TAU * a / 3 - 0.5) * 2.4, 2.3, Color("6d9a55") if i % 2 == 0 else Color("7dab60"))
		D(x, y, 0.9, Color("a9c98a"))

func flowerbed(k: int) -> void:
	shade(1, 6, 40, 20, 0.35)
	E(0, 3, 38, 20, STONE.darkened(0.12))
	E(0, 0, 38, 20, STONE)
	E(0, 0, 32, 15.5, Color("7b5b43"), false)
	var pal: Array = [["d9636a", "f4e6d0"], ["e9c04e", "9480bf"], ["e59b9f", "e8bf55"]][k]
	for ring in 3:
		var rr: float = [1.0, 0.62, 0.22][ring]
		var n: int = [16, 10, 4][ring]
		for i in n:
			var p := Vector2(cos(TAU * i / n) * 27 * rr, sin(TAU * i / n) * 12 * rr)
			D(p.x, p.y + 1.5, 3.4, Color("5f8a4c"))
			D(p.x, p.y - 1, 2.9, Color(pal[ring % 2]))
			D(p.x - 0.6, p.y - 1.6, 1.0, Color(pal[ring % 2]).lightened(0.45))

func rock(w: float, h: float) -> void:
	var a := w * 0.5 - 5
	var b := h * 0.5 - 4
	shade(1, b * 0.65, a * 1.08, b * 0.6, 0.4)
	var c := vary(Color("a8a49a"), 0.02)
	P([-a, b * 0.6, -a * 0.8, -b * 0.35, -a * 0.25, -b * 0.95, a * 0.45, -b * 0.8, a * 0.95, 0, a * 0.85, b * 0.75, 0, b * 0.95], c)
	P([-a * 0.8, -b * 0.3, -a * 0.25, -b * 0.9, a * 0.42, -b * 0.75, a * 0.1, -b * 0.1, -a * 0.5, b * 0.05], c.lightened(0.24), false, 0.0)
	P([a * 0.1, -b * 0.1, a * 0.42, -b * 0.75, a * 0.9, 0, a * 0.8, b * 0.7, a * 0.25, b * 0.85], c.darkened(0.16), false, 0.0)
	E(-a * 0.5, b * 0.62, a * 0.3, b * 0.2, Color("7f9a5a"), false, 0.0)

func mushroom(k: int) -> void:
	shade(1, 9, 10, 3, 0.35)
	var c: Color = [Color("bd5346"), Color("a9805a")][k]
	for m: Array in [[-3.0, 9.0, 1.0], [6.0, 10.0, 0.6]]:
		var s: float = m[2]
		P([m[0] - 2.6 * s, m[1], m[0] - 2 * s, m[1] - 9 * s, m[0] + 2 * s, m[1] - 9 * s, m[0] + 2.6 * s, m[1]], Color("efe3cc"))
		P([m[0] - 8 * s, m[1] - 8 * s, m[0] - 6.5 * s, m[1] - 14 * s, m[0], m[1] - 17.5 * s, m[0] + 6.5 * s, m[1] - 14 * s, m[0] + 8 * s, m[1] - 8 * s], c)
		for d: Array in [[-3.5, -12], [1.5, -14.5], [4, -10.5]]:
			D(m[0] + d[0] * s, m[1] + d[1] * s, 1.4 * s, Color("f8efdf"))

func stump() -> void:
	shade(1, 9, 19, 6, 0.4)
	P([-16, 11, -13, -5, 13, -5, 16, 11, 5, 9, -4, 12], Color("86603f"))
	E(0, -5, 13, 6.5, Color("d9b685"))
	E(0, -5, 8, 3.8, Color("c49a68"), false)
	E(0, -5, 3.5, 1.6, Color("d9b685"), false)

func wood_log() -> void:
	shade(1, 9, 36, 8, 0.4)
	B(-32, -8, 26, 10, Color("8a6343"), true, 1.2, 5)
	L([-26, -2, 10, -3], Color("6d4c34"), 1.6)
	L([-18, 4, 18, 4], Color("6d4c34"), 1.6)
	E(27, 1, 6, 9.5, Color("d9b685"))
	E(27, 1, 3, 5, Color("bf9563"), false)
	E(-12, -8, 9, 2.6, Color("7c9a58"), false, 0.0)

func reeds() -> void:
	ci.draw_colored_polygon(ell(0, 21, 20, 5), Color(0.08, 0.2, 0.3, 0.18))
	var c := vary(Color("84a05a"), 0.02)
	for i in 13:
		var x := g.randf_range(-17, 17)
		blade(x, 22, g.randf_range(-7, 7), g.randf_range(20, 40), 1.9, c.darkened(0.2) if i % 2 == 0 else c.lightened(0.05))
	for i in 4:
		var x := -12.0 + i * 8.0 + g.randf_range(-2, 2)
		var y := g.randf_range(-20, -8)
		L([x * 0.8, 21, x, y], Color("6c8449"), 1.5)
		L([x, y, x + 0.3, y - 10], Color("7c5236"), 4.4)

func lilies(k: int) -> void:
	for l: Array in [[-15, -4, 13], [12, -8, 10], [6, 9, 12], [-13, 11, 7]]:
		var p := PackedVector2Array([Vector2(l[0], l[1])])
		var ph := g.randf() * TAU
		for i in 19:
			var a := ph + 0.3 + (TAU - 0.6) * i / 18.0
			p.append(Vector2(l[0] + cos(a) * l[2], l[1] + sin(a) * l[2] * 0.68))
		ci.draw_colored_polygon(ell(l[0] + 1, l[1] + 3, l[2], l[2] * 0.68), Color(0.05, 0.2, 0.32, 0.2))
		ink = LEAFINK
		PV(p, vary(Color("74a262"), 0.02), false, 1.1)
		L([l[0], l[1], l[0] - cos(ph) * l[2] * 0.7, l[1] - sin(ph) * l[2] * 0.45], Color("9dc083"), 1.3)
		ink = INK
	for f: Array in [[-15, -6], [7, 7]].slice(0, 1 + k % 2):
		var c: Color = [Color("eebfcb"), Color("f8f1e6"), Color("e9c9dc")][k]
		for i in 7:
			PV(ell(f[0] + cos(TAU * i / 7) * 3.8, f[1] + sin(TAU * i / 7) * 2.8, 3.6, 2, 12, TAU * i / 7), c, false, 0.6)
		D(f[0], f[1], 2, Color("e9b844"))

# ---------------------------------------------------------------- street life
func bench(c: Color) -> void:
	shade(1, 11, 25, 5, 0.4)
	for x: float in [-18, 18]:
		L([x, -8, x, 13], Color("4d4a4c"), 3.4, true)
	for k in 2: B(-23, -11 + k * 6, 23, -7 + k * 6, c.lightened(0.08))
	P([-23, 3, 23, 3, 25, 9, -25, 9], c)
	L([-24, 6, 24, 6], c.darkened(0.3), 1.1)

func lamp(two: bool) -> void:
	shade(2, 36, 9, 3.4, 0.4)
	var c := Color("41524e")
	P([-5, 38, -3, 31, 3, 31, 5, 38], c)
	L([0, 32, 0, -20 if not two else -26], c, 3.0, true)
	if two:
		L([-12, -18, -10, -25, 0, -27, 10, -25, 12, -18], c, 2.6, true)
	for x: float in ([-12.0, 12.0] if two else [0.0]):
		var y := -17.0 if two else -21.0
		ci.draw_circle(Vector2(x, y - 6), 7.8 if two else 12.0, Color(1, 0.9, 0.6, 0.18))
		P([x - 4, y, x - 5.5, y - 10, x + 5.5, y - 10, x + 4, y], Color("f7e2a4"))
		P([x - 7, y - 10, x, y - 15, x + 7, y - 10], c)

## Seen from above, driving to the right.
func tram(c: Color, band: Color, roof: Color) -> void:
	shade_box(-125, -15, 128, 23, 6)
	for k in 3:
		var x0: float = [-124.0, -41.0, 43.0][k]
		var x1: float = [-43.0, 41.0, 124.0][k]
		if k > 0: B(x0 - 6, -11, x0 + 4, 11, Color("55504e"))
		var p := rbox(x0, -16, x1, 16, 4)
		if k != 1:   # tapered ends
			for i in p.size():
				var over: float = maxf(0.0, absf(p[i].x) - 106.0) / 18.0
				p[i].y *= 1.0 - over * 0.3
		PV(p, band)
		B(x0 + (9 if k == 0 else 4), -12, x1 - (9 if k == 2 else 4), 12, c, false, 0.0, 3)
		B(x0 + 14, -6.5, x1 - 14, 6.5, roof, false, 1.0, 2)
		for i in 3: L([x0 + 24 + i * 15, -5, x0 + 24 + i * 15, 5], roof.darkened(0.22), 1.6)
	P([112, -9, 119, -7.5, 119, 7.5, 112, 9], GLASS.darkened(0.2), false)
	P([-112, -9, -119, -7.5, -119, 7.5, -112, 9], GLASS.darkened(0.2), false)
	for y: float in [-9, 9]: D(122, y, 1.7, Color("fff3c0"))
	L([-10, 0, 0, -9, 10, 0, 0, 9, -10, 0], Color("4a4648"), 2.0)
	L([0, -14, 0, 14], Color("4a4648"), 2.4)

func bus(c: Color, band: Color) -> void:
	shade_box(-66, -17, 69, 25, 6)
	for x: float in [-42, 42]:
		for y: float in [-19, 19]: B(x - 8, y - 3, x + 8, y + 3, Color("35322f"))
	B(-65, -19, 65, 19, band, true, 1.2, 6)
	B(-61, -15, 56, 15, c, false, 0.0, 4)
	P([57, -14, 63, -12, 63, 12, 57, 14], GLASS.darkened(0.2), false)
	B(-44, -9, -16, 9, c.darkened(0.13), false, 1.0, 3)
	B(4, -8, 26, 8, c.darkened(0.13), false, 1.0, 3)
	for i in 4: L([-39 + i * 6, -6, -39 + i * 6, 6], c.darkened(0.35), 1.5)
	for y: float in [-14, 14]: D(63.5, y, 1.8, Color("fff3c0"))

func bicycle(c: Color) -> void:
	shade(0, 13, 20, 4, 0.35)
	for x: float in [-12, 12]:
		var ring := Array()
		for i in 21: ring.append_array([x + cos(TAU * i / 20) * 8, 5 + sin(TAU * i / 20) * 8])
		L(ring, INK, 2.2)
		D(x, 5, 1.6, INK)
	L([-12, 5, -5, -6, 8, -6, 0, 6, -12, 5], c, 2.6)
	L([0, 6, -6, -9], c, 2.6)
	L([12, 5, 7, -11, 11, -13], c, 2.6)
	L([-10, -10, -2, -10], INK, 3.2)

func awning(x0: float, x1: float, y0: float, y1: float, lean: float, c: Color, n: int) -> void:
	var w := (x1 - x0) / n
	P([x0 + lean, y0, x1 - lean, y0, x1, y1, x0, y1], WHITE)
	for i in n:
		var a := x0 + i * w
		var col := c if i % 2 == 0 else WHITE
		var ta := lerpf(x0 + lean, x1 - lean, float(i) / n)
		var tb := lerpf(x0 + lean, x1 - lean, float(i + 1) / n)
		P([ta, y0, tb, y0, a + w, y1, a, y1], col, false, 0.0)
		var hem := PackedVector2Array([Vector2(a, y1)])
		for k in 7: hem.append(Vector2(a + w * 0.5 - cos(PI * k / 6) * w * 0.5, y1 + sin(PI * k / 6) * 5.0))
		hem.append(Vector2(a + w, y1))
		PV(hem, col.darkened(0.1), true, 0.8)

func stall(c: Color) -> void:
	shade(2, 27, 36, 7, 0.42)
	for x: float in [-29, 29]: L([x, -6, x, 28], WOOD.darkened(0.2), 3.4, true)
	B(-30, -4, 30, 8, Color("5d463a"), true)
	B(-32, 11, 32, 28, WOOD)
	P([-32, 11, -28, 4, 28, 4, 32, 11], WOOD.lightened(0.25))
	for k in 3: L([-31, 16 + k * 4, 31, 16 + k * 4], WOOD.darkened(0.22), 1.1)
	var goods := [Color("cf6b4a"), Color("d9b04a"), Color("7ea45a"), Color("b0587a"), Color("e8d3a0")]
	for i in 11: D(-25 + i * 5, 6.5 - (i % 2) * 2.0, 3.0, goods[(i / 2 + int(c.r * 10)) % 5])
	awning(-35, 35, -28, -9, 6, c, 7)

func parasol(c: Color) -> void:
	shade(2, 20, 32, 10, 0.4)
	for p: Array in [[-25, 12], [25, 12], [-12, 25], [13, 25]]:
		E(p[0], p[1], 5.5, 4.2, WOOD.lightened(0.15))
	E(0, 13, 14, 7.5, Color("efe6d2"))
	D(-4, 12, 2.2, Color("b5653f"))
	D(5, 14, 2.2, Color("7f9db0"))
	L([0, 12, 0, -10], Color("6b5648"), 2.6, true)
	var n := 8
	var rim := PackedVector2Array()
	for i in n * 4: rim.append(Vector2(cos(TAU * i / (n * 4)) * 30, -8 + sin(TAU * i / (n * 4)) * 15))
	PV(rim, c)
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var m := (a + b) * 0.5
		var col := c if i % 2 == 0 else c.lerp(WHITE, 0.6)
		P([0, -22, cos(a) * 30, -8 + sin(a) * 15, cos(m) * 30, -8 + sin(m) * 15, cos(b) * 30, -8 + sin(b) * 15], col if sin(m) > -0.4 else col.darkened(0.08), false, 0.0)
	D(0, -22, 2.2, INK)

func statue(k: int) -> void:
	shade(2, 34, 20, 6, 0.42)
	var c := Color("7fa294") if k == 0 else Color("a9a092")
	B(-18, 28, 18, 36, STONE.darkened(0.1))
	B(-13, 6, 13, 28, STONE)
	B(6, 7, 13, 28, STONE.darkened(0.15), false, 0.0)
	B(-15, 2, 15, 7, STONE.lightened(0.2))
	B(-7, 13, 5, 20, Color("b39a5c"), false, 0.9)
	P([-8, 2, -6, -14, -7, -22, 7, -22, 7, -12, 9, 2], c)
	P([2, 2, 3, -20, 7, -21, 7, -12, 9, 2], c.darkened(0.2), false, 0.0)
	E(0, -28, 5, 5.8, c)
	if k == 0:
		L([6, -20, 13, -28, 14, -37], c, 4.0, true)
		L([-7, -19, -11, -10, -6, -5], c, 4.0, true)
	else:
		L([-6, -20, -12, -12, -9, -4], c, 4.0, true)
		L([7, -20, 11, -12, 4, -8], c, 4.0, true)
		P([-7, -31, 7, -31, 4, -36, -4, -36], c.darkened(0.1))

func pigeon(k: int) -> void:
	shade(0, 5.5, 8, 2.2, 0.3)
	var c: Color = [Color("8f97a5"), Color("a9adb5"), Color("736f7c")][k]
	P([-10, 1, -4, -3, 4, -3, 6, 1, 2, 5, -4, 4], c, true, 0.8)
	P([-9, 0.5, -3, -2, 2, 0, -3, 2.6], c.darkened(0.25), false, 0.0)
	E(6, -4.5 if k != 1 else 1.5, 2.8, 2.6, Color("5f7a80"), true, 0.8)
	L([8.5, -4 if k != 1 else 2.4, 11, -3.4 if k != 1 else 4], Color("d99a4a"), 1.6)

func person(x: float, y: float, s: float, k: int) -> void:
	var shirts := ["c9685a", "6e8fae", "d8b25c", "7d9c6c", "93799f", "e6dcc8", "b0785a", "5d6f7e"]
	var hair := ["5a3d2c", "2f2826", "c79a55", "8a5a38", "b9b2a8"]
	var skin: Color = [Color("ecc4a0"), Color("dba781"), Color("a97650")][k % 3]
	var c := Color(shirts[k % 8])
	if k % 4 == 1:   # skirt
		P([x - 5 * s, y - 10 * s, x + 5 * s, y - 10 * s, x + 7 * s, y - 3 * s, x - 7 * s, y - 3 * s], c.darkened(0.25), true, 0.8)
	else:
		B(x - 4.4 * s, y - 10 * s, x - 0.5 * s, y, Color("54586a") if k % 2 == 0 else Color("7b6450"), true, 0.8)
		B(x + 0.5 * s, y - 10 * s, x + 4.4 * s, y, Color("4c5060") if k % 2 == 0 else Color("705b48"), true, 0.8)
	P([x - 6.4 * s, y - 9 * s, x - 5.4 * s, y - 20 * s, x + 5.4 * s, y - 20 * s, x + 6.4 * s, y - 9 * s], c, true, 0.8)
	E(x, y - 25 * s, 5.2 * s, 5.4 * s, skin, true, 0.8)
	for e: float in [-2.0, 2.0]: D(x + e * s, y - 24.4 * s, 0.75 * s, INK)
	var hc := Color(hair[k % 5])
	P([x - 5.4 * s, y - 25 * s, x - 4.6 * s, y - 29.6 * s, x, y - 31.6 * s, x + 4.6 * s, y - 29.6 * s, x + 5.4 * s, y - 25 * s, x + 2 * s, y - 27.6 * s, x - 3 * s, y - 27.6 * s], hc, true, 0.0)
	if k % 5 == 2:
		B(x + 5 * s, y - 13 * s, x + 11 * s, y - 6 * s, Color("a9704a"), true, 0.8)

## Kraków's blue pretzel cart.
func cart() -> void:
	shade(2, 25, 30, 6, 0.42)
	var c := Color("4f7eb0")
	for x: float in [-15, 15]:
		E(x, 21, 7.5, 7.5, Color("4b4442"))
		D(x, 21, 3, Color("c9c0b0"))
	B(-28, 4, 28, 19, c)
	B(-28, 4, 28, 8, c.lightened(0.22), false, 0.0)
	B(-24, -13, 24, 4, Color("dcecf0"))
	for r in 2:
		for i in 5:
			var ring := Array()
			for a in 13: ring.append_array([-18 + i * 9 + cos(TAU * a / 12) * 3.2, -8 + r * 7.5 + sin(TAU * a / 12) * 3.0])
			L(ring, Color("a9672f"), 2.7)
	for x: float in [-26, 26]: L([x, 4, x, -16], WOOD, 2.6, true)
	awning(-32, 32, -28, -15, 6, c, 7)
	T("OBWARZANKI", 16, 8, WHITE, 60)

## Kraków's horse-drawn carriage.
func carriage() -> void:
	shade(0, 29, 58, 6, 0.42)
	var h := Color("f1ebdf")
	for x: float in [18, 26, 44, 51]:
		L([x, 8, x + (1 if x > 40 else -1), 29], h.darkened(0.12), 4.0, true)
	P([14, -6, 28, -8, 44, -7, 52, -22, 57, -28, 64, -18, 60, -14, 56, -12, 52, 6, 40, 12, 20, 11], h)
	P([44, -8, 51, -23, 56, -29, 52, -29, 46, -20, 41, -9], Color("cbb79a"), false, 0.8)
	D(58, -21, 1.3, INK)
	P([14, -5, 8, 6, 10, 14, 15, 4], Color("cbb79a"))
	L([-6, 6, 40, 2], WOOD.darkened(0.2), 2.4)
	L([53, -8, 58, -30], RED, 1.8)
	D(56, -32, 2.6, RED)
	P([-54, -6, -44, 8, -20, 12, -6, 8, -4, -6, -18, -4, -30, 0, -40, -10], Color("4a4a56"))
	P([-54, -6, -50, -27, -34, -30, -40, -10], Color("37353d"))
	P([-38, -9, -28, -2, -20, -4, -22, -9], Color("a8463c"))
	person(-14, -2, 0.9, 1)
	for w: Array in [[-42, 17, 12], [-12, 20, 9]]:
		var ring := Array()
		for i in 25: ring.append_array([w[0] + cos(TAU * i / 24) * w[2], w[1] + sin(TAU * i / 24) * w[2]])
		L(ring, Color("c79a4a"), 2.6, true)
		for i in 4: L([w[0] - cos(PI * i / 4) * w[2], w[1] - sin(PI * i / 4) * w[2], w[0] + cos(PI * i / 4) * w[2], w[1] + sin(PI * i / 4) * w[2]], Color("c79a4a"), 1.3)

func goat(k: int) -> void:
	shade(0, 16, 16, 4, 0.4)
	var c := Color("f0e9da") if k == 0 else Color("b48f6c")
	for x: float in [-9, -5, 5, 9]: L([x, 4, x, 16], c.darkened(0.2), 2.8, true)
	E(-1, 0, 13.5, 8, c)
	P([8, -2, 11, -13, 18, -12, 20, -6, 15, -4, 13, 3], c)
	L([12, -13, 9, -19, 5, -19], Color("8a7a66"), 2.4, true)
	L([15, -13, 14, -19, 11, -21], Color("8a7a66"), 2.4, true)
	D(15.5, -9.5, 1.2, INK)
	L([17, -5, 17, -1], c.darkened(0.15), 2)
	L([-14, -3, -17, -7], c, 3, true)

func picnic() -> void:
	shade(1, 5, 34, 18, 0.25)
	P([-32, 6, -14, -16, 32, -8, 15, 18], Color("f1e7d6"))
	for k in 4:
		var u := (k + 0.5) / 4.0
		var a := Vector2(-32, 6).lerp(Vector2(-14, -16), u)
		var b := Vector2(15, 18).lerp(Vector2(32, -8), u)
		L([a.x, a.y, b.x, b.y], Color(0.78, 0.33, 0.3, 0.5), 3.2)
		a = Vector2(-32, 6).lerp(Vector2(15, 18), u)
		b = Vector2(-14, -16).lerp(Vector2(32, -8), u)
		L([a.x, a.y, b.x, b.y], Color(0.78, 0.33, 0.3, 0.5), 4.5)
	B(-10, -10, 8, 3, Color("b98a55"), true, 1.2, 2)
	L([-8, -10, -4, -17, 3, -17, 6, -10], Color("8f6539"), 2.2)
	E(17, 2, 5, 3.4, WHITE)
	D(17, 1.5, 2, Color("cf6b4a"))

# ---------------------------------------------------------------- on the water
func ripple(x: float, y: float, rx: float, ry: float) -> void:
	ci.draw_colored_polygon(ell(x, y, rx, ry), Color(0.05, 0.2, 0.35, 0.2))
	ci.draw_arc(Vector2.ZERO, 0.1, 0, 1, 3, Color.TRANSPARENT)
	var p := ell(x, y, rx * 1.04, ry * 1.1, 36)
	ci.draw_polyline(p.slice(3, 16), Color(1, 1, 1, 0.55), 1.8)
	ci.draw_polyline(p.slice(20, 32), Color(1, 1, 1, 0.35), 1.6)

func rowboat(c: Color) -> void:
	ripple(0, 4, 38, 15)
	var hull := []
	for i in 21: hull.append_array([-35 + i * 3.5, -12 * sin(PI * clampf(i / 20.0 * 0.9 + 0.1, 0, 1)) + 1])
	for i in range(20, -1, -1): hull.append_array([-35 + i * 3.5, 12 * sin(PI * clampf(i / 20.0 * 0.9 + 0.1, 0, 1)) + 1])
	P(hull, c)
	var inner := []
	for i in hull.size(): inner.append(hull[i] * 0.8 + (0.2 if i % 2 == 1 else -0.6))
	P(inner, c.darkened(0.35), false, 0.8)
	for x: float in [-18, 0, 15]: B(x - 3, -10 if x < 10 else -7, x + 3, 12 if x < 10 else 9, c.lightened(0.28), false, 0.9)
	L([2, -9, 14, -19], Color("d8bd92"), 2.6, true)
	L([2, 11, 14, 19], Color("d8bd92"), 2.6, true)

func sailboat(c: Color) -> void:
	ripple(0, 38, 34, 8)
	P([-30, 26, 32, 24, 24, 38, -22, 39], Color("8d5f42"))
	P([-30, 26, 32, 24, 30, 28, -28, 30], Color("e9dcc2"), false, 0.0)
	L([-2, 26, -2, -45], Color("7c5b41"), 3.0, true)
	P([1, -42, 1, 19, 29, 18, 18, -10], c)
	P([-5, -36, -5, 19, -24, 20], c.darkened(0.08))
	for k in 3: L([2, -20 + k * 14, 13 + k * 5.5, -19 + k * 14], c.darkened(0.2), 1.1)
	P([-2, -45, 9, -42, -2, -39], RED)

func barge(k: int) -> void:
	ripple(0, 5, 114, 30)
	P([-110, -20, 82, -24, 112, 0, 82, 24, -110, 20, -114, 0], Color("5d5a5c") if k == 0 else Color("6d4c3c"))
	P([-104, -14, 80, -18, 101, 0, 80, 18, -104, 14], Color("a78f73"), false)
	B(-46, -13, 72, 13, Color("6b5745"), false)
	if k == 0:   # sand
		for i in 4:
			E(-30 + i * 29, 0, 17, 11.5, Color("d9bd84"), false, 1.0)
			E(-33 + i * 29, -3, 9, 5, Color("ead3a0"), false, 0.0)
	else:        # crates and barrels
		var cols := [Color("c08d5a"), Color("8fa3a8"), Color("b9705a"), Color("a9a26a")]
		for i in 5:
			B(-43 + i * 23, -11, -23 + i * 23, 11, cols[i % 4], false)
			L([-41 + i * 23, -9, -25 + i * 23, 9], cols[i % 4].darkened(0.25), 1.6)
	B(-98, -13, -56, 13, WHITE)
	B(-94, -10, -64, 10, Color("d6cdbb"), false, 1.0, 2)
	B(-62, -11, -57, 11, GLASS, false)
	D(-84, 0, 4.4, INK)
	D(-84, 0, 2.6, Color("8c8580"))
	D(94, 0, 2.6, INK)

func swan(k: int) -> void:
	ripple(0, 10, 17, 5)
	P([-17, 3, -19, -4, -9, -3, 4, -3, 10, 3, 6, 11, -8, 12], WHITE)
	P([-16, 1, -7, -3, 3, 1, -5, 6], Color("d9d6cf"), false, 0.8)
	L([7, 5, 11, -1, 8, -9, 11, -13] if k == 0 else [7, 5, 12, 0, 12, -7, 15, -10], WHITE, 4.0, true)
	var hx := 12.0 if k == 0 else 15.0
	var hy := -13.0 if k == 0 else -10.0
	D(hx, hy, 3.0, WHITE)
	L([hx + 2, hy, hx + 6.5, hy + 2.6], Color("dc7f3a"), 2.6)
	D(hx + 0.6, hy - 0.8, 0.9, INK)

func duck(k: int) -> void:
	ripple(0, 5, 10, 3)
	var c: Color = [Color("a4917a"), Color("8c6d50"), Color("cbbfa8")][k]
	P([-11, -3, -4, -1, 4, -1, 7, 3, 3, 7, -6, 7], c, true, 0.8)
	P([-6, 1, 1, 0, 3, 3, -3, 4.6], c.darkened(0.25), false, 0.0)
	E(6, -4, 3.7, 3.5, Color("4f8060") if k != 1 else Color("9b7b5a"), true, 0.8)
	L([9, -3.6, 12, -2.6], Color("dba23c"), 2.2)

# ---------------------------------------------------------------- race circuits
func hut() -> void:
	shade(2, 31, 29, 7, 0.42)
	B(-23, -10, 23, 32, Color("ece5d6"))
	B(11, -10, 23, 32, Color("cfc6b4"), false, 0.0)
	B(-18, -5, 8, 9, GLASS)
	L([-17, 6, -8, -4], Color("a9bcc8"), 2)
	B(-5, 13, 8, 32, Color("a36f49"))
	P([-29, -9, -20, -26, 20, -26, 29, -9], Color("cf7d42"))
	P([-24, -13, -18, -24, 18, -24, 21, -18], Color("e29a5c"), false, 0.0)
	L([14, -26, 14, -36], INK, 2)

func flag(k: int) -> void:
	shade(-12, 36, 9, 3, 0.4)
	L([-14, 36, -14, -36], Color("d9d4c8"), 3, true)
	var top := func(x: float) -> float: return -34.0 + sin(x * 0.18) * 3.0
	var cols: Array = [[], ["cf9c43"], ["c25a4e", "f3ecdd"], ["6d92b3", "f3ecdd"]][k]
	var out := []
	for i in 10: out.append_array([-12 + i * 3.6, top.call(i * 3.6)])
	for i in range(9, -1, -1): out.append_array([-12 + i * 3.6, top.call(i * 3.6) + 22])
	P(out, WHITE if k == 0 else Color(cols[0]))
	for i in 9:
		var a := i * 3.6
		var b := a + 3.6
		if k == 0:
			for r in 4:
				if (r + i / 2) % 2 == 0:
					P([-12 + a, top.call(a) + r * 5.5, -12 + b, top.call(b) + r * 5.5, -12 + b, top.call(b) + r * 5.5 + 5.5, -12 + a, top.call(a) + r * 5.5 + 5.5], INK, false, 0.0)
		elif cols.size() > 1:
			P([-12 + a, top.call(a) + 11, -12 + b, top.call(b) + 11, -12 + b, top.call(b) + 22, -12 + a, top.call(a) + 22], Color(cols[1]), false, 0.0)

func crowd() -> void:
	shade(2, 24, 82, 19, 0.35)
	ink = LEAFINK
	E(0, 12, 82, 30, Color("6f9a4c"), true, 0.0)
	E(-3, 6, 74, 23, Color("86ad5a"), false, 0.0)
	ink = INK
	for r in 3:
		var n: int = [7, 9, 8][r]
		for i in n:
			var x := (i - (n - 1) * 0.5) * 15.0 + g.randf_range(-3, 3)
			var y := -3.0 + r * 15.0 + g.randf_range(-2, 2)
			var k := g.randi() % 60
			if g.randf() < 0.16:
				continue
			person(x, y + 5, 0.72, k)
			if g.randf() < 0.22:
				L([x + 4, y - 8, x + 6, y - 24], INK, 1.2)
				B(x + 6, y - 25, x + 15, y - 19, [Color("cf9c43"), Color("c25a4e"), WHITE][k % 3], true, 0.7)

func tent(c: Color) -> void:
	shade(2, 20, 37, 9, 0.4)
	P([-34, 22, -10, -22, 14, -26, 35, 14, 12, 23], c.darkened(0.1))
	P([-34, 22, -10, -22, 12, 23], c)
	P([-10, -22, 14, -26, 35, 14, 12, 23], c.darkened(0.2), false)
	P([-19, 22, -10, -12, 0, 22], Color("4b3f3c"), false)
	P([-19, 22, -10, -12, -13, 22], c.lightened(0.3), false)
	L([-8, -16, 10, 18], c.lightened(0.25), 1.5)
	L([-34, 22, -38, 26], INK, 1.4)
	L([35, 14, 39, 18], INK, 1.4)

func camper(c: Color) -> void:
	shade(2, 27, 57, 7, 0.42)
	P([-54, -26, 32, -26, 42, -5, 53, 0, 55, 22, -54, 22], Color("efe9dc"))
	P([-54, -26, 30, -26, 34, -32, -48, -32], Color("fbf7ee"))
	B(-54, 4, 53, 12, c, false, 0.0)
	P([22, -19, 31, -19, 38, -4, 22, -4], GLASS)
	B(-46, -18, -24, -4, GLASS)
	L([-44, -7, -36, -16], Color("a9bcc8"), 2)
	B(-14, -18, 4, 21, Color("dcd4c4"), false)
	B(-10, -15, 0, -4, GLASS, false)
	awning(-22, 14, -27, -20, 2, c, 6)
	for x: float in [-33, 35]:
		E(x, 22, 9, 9, Color("3b3634"))
		D(x, 22, 4, Color("c9c3b8"))

func board(k: int) -> void:
	shade(2, 20, 74, 5, 0.4)
	for x: float in [-52, 52]: L([x, 10, x, 22], Color("6b6460"), 4, true)
	var bg: Color = [Color("e3b75a"), Color("5f7f94"), Color("efe6d3"), Color("a85a50")][k]
	B(-73, -20, 73, 14, bg, true, 1.2, 3)
	B(-69, -16, 69, 10, bg.lightened(0.12), false, 0.0, 2)
	T(["TURBO TEA", "ZOOOM!", "TINY TYRES", "MEGA MUG"][k], 6, 23, INK if k in [0, 2] else WHITE, 146)

func tyres(n: int) -> void:
	shade(1, 17, 18.0 * n, 6, 0.42)
	for s in n:
		var x := 0.0 if n == 1 else (-17.0 if s == 0 else 18.0)
		var c: Array = [Color("4a4644"), Color("d6cfc2"), Color("4a4644"), Color("b9564b")]
		for k in 4 - s:
			var y := 14.0 - k * 9.0
			E(x, y, 17, 9, c[(k + s) % 4])
			E(x, y - 3.5, 17, 9, (c[(k + s) % 4] as Color).lightened(0.1))
		var ty := 14.0 - (3 - s) * 9.0 - 3.5
		E(x, ty, 9, 4.6, Color("262322"), false)

func hay(k: int) -> void:
	var c := Color("d9b55f")
	for b: Array in ([[0.0, 2.0]] if k == 0 else [[-18.0, 11.0], [18.0, 11.0], [0.0, -9.0]]):
		if k == 0 or b[1] > 0: shade(b[0] + 1, b[1] + 11, 21, 6, 0.38)
	for b: Array in ([[0.0, 2.0]] if k == 0 else [[-18.0, 11.0], [18.0, 11.0], [0.0, -9.0]]):
		var x: float = b[0]
		var y: float = b[1]
		P([x - 18, y - 6, x - 13, y - 13, x + 20, y - 13, x + 16, y - 6], c.lightened(0.22))
		P([x + 16, y - 6, x + 20, y - 13, x + 20, y + 5, x + 16, y + 12], c.darkened(0.22))
		B(x - 18, y - 6, x + 16, y + 12, c)
		for i in 8:
			var sx := x + g.randf_range(-15, 9)
			var sy := y + g.randf_range(-3, 9)
			L([sx, sy, sx + 5, sy + g.randf_range(-1.5, 1.5)], c.darkened(0.2), 1.1)
		for lx: float in [-8, 6]: L([x + lx, y + 12, x + lx, y - 6, x + lx + 4, y - 13], Color("a5603f"), 1.4)

func tvtower() -> void:
	shade(2, 56, 29, 7, 0.42)
	var c := Color("8a96a0")
	for x: float in [-1, 1]: L([x * 26, 58, x * 14, -20], c, 3.4, true)
	for k in 4:
		var y0 := 54.0 - k * 18.0
		var y1 := y0 - 18.0
		var w0 := 14.0 + 12.0 * (y0 + 20) / 78.0
		var w1 := 14.0 + 12.0 * (y1 + 20) / 78.0
		L([-w0, y0, w1, y1], c.darkened(0.15), 1.8)
		L([w0, y0, -w1, y1], c.darkened(0.15), 1.8)
		L([-w1, y1, w1, y1], c, 2.0)
	B(-23, -28, 23, -19, Color("b88a5a"))
	person(-9, -28, 0.95, 6)
	L([9, -28, 9, -40], INK, 2.4)
	B(0, -51, 18, -39, Color("55565e"))
	P([18, -48, 27, -52, 27, -38, 18, -42], Color("3b3b42"))
	D(5, -48, 1.8, Color("d8635a"))
	L([-23, -28, -23, -38, 23, -38], Color("d8c17a"), 1.6)

func marquee() -> void:
	shade(2, 34, 60, 9, 0.42)
	B(-52, 0, 52, 38, Color("efe6d3"))
	for i in 4: L([-34 + i * 22, 2, -34 + i * 22, 37], Color("cfc4ac"), 1.6)
	P([-13, 38, -10, 8, 10, 8, 13, 38], Color("5a4a44"))
	var cols := [Color("f1eadb"), Color("c56f55")]
	P([-60, 2, -30, -30, 30, -30, 60, 2], cols[0])
	for i in 6:
		var a := i / 6.0
		var b := (i + 1) / 6.0
		P([lerpf(-30, 30, a), -30, lerpf(-30, 30, b), -30, lerpf(-60, 60, b), 2, lerpf(-60, 60, a), 2], cols[i % 2], false, 0.0)
	awning(-60, 60, 0, 3, 0, cols[1], 12)
	for x: float in [-30, 30]:
		L([x, -30, x, -42], INK, 1.6)
		P([x, -43, x + 11, -39, x, -35], Color("d9a548"))
