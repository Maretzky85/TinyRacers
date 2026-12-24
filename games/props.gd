extends RefCounted
## More things for the hand-made tables: solid scatter props, big one-off set pieces ("heroes"), flat table
## dressing (decals) and the ground of the kids' room. All static, deterministic, no state kept between calls.
## Inside a _d_<kind>() function everything is in units of r / 100: the capsule is x -100-h .. 100+h, y -100 .. 100.

const SCATTER = {
	breakfast = [["waffles", 1, 125, 135, 0], ["cerealbox", 1, 110, 116, 62], ["butterdish", 2, 80, 88, 44], ["milkjug", 2, 84, 94, 0], ["cheese", 2, 78, 90, 0],
		["napkin", 2, 80, 90, 0], ["tomato", 5, 42, 52, 0], ["saltshaker", 3, 40, 46, 0], ["strawberry", 7, 32, 38, 0], ["cucumber", 6, 32, 38, 0], ["blueberry", 10, 18, 22, 0]],
	workshop = [["carbattery", 1, 105, 112, 50], ["jumpleads", 1, 125, 135, 0], ["rag", 2, 80, 92, 0], ["paintcan", 2, 74, 84, 0], ["pliers", 3, 44, 48, 90],
		["ratchet", 2, 34, 37, 120], ["spraycan", 3, 40, 44, 62], ["wirecoil", 2, 58, 68, 0], ["coilspring", 4, 28, 32, 60], ["washer", 10, 18, 24, 0]],
	christmas = [["pierogi", 2, 125, 140, 0], ["wafer", 1, 90, 96, 40], ["snowglobe", 1, 88, 96, 0], ["kompot", 2, 66, 76, 0], ["poppyroll", 3, 58, 64, 40],
		["holly", 5, 50, 60, 0], ["pinecone", 6, 38, 46, 14], ["bell", 5, 38, 46, 0], ["hazelnut", 10, 19, 23, 0]],
	desk = [["raspi", 2, 74, 82, 36], ["phone", 1, 60, 64, 62], ["cactus", 2, 62, 74, 0], ["breadboard", 2, 52, 56, 66], ["glasses", 1, 56, 60, 62],
		["floppy", 3, 60, 70, 0], ["sodacan", 3, 40, 45, 0], ["resistor", 7, 17, 19, 42], ["paperclip", 9, 18, 20, 26]],
	garden = [["birdbath", 1, 115, 125, 0], ["strawhat", 1, 98, 108, 0], ["molehill", 4, 72, 92, 0], ["pumpkin", 3, 66, 86, 0], ["hedgehog", 2, 58, 64, 26],
		["gloves", 2, 62, 68, 18], ["butterfly", 4, 40, 48, 0], ["carrot", 5, 24, 27, 52], ["ladybird", 6, 26, 31, 0], ["leaf", 9, 24, 28, 14]],
	darkroom = [["paperbox", 2, 92, 100, 28], ["devtank", 2, 84, 94, 0], ["slr", 2, 72, 78, 48], ["funnel", 2, 64, 72, 0], ["graduate", 3, 54, 62, 0],
		["loupe", 2, 56, 62, 44], ["negstrip", 5, 32, 35, 120], ["blower", 2, 42, 46, 46], ["thermometer", 3, 18, 20, 105]],
	kids = [["toyrobot", 1, 105, 112, 40], ["xylophone", 1, 105, 112, 90], ["ball", 3, 78, 98, 0], ["spintop", 3, 62, 74, 0], ["brick", 9, 42, 48, 30],
		["letterblock", 7, 46, 54, 0], ["crayon", 9, 20, 22, 78], ["puzzlepiece", 7, 38, 44, 0], ["domino", 6, 27, 29, 26], ["marble", 14, 18, 24, 0]],
	bath = [["duckling", 3, 62, 74, 0], ["shampoo", 3, 56, 62, 72], ["toiletroll", 2, 78, 88, 0], ["plugchain", 2, 76, 84, 0], ["sponge", 3, 58, 64, 38], ["toothpaste", 3, 46, 52, 92],
		["razor", 2, 38, 42, 82], ["soap", 4, 52, 60, 28], ["toothbrush", 4, 25, 28, 130], ["cottonbud", 7, 14, 16, 58], ["bathpearl", 10, 20, 26, 0]],
	pool = [["crisps", 1, 104, 110, 48], ["peanutbowl", 1, 96, 104, 0], ["cuestick", 1, 23, 24, 450], ["cuestick", 2, 21, 23, 270], ["coaster", 2, 80, 88, 0], ["cueglove", 1, 74, 80, 36], ["poolball", 11, 60, 64, 0],
		["baizebrush", 1, 50, 54, 84], ["chalk", 6, 44, 52, 0], ["coin", 6, 28, 34, 0], ["peanut", 9, 22, 26, 0]],
}
const HEROES = {
	breakfast = [["fruitbowl", 200, 0], ["newspaper", 175, 60], ["toaster", 155, 90], ["teapot", 180, 0]],
	workshop = [["engine4g63", 185, 110], ["toolbox", 175, 90], ["galantlift", 165, 95], ["vise", 155, 80]],
	christmas = [["carp", 160, 120], ["firbranch", 160, 160], ["nativity", 195, 0], ["barszcz", 185, 0]],
	desk = [["laptop", 195, 60], ["mechkeyboard", 150, 165], ["monitorfoot", 180, 50], ["solderstation", 160, 80]],
	garden = [["barbecue", 190, 0], ["wheelbarrow", 160, 120], ["sleepcat", 180, 0], ["gnome", 150, 95]],
	darkroom = [["bigenlarger", 210, 60], ["trayrow", 155, 185], ["dryline", 150, 200], ["safelight", 160, 0]],
	kids = [["brickcastle", 215, 0], ["teddy", 185, 60], ["woodtrain", 150, 210], ["dinosaur", 165, 100]],
	bath = [["bigduck", 205, 0], ["towel", 170, 105], ["showerhead", 145, 145], ["bathscale", 185, 0]],
	pool = [["ballrack", 225, 0], ["bigdrink", 180, 0], ["scoreboard", 160, 140], ["cuecase", 130, 220]],
}
const KIDS_THEME = {floor_a = "b98a5c", floor_b = "ab7d51", road = "57496f", road2 = "625380", edge = "ffffff", edge2 = "ff7fb2", dash = "ffeec2"}
## Kinds whose circle form should stay more or less upright.
const UPRIGHT = ["newspaper", "nativity", "brickcastle", "fruitbowl", "teapot", "barszcz", "sleepcat", "letterblock", "floppy", "snowglobe", "waffles", "safelight",
	"bigduck", "duckling", "bathscale", "ballrack", "bigdrink", "poolball"]

static var _ci: CanvasItem
static var _base: Transform2D
static var _cur: Transform2D
static var _lift := 10.0   # shadow offset in px
static var _calls := 0

static func draw(ci: CanvasItem, kind: String, a: Vector2, b: Vector2, r: float, seed: int) -> void:
	var rot := 0.0
	if a.distance_to(b) > 1.0:
		rot = (b - a).angle()
		if cos(rot) < -0.001:   # keep writing readable
			rot += PI
	else:
		rot = fmod(absi(seed) * 0.37, TAU)
		if kind in UPRIGHT:
			rot = (rot / TAU - 0.5) * 0.6
	_begin(ci, Transform2D(rot, Vector2.ONE * r / 100.0, 0.0, (a + b) * 0.5))
	_lift = clampf(r * 0.2, 6.0, 24.0)
	var me: GDScript = load("res://games/props.gd")
	me.call("_d_" + kind, a.distance_to(b) * 50.0 / r, absi(seed))
	ci.draw_set_transform(Vector2.ZERO)
	_ci = null

# ---------------------------------------------------------------- pen
static func _begin(ci: CanvasItem, t: Transform2D) -> void:
	_ci = ci
	_base = t
	_cur = t
	_calls = 0
	ci.draw_set_transform_matrix(t)

## Move the pen's origin (relative to the prop); _at() goes back.
static func _at(x := 0.0, y := 0.0, rot := 0.0, sx := 1.0, sy := 0.0) -> void:
	_cur = _base * Transform2D(rot, Vector2(sx, sx if sy == 0.0 else sy), 0.0, Vector2(x, y))
	_ci.draw_set_transform_matrix(_cur)

static func _col(c: Variant) -> Color:
	return c if c is Color else Color(String(c))

static func _pk(arr: Array, v: int) -> Color:
	return Color(String(arr[posmod(v, arr.size())]))

static func _v(f: Array) -> PackedVector2Array:   # [x, y, x, y ...]
	var p := PackedVector2Array()
	for i in range(0, f.size(), 2):
		p.append(Vector2(f[i], f[i + 1]))
	return p

static func _disc(x: float, y: float, r: float, c: Variant) -> void:
	_calls += 1
	_ci.draw_circle(Vector2(x, y), r, _col(c))

static func _ring(x: float, y: float, r: float, w: float, c: Variant) -> void:
	_calls += 1
	_ci.draw_arc(Vector2(x, y), r, 0, TAU, 49, _col(c), w)

static func _arc(x: float, y: float, r: float, a0: float, a1: float, w: float, c: Variant) -> void:
	_calls += 1
	_ci.draw_arc(Vector2(x, y), r, a0, a1, 25, _col(c), w)

static func _seg(x: float, y: float, x2: float, y2: float, w: float, c: Variant) -> void:
	_calls += 1
	_ci.draw_line(Vector2(x, y), Vector2(x2, y2), _col(c), w)

static func _many(p: PackedVector2Array, w: float, c: Variant) -> void:   # loose segments, one call
	_calls += 1
	if p.size() > 1:
		_ci.draw_multiline(p, _col(c), w)

static func _path(p: PackedVector2Array, w: float, c: Variant) -> void:
	_calls += 1
	_ci.draw_polyline(p, _col(c), w)

static func _poly(p: PackedVector2Array, c: Variant) -> void:
	_calls += 1
	_ci.draw_colored_polygon(p, _col(c))

static func _box(x: float, y: float, w: float, h: float, c: Variant, rad := 6.0) -> void:
	_calls += 1
	var sb := StyleBoxFlat.new()
	sb.bg_color = _col(c)
	sb.set_corner_radius_all(int(rad))
	sb.anti_aliasing_size = 0.6
	_ci.draw_style_box(sb, Rect2(x, y, w, h))

static func _oval(x: float, y: float, rx: float, ry: float, c: Variant, rot := 0.0) -> void:
	_poly(_ell(x, y, rx, ry, rot), c)

static func _cap(x: float, y: float, x2: float, y2: float, r: float, c: Variant) -> void:
	_poly(_capp(x, y, x2, y2, r), c)

static func _text(x: float, y: float, s: String, size: float, c: Variant, rot := 0.0) -> void:
	_calls += 1
	var k := _cur.get_scale().x
	var t := _cur * Transform2D(rot, Vector2(x, y))
	_ci.draw_set_transform(t.origin, t.get_rotation())
	var f := ThemeDB.fallback_font
	var px := maxi(4, int(size * k))
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	_ci.draw_string_outline(f, Vector2(-w * 0.5, px * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(1, px / 12), _col(c))
	_ci.draw_string(f, Vector2(-w * 0.5, px * 0.36), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, _col(c))
	_ci.draw_set_transform_matrix(_cur)

# shapes
static func _ell(x: float, y: float, rx: float, ry: float, rot := 0.0, n := 36) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		p.append(Vector2(x, y) + Vector2(cos(TAU * i / n) * rx, sin(TAU * i / n) * ry).rotated(rot))
	return p

static func _capp(x: float, y: float, x2: float, y2: float, r: float) -> PackedVector2Array:
	var a := Vector2(x, y)
	var b := Vector2(x2, y2)
	var ang := (b - a).angle()
	var p := PackedVector2Array()
	for i in 11:
		p.append(b + Vector2.from_angle(ang - PI / 2 + PI * i / 10.0) * r)
	for i in 11:
		p.append(a + Vector2.from_angle(ang + PI / 2 + PI * i / 10.0) * r)
	return p

static func _rr(x: float, y: float, w: float, h: float, rad: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	var cs := [Vector2(x + w - rad, y + h - rad), Vector2(x + rad, y + h - rad), Vector2(x + rad, y + rad), Vector2(x + w - rad, y + rad)]
	for q in 4:
		for i in 5:
			p.append(cs[q] + Vector2.from_angle(PI * 0.5 * (q + i / 4.0)) * rad)
	return p

static func _blob(x: float, y: float, r: float, a: float, n: int, ph := 0.0, steps := 44) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in steps:
		var t := TAU * i / steps
		p.append(Vector2(x, y) + Vector2.from_angle(t) * r * (1.0 + a * sin(t * n + ph) + a * 0.5 * sin(t * (n - 1) + ph * 2.3)))
	return p

static func _starp(x: float, y: float, r1: float, r2: float, n: int, ph := 0.0) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n * 2:
		p.append(Vector2(x, y) + Vector2.from_angle(ph + PI * i / n) * (r1 if i % 2 == 0 else r2))
	return p

## Closed smooth outline through the given points.
static func _smooth(f: Array, steps := 6) -> PackedVector2Array:
	var q := _v(f)
	var n := q.size()
	var p := PackedVector2Array()
	for i in n:
		for k in steps:
			p.append(q[i].cubic_interpolate(q[(i + 1) % n], q[(i - 1 + n) % n], q[(i + 2) % n], k / float(steps)))
	return p

## Open smooth line through the given points.
static func _curve(f: Array, steps := 8) -> PackedVector2Array:
	var q := _v(f)
	var n := q.size()
	var p := PackedVector2Array()
	for i in n - 1:
		for k in steps:
			p.append(q[i].cubic_interpolate(q[i + 1], q[maxi(i - 1, 0)], q[mini(i + 2, n - 1)], k / float(steps)))
	p.append(q[n - 1])
	return p

static func _scaled(p: PackedVector2Array, k: float, about := Vector2.ZERO, shift := Vector2.ZERO) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q in p:
		o.append(about + (q - about) * k + shift)
	return o

# soft shadows: always fall to the lower right of the screen
static func _sh(p: PackedVector2Array, lift := 1.0) -> void:
	var inv := _cur.affine_inverse()
	for k: float in [0.45, 0.8, 1.15]:
		_calls += 1
		var d := inv.basis_xform(Vector2(0.65, 1.0) * _lift * k * lift)
		_ci.draw_colored_polygon(Transform2D(0.0, d) * p, Color(0, 0, 0, 0.14))

static func _shd(x: float, y: float, r: float, lift := 1.0) -> void:
	_sh(_ell(x, y, r, r), lift)

static func _shb(x: float, y: float, w: float, h: float, rad := 8.0, lift := 1.0) -> void:
	_sh(_rr(x, y, w, h, rad), lift)

static func _shc(x: float, y: float, x2: float, y2: float, r: float, lift := 1.0) -> void:
	_sh(_capp(x, y, x2, y2, r), lift)

static func _shl(p: PackedVector2Array, w: float, lift := 1.0) -> void:   # of a bent line
	var inv := _cur.affine_inverse()
	for k: float in [0.6, 1.0]:
		_calls += 1
		_ci.draw_polyline(Transform2D(0.0, inv.basis_xform(Vector2(0.65, 1.0) * _lift * k * lift)) * p, Color(0, 0, 0, 0.16), w)

# frequent bits
static func _ball(x: float, y: float, r: float, c: Color) -> void:
	_disc(x, y, r, c.darkened(0.28))
	_disc(x - r * 0.06, y - r * 0.08, r * 0.9, c)
	_disc(x - r * 0.2, y - r * 0.24, r * 0.55, c.lightened(0.16))
	_oval(x - r * 0.38, y - r * 0.42, r * 0.2, r * 0.13, Color(1, 1, 1, 0.75), -0.7)

static func _slab(x: float, y: float, w: float, h: float, c: Variant, rad := 8.0, edge := 4.0) -> void:
	var k := _col(c)
	_box(x, y, w, h, k.darkened(0.35), rad)
	_box(x + edge * 0.6, y + edge * 0.5, w - edge * 1.2, h - edge * 1.7, k, maxf(rad - edge * 0.6, 1.0))

static func _rod(x: float, y: float, x2: float, y2: float, r: float, c: Variant) -> void:
	var k := _col(c)
	var n := (Vector2(x2, y2) - Vector2(x, y)).normalized().orthogonal() * r * 0.35
	if n.y > 0:
		n = -n
	_cap(x, y, x2, y2, r, k.darkened(0.35))
	_cap(x + n.x * 0.3, y + n.y * 0.3, x2 + n.x * 0.3, y2 + n.y * 0.3, r * 0.78, k)
	_seg(x + n.x, y + n.y, x2 + n.x, y2 + n.y, r * 0.26, Color(1, 1, 1, 0.5))

static func _screw(x: float, y: float, r: float, c: Variant = "c3cad4") -> void:
	_disc(x, y, r, _col(c).darkened(0.45))
	_disc(x - r * 0.08, y - r * 0.1, r * 0.8, c)
	_seg(x - r * 0.5, y - r * 0.3, x + r * 0.5, y + r * 0.3, r * 0.28, _col(c).darkened(0.55))

## Rows of dashes standing in for text; a = left/top, w = width.
static func _lines(x: float, y: float, w: float, rows: int, dy: float, thick: float, c: Variant, v: int) -> void:
	var p := PackedVector2Array()
	for k in rows:
		var e := w * (1.0 if (k + v) % 4 != 3 else 0.6)
		p.append_array([Vector2(x, y + k * dy), Vector2(x + e, y + k * dy)])
	_many(p, thick, c)

static func _leafp(x: float, y: float, l: float, w: float, rot: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 9:
		p.append(Vector2(l * i / 8.0, -w * sin(PI * i / 8.0)))
	for i in range(7, 0, -1):
		p.append(Vector2(l * i / 8.0, w * sin(PI * i / 8.0)))
	return Transform2D(rot, Vector2(x, y)) * p

# ================================================================ breakfast
static func _d_waffles(_h: float, _s: int) -> void:
	_shd(0, 0, 99)
	_disc(0, 0, 99, "c8d6e4")
	_disc(-1, -2, 95, "ffffff")
	_ring(0, 0, 84, 6, "ff9d5c")
	_shb(-60, -54, 124, 120, 20, 0.7)
	for k in 3:
		_at(k * 2 - 2, 12 - k * 11, k * 0.16 - 0.16)
		_box(-60, -56, 120, 116, "a35e1f", 20)
		_box(-57, -55, 114, 108, "f0b45c" if k == 2 else "dd9a45", 18)
	var g := PackedVector2Array()
	for k in 5:
		var q := -44.0 + k * 21.0
		g.append_array([Vector2(q, -52), Vector2(q, 50), Vector2(-54, q - 1), Vector2(54, q - 1)])
	_many(g, 5, "c57c30")
	_poly(_blob(2, -2, 36, 0.2, 5, 1.0), "8a3d0ddd")
	_cap(26, 10, 32, 40, 8, "8a3d0ddd")
	_box(-20, -26, 40, 34, "ffe680", 6)
	_box(-20, -26, 40, 26, "fff6c4", 6)
	_arc(4, 0, 27, 3.6, 4.6, 4, "ffffff99")
	_at()

static func _d_cerealbox(h: float, _s: int) -> void:
	var x := h + 92.0
	_shb(-x, -92, x * 2, 184, 6, 1.4)
	_box(-x, -92, x * 2, 184, "b8480f", 6)
	_box(-x + 12, -92, x * 2 - 12, 176, "ff8a2a", 5)
	_poly(_starp(x * 0.36, 8, 104, 84, 18), "ffc84a")
	_at(x * 0.36, 26, 0.0, 1.0, 0.82)
	_disc(0, 0, 66, "2f7fa8")
	_disc(0, -4, 62, "eaf6ff")
	_disc(0, -2, 52, "fffaf0")
	for k in 9:
		var d := Vector2.from_angle(k * 2.4) * (12.0 + k * 3.4)
		_ring(d.x, d.y, 8, 7, ["ff7eb0", "f0a030", "8a6be0"][k % 3])
	_at()
	_text(-x * 0.42, -52, "TURBO", 38, "ffffff")
	_text(-x * 0.42, -12, "LOOPS", 38, "7a2606")
	_box(-x + 24, 30, 74, 36, "fff3d6", 5)
	_lines(-x + 32, 40, 56, 3, 9, 4, "b8480f", 0)
	_seg(-x + 6, -88, -x + 6, 86, 3, "ffb87a")

static func _d_butterdish(h: float, _s: int) -> void:
	var x := h + 98.0
	_shb(-x, -86, x * 2, 172, 40)
	_box(-x, -86, x * 2, 172, "7fa6c4", 40)
	_box(-x + 5, -84, x * 2 - 10, 160, "eef6fc", 36)
	_box(-x + 22, -66, x * 2 - 44, 126, "cfe1ef", 24)
	_shb(-x + 40, -44, x * 2 - 100, 84, 6, 0.5)
	_box(-x + 38, -46, x * 2 - 100, 90, "d9a92e", 8)
	_box(-x + 38, -48, x * 2 - 100, 74, "ffe272", 8)
	_box(-x + 46, -42, x * 2 - 130, 14, "fff6bd", 6)
	_seg(x - 84, -46, x - 84, 38, 3, "d9a92e")
	_box(x - 52, -40, 20, 82, "e0b03a", 6)   # the slice that was cut off
	_box(x - 56, -42, 18, 78, "ffe98f", 6)

static func _d_milkjug(_h: float, _s: int) -> void:
	_shd(-8, 0, 78)
	_arc(66, 0, 26, -1.9, 1.9, 13, "9fb6ca")
	_arc(66, -2, 26, -1.9, 1.9, 8, "ffffff")
	_poly(_v([-60, -44, -99, 0, -60, 44]), "9fb6ca")
	_poly(_v([-58, -36, -92, -2, -58, 34]), "ffffff")
	_disc(-8, 0, 78, "9fb6ca")
	_disc(-10, -3, 74, "ffffff")
	_ring(-8, 0, 66, 7, "5b93d6")
	_disc(-8, 0, 56, "b9cbdb")
	_poly(_v([-50, -26, -84, 0, -50, 26]), "dfe9f2")
	_disc(-6, 4, 51, "fffdf6")
	_arc(-6, 4, 32, 0.4, 2.4, 5, "e6e2d4")
	_arc(-8, 0, 72, PI, 4.4, 5, "ffffff")

static func _d_cheese(_h: float, _s: int) -> void:
	var p := _v([-92, 22, 62, -74, 92, -10, 84, 40, -70, 56])
	_sh(p, 1.3)
	_poly(p, "d08a18")
	_poly(_v([-92, 22, 62, -74, 92, -10]), "ffd95a")
	_poly(_v([-92, 24, 92, -8, 84, 40, -70, 56]), "f6b935")
	_poly(_v([62, -74, 92, -10, 84, 40, 78, 42, 84, -8, 58, -70]), "f08a34")
	for q: Array in [[-10, 0, 13, 9], [34, -34, 15, 10], [46, -4, 9, 6], [-46, 12, 9, 5]]:
		_oval(q[0], q[1], q[2], q[3], "d99a20", -0.3)
		_oval(q[0] + 2, q[1] + 2, q[2] * 0.75, q[3] * 0.7, "f2bd3c", -0.3)
	for q: Array in [[-28, 38, 9], [16, 32, 13], [58, 18, 10]]:
		_disc(q[0], q[1], q[2], "b87410")
		_disc(q[0] + 2, q[1] + 2, q[2] * 0.74, "dc9a22")

static func _d_napkin(_h: float, s: int) -> void:
	var c := _pk(["f28c6a", "8d7bd1", "3fb0a5"], s)
	var p := _smooth([-94, -30, -66, -70, -14, -16, 14, -16, 72, -66, 94, -24, 92, 26, 68, 62, 14, 18, -14, 18, -70, 68, -95, 30])
	_sh(p)
	_poly(p, c.darkened(0.25))
	_poly(_scaled(p, 0.94, Vector2.ZERO, Vector2(-1, -3)), c)
	var f := PackedVector2Array()
	for q: Array in [[-20, -4, -76, -44], [-20, 0, -84, -8], [-20, 5, -78, 34], [20, -4, 74, -40], [20, 0, 84, 0], [20, 5, 74, 36]]:
		f.append_array([Vector2(q[0], q[1]), Vector2(q[2], q[3])])
	_many(f, 4, c.darkened(0.2))
	_many(Transform2D(0, Vector2(0, -6)) * f, 3, c.lightened(0.35))
	_slab(-15, -28, 30, 56, "e8c25a", 12, 5)
	_seg(-6, -18, -6, 16, 4, "fff3c0")

static func _d_tomato(_h: float, s: int) -> void:
	_shd(0, 0, 97)
	if s % 3 == 0:   # a whole one
		_ball(0, 0, 97, Color("e0483a"))
		_poly(_starp(6, 0, 52, 13, 6, 0.3), "2f6e2a")
		_poly(_starp(4, -3, 46, 11, 6, 0.3), "5aa845")
		_disc(5, -2, 9, "2f6e2a")
		return
	_disc(0, 0, 97, "b3261f")
	_disc(-1, -2, 91, "ee5a45")
	_disc(0, 0, 76, "f98d70")
	for k in 5:
		_at(0, 0, k * TAU / 5)
		_oval(46, 0, 25, 20, "e0432f")
		_many(_v([38, -9, 46, -9, 50, 0, 58, 0, 38, 9, 46, 9]), 6, "ffe0a0")
	_at()
	_arc(0, 0, 84, 3.3, 4.6, 6, "ffffffb0")

static func _d_saltshaker(_h: float, s: int) -> void:
	_shd(0, 0, 98, 1.5)
	_disc(0, 0, 98, "8c9aa9")
	_disc(-2, -3, 92, "f2f6fa")
	_disc(0, 0, 70, "a9b6c4")
	_disc(-2, -3, 65, "dbe3eb")
	for k in 6:
		var d := Vector2.from_angle(k * TAU / 6) * 38
		_disc(d.x, d.y, 9, "3d4754")
	_disc(0, 0, 9, "3d4754")
	_arc(0, 0, 80, 3.4, 4.6, 9, _pk(["ffffff", "f7b7a0"], s))

static func _d_strawberry(_h: float, _s: int) -> void:
	var p := _smooth([-96, 0, -62, -44, 0, -76, 52, -66, 72, 0, 52, 66, 0, 76, -62, 44])
	_sh(p)
	_poly(p, "a8182c")
	_poly(_scaled(p, 0.92, Vector2.ZERO, Vector2(-1, -5)), "ea3a4c")
	_oval(-4, -34, 38, 16, "ff7d80", -0.35)
	var g := PackedVector2Array()
	for q: Array in [[-66, 0], [-42, -22], [-40, 22], [-14, -46], [-14, 2], [-12, 48], [18, -24], [18, 28], [36, 2], [40, -46], [38, 48]]:
		g.append_array([Vector2(q[0] - 5, q[1]), Vector2(q[0] + 5, q[1])])
	_many(g, 6, "ffe08a")
	for k in 5:
		_poly(_leafp(64, 0, 44, 13, PI + (k - 2) * 0.72 + (PI if k == 5 else 0.0)), "3b8a35" if k % 2 == 0 else "58ad48")
	_cap(66, 0, 92, -6, 7, "4b8f38")

static func _d_cucumber(_h: float, _s: int) -> void:
	_shd(0, 0, 97, 0.8)
	_disc(0, 0, 97, "2f7a38")
	_disc(-1, -2, 88, "bfe59a")
	_disc(0, 0, 66, "d9f2b8")
	for k in 9:
		_at(0, 0, k * TAU / 9)
		_oval(42, 0, 15, 7, "f7fbe0")
		_disc(47, 0, 3, "a9c878")
	_at()
	_poly(_starp(0, 0, 26, 9, 3), "bfe59a")

static func _d_blueberry(_h: float, _s: int) -> void:
	_shd(0, 0, 96)
	_ball(0, 0, 96, Color("4a5aa8"))
	_poly(_starp(16, 14, 40, 20, 5, 0.4), "2a3268")
	_disc(16, 14, 14, "1c2248")

static func _apple(x: float, y: float, r: float, c: Color, rot: float) -> void:
	_shd(x, y, r, 0.6)
	_ball(x, y, r, c)
	_disc(x + r * 0.12, y + r * 0.08, r * 0.2, c.darkened(0.35))
	_cap(x + r * 0.12, y + r * 0.08, x + r * 0.34, y - r * 0.28, r * 0.07, "5a3a1c")
	_poly(_leafp(x + r * 0.28, y - r * 0.2, r * 0.6, r * 0.18, rot), "5aa845")

static func _d_fruitbowl(_h: float, _s: int) -> void:
	_shd(0, 0, 99, 1.4)
	_disc(0, 0, 99, "1f6d78")
	_disc(-1, -2, 95, "3aa3ab")
	for k in 16:
		_at(0, 0, k * TAU / 16)
		_poly(_v([80, -7, 92, 0, 80, 7]), "f7ecd2")
	_at()
	_disc(0, 0, 76, "144e58")
	_disc(2, 4, 72, "1c6470")
	_apple(-32, -34, 30, Color("e2574a"), -0.6)
	_apple(34, -40, 28, Color("a4cc4c"), 0.2)
	_shd(44, 14, 29, 0.6)
	_ball(44, 14, 29, Color("ff9a2e"))
	_disc(50, 18, 4, "8a5a1c")
	for k in 3:   # bananas
		var q := _curve([-62 + k * 7, 0 + k * 9, -44 + k * 8, 34 + k * 5, -10 + k * 7, 50 + k * 2, 26 + k * 5, 46 - k * 6])
		if k == 0:
			_shl(q, 22, 0.6)
		_path(q, 24, "b98412")
		_path(Transform2D(0, Vector2(-1, -2)) * q, 18, "ffd644" if k != 1 else "ffcf30")
		_disc(q[-1].x, q[-1].y, 8, "6a4a18")
	_cap(-49, 16, -58, 2, 8, "6a4a18")
	for q: Array in [[-4, -14], [14, -10], [-10, 4], [6, 6], [22, 4], [0, 20], [14, 20], [6, -28]]:
		_disc(q[0], q[1], 11.5, "46246e")
		_disc(q[0] - 1, q[1] - 2, 9.5, "7d4bb0")
		_disc(q[0] - 4, q[1] - 5, 3, "d9bff0")
	_arc(0, 0, 87, 3.3, 4.5, 4, "ffffffaa")

static func _d_newspaper(h: float, s: int) -> void:
	var x := h + 90.0
	_at(4, 4, 0.05)
	_shb(-x, -90, x * 2, 180, 3)
	_box(-x, -90, x * 2, 180, "bdb6a6", 3)
	_at(0, 0, -0.02)
	_shb(-x, -91, x * 2, 180, 3, 0.5)
	_box(-x, -91, x * 2, 180, "f4efe2", 3)
	_poly(_v([-6, -91, 2, -91, 6, 89, -2, 89]), "d8d0bd")
	_text(-x * 0.5, -72, "PORANEK", 21, "2b2a2c")
	_many(_v([-x + 10, -55, -14, -55, -x + 10, -88, -14, -88]), 2, "2b2a2c")
	_text(-x * 0.5, -42, "TINY CARS TAKE", 12.5, "2b2a2c")
	_text(-x * 0.5, -28, "OVER THE TABLE", 12.5, "2b2a2c")
	var w := x - 24.0
	_box(-x + 10, -16, w, 58, "8f8b86", 2)
	_poly(_v([-x + 10, 42, -x + 10, 14, -x + 30, -2, -x + 50, 18, -x + 70, 2, -x + 10 + w, 26, -x + 10 + w, 42]), "5a5754")
	_disc(-18 - w * 0.2, 0, 9, "f4efe2")
	_lines(-x + 10, 52, w * 0.46, 5, 7.5, 3, "9a948a", s)
	_lines(-x + 10 + w * 0.54, 52, w * 0.46, 5, 7.5, 3, "9a948a", s + 1)
	for k in 2:
		_lines(14 + k * (w * 0.54), -80, w * 0.46, 11, 7.5, 3, "9a948a", s + k)
	_box(14, 6, w, 42, "d8d0bd", 2)
	for k in 5:   # crossword
		for j in 3:
			if (k * 3 + j) % 4 != 1:
				_box(18 + k * 13, 9 + j * 12.5, 11, 10.5, "fffdf6" if (k + j) % 3 != 0 else "3a383a", 1)
	_lines(88, 14, x - 104, 4, 9, 3, "8a8378", s)
	_lines(14, 56, w, 4, 8, 3, "9a948a", s)
	_ring(x - 34, 52, 24, 4, "8a5a2c55")
	_arc(x - 33, 53, 26, 0.5, 3.0, 3, "8a5a2c44")
	_at()

static func _d_toaster(h: float, _s: int) -> void:
	var x := h + 84.0
	_shl(_curve([-x + 10, 0, -x - 10, -10, -x - 12, -46, -x + 12, -66]), 7, 0.4)
	_path(_curve([-x + 10, 0, -x - 10, -10, -x - 12, -46, -x + 12, -66]), 7, "2f343c")
	_shb(-x, -82, x * 2, 164, 44, 1.6)
	_box(-x, -82, x * 2, 164, "56707a", 44)
	_box(-x + 3, -80, x * 2 - 6, 154, "8fd0cb", 42)
	_box(-x + 12, -72, x * 2 - 24, 132, "b5e6e0", 34)
	_box(-x + 22, -60, x * 2 - 50, 112, "93a4ad", 20)
	_box(-x + 24, -60, x * 2 - 54, 106, "e6edf0", 18)
	for y: float in [-31.0, 22.0]:
		_box(-x + 36, y - 20, x * 2 - 78, 40, "2a2422", 10)
		_box(-x + 40, y - 13, x * 2 - 86, 28, "ff7a2e", 8)   # glowing inside
		_shb(-x + 46, y - 12, x * 2 - 98, 24, 8, 0.4)
		_box(-x + 46, y - 14, x * 2 - 98, 28, "9a5a22", 9)
		_box(-x + 50, y - 11, x * 2 - 106, 19, "f3c983", 7)
		_many(_v([-x + 66, y - 3, -x + 84, y - 3, -4, y + 2, 22, y + 2, 44, y - 4, 54, y - 4]), 4, "d99c50")
	_slab(x - 6, -22, 20, 34, "3a414b", 7, 4)   # lever
	_disc(x - 14, 42, 11, "56707a")
	_disc(x - 15, 41, 8, "fff6e0")
	_seg(x - 15, 41, x - 11, 35, 3, "e0553a")
	_arc(-x + 46, -38, 36, 3.3, 4.6, 6, "ffffffcc")

static func _d_teapot(_h: float, _s: int) -> void:
	var sp := _smooth([-52, -26, -76, -18, -99, -30, -99, -12, -82, 14, -52, 26])
	_shd(0, 0, 72, 1.6)
	_sh(sp, 1.2)
	_arc(66, 0, 27, -2.0, 2.0, 19, "8e4358")
	_arc(65, -2, 27, -1.9, 1.9, 12, "f5a8b8")
	_poly(sp, "8e4358")
	_poly(_scaled(sp, 0.86, Vector2(-74, 0), Vector2(2, -2)), "f5a8b8")
	_oval(-94, -20, 5, 9, "5c2838", 0.3)
	_disc(0, 0, 73, "8e4358")
	_disc(-2, -3, 69, "f5a8b8")
	_disc(-12, -14, 48, "ffc4cf")
	for k in 7:   # painted flowers around the belly
		var d := Vector2.from_angle(k * TAU / 7 + 0.2) * 54
		_poly(_leafp(d.x, d.y, 15, 5, k * 0.9 + 1.0), "6fae6a")
		_poly(_blob(d.x, d.y, 9, 0.28, 5, k, 25), "ffffff")
		_disc(d.x, d.y, 3.5, "ffc83c")
	_shd(0, 0, 36, 0.3)
	_disc(0, 0, 38, "8e4358")
	_disc(-1, -2, 35, "ffffff")
	_ring(0, 0, 27, 4, "f0c04c")
	_shd(0, 0, 13, 0.5)
	_ball(0, 0, 14, Color("f0c04c"))
	_arc(0, 0, 62, 3.4, 4.4, 5, "ffffffcc")

# ================================================================ workshop
static func _d_carbattery(h: float, _s: int) -> void:
	var x := h + 88.0
	_shb(-x, -86, x * 2, 172, 8, 1.6)
	_box(-x, -86, x * 2, 172, "15171b", 8)
	_box(-x + 5, -82, x * 2 - 10, 160, "3a3f48", 7)
	_box(-x + 16, -28, x * 2 - 32, 92, "f4f1e6", 5)
	_box(-x + 16, -28, x * 2 - 32, 30, "e2582a", 5)
	_text(0, -13, "GROM 12V", 23, "ffffff")
	_text(0, 32, "62Ah  540A", 24, "2b2e35")
	for k in 6:
		_disc((k - 2.5) * x * 0.21, -42, 7, "23262c")
	for q: Array in [[-x + 34, "e2582a", "+"], [x - 34, "2f6fb8", "-"]]:
		_disc(q[0], -58, 23, "15171b")
		_disc(q[0], -59, 20, q[1])
		_disc(q[0], -59, 12, "7c8490")
		_disc(q[0] - 1, -61, 9, "d9dee5")
	_text(-x + 66, -60, "+", 30, "ffffff")
	_text(x - 66, -60, "-", 34, "ffffff")
	_path(_curve([-x + 26, 74, -x * 0.4, 84, x * 0.4, 84, x - 26, 74]), 9, "23262c")

static func _clip4(x: float, y: float, rot: float, c: Color) -> void:
	_at(x, y, rot)
	for q: float in [-1.0, 1.0]:
		_cap(-24, 3 * q, 0, 9 * q, 6, c.darkened(0.35))
		_cap(-24, 3 * q, 0, 9 * q, 4, c)
		_poly(_v([-2, 3 * q, 32, 1 * q, 24, 11 * q, 0, 15 * q]), "b9c0ca")
	_disc(-2, 0, 6, "565d68")
	_at()

static func _d_jumpleads(_h: float, _s: int) -> void:
	for q: Array in [["b8231f", "ef5a48", 0.0, 1.0], ["101114", "4c525e", 0.9, 0.86]]:
		var p := PackedVector2Array()
		for i in 66:
			var t := i / 65.0
			p.append(Vector2.from_angle(q[2] + t * TAU * 2.2) * (46.0 + 14.0 * sin(t * 9.0 + q[2]) + t * 14.0) * q[3])
		var e := p[-1]
		p.append(e + e.normalized() * 14 + e.orthogonal().normalized() * -8)
		_shl(p, 11, 0.7)
		_path(p, 11, q[0])
		_path(Transform2D(0, Vector2(-1, -1.5)) * p, 6, q[1])
		_clip4(p[0].x * 0.4, p[0].y * 0.4, p[0].angle() + PI, Color(q[1]))
		_clip4(p[-1].x * 1.02, p[-1].y * 1.02, p[-1].angle() - 0.5, Color(q[1]))

static func _d_rag(_h: float, s: int) -> void:
	var c := _pk(["d98a7a", "8fa3b8"], s)
	var p := _smooth([-90, -40, -52, -84, 6, -62, 54, -90, 92, -34, 74, 16, 92, 62, 34, 82, -8, 62, -58, 90, -84, 44, -70, 4])
	_sh(p, 0.7)
	_poly(p, c.darkened(0.28))
	_poly(_scaled(p, 0.95, Vector2.ZERO, Vector2(-1, -3)), c)
	var chk := PackedVector2Array()
	for k in 5:
		var q := -48.0 + k * 24
		chk.append_array([Vector2(q, -52), Vector2(q + 5, 54), Vector2(-60, q), Vector2(66, q + 4)])
	_many(chk, 5, Color(1, 1, 1, 0.22))
	for f: Array in [[-56, -56, -20, -4, -34, 52], [40, -62, 24, -6, 52, 50]]:
		_path(_curve(f), 6, c.darkened(0.3))
		_path(Transform2D(0, Vector2(5, 0)) * _curve(f), 4, c.lightened(0.25))
	_poly(_blob(16, 26, 22, 0.16, 5, 1.0), "2a221c66")
	_poly(_blob(-34, -20, 13, 0.16, 5, 2.0), "2a221c55")

static func _d_paintcan(_h: float, s: int) -> void:
	var c := _pk(["36b3a8", "f08a4a", "b06ad0"], s)
	_shd(0, 0, 97, 1.5)
	_arc(0, 0, 95, 0.35, 2.8, 6, "e6ebf0")
	_disc(0, 0, 94, "67707c")
	_disc(-2, -2, 90, "cfd6de")
	_ring(0, 0, 79, 5, "8a94a1")
	_disc(0, 0, 74, c.darkened(0.35))
	_disc(3, 4, 70, c)
	_poly(_blob(10, 10, 46, 0.1, 4, 1.0), c.lightened(0.1))
	_arc(4, 6, 46, 3.3, 4.6, 8, Color(1, 1, 1, 0.5))
	_poly(_smooth([58, 38, 82, 48, 88, 66, 76, 68, 66, 58, 46, 58]), c)   # a run over the rim
	_shc(-60, -52, 38, 30, 8, 0.6)
	_rod(-66, -58, 4, 0, 8, "d9a35c")
	_poly(Transform2D(0.7, Vector2(10, 5)) * _rr(-4, -15, 40, 30, 4), c.darkened(0.2))
	_poly(Transform2D(0.7, Vector2(4, 0)) * _rr(-10, -15, 16, 30, 3), "aab2bd")

static func _d_pliers(h: float, _s: int) -> void:
	var x := h + 92.0
	for q: float in [-1.0, 1.0]:
		var g := _curve([-x + 8, q * 66, -x * 0.5, q * 74, -x * 0.12, q * 30, x * 0.2, q * -10])
		_shl(g, 36)
		_path(g, 38, "8f2f12")
		_path(g, 28, "f2703a")
		_path(Transform2D(0, Vector2(0, -6)) * g, 7, "ffb48a")
		_disc(-x + 8, q * 66, 19, "8f2f12")
		_disc(-x + 9, q * 66, 14, "f2703a")
	for q: float in [-1.0, 1.0]:
		var j := _v([x * 0.02, 46 * q, x * 0.3, 52 * q, x * 0.72, 30 * q, x + 2, 11 * q, x + 2, 3 * q, x * 0.3, 3 * q])
		_sh(j, 0.6)
		_poly(j, "5c6470")
		_poly(_scaled(j, 0.86, Vector2(x * 0.5, 22 * q)), "b7bfca")
	_many(_v([x * 0.5, -8, x * 0.5, 8, x * 0.6, -8, x * 0.6, 8, x * 0.7, -8, x * 0.7, 8, x * 0.8, -7, x * 0.8, 7]), 5, "4a515c")
	_disc(x * 0.18, 0, 40, "4a515c")
	_disc(x * 0.18 - 1, -3, 34, "cdd4dd")
	_screw(x * 0.18, 0, 15, "8a94a1")

static func _d_ratchet(h: float, _s: int) -> void:
	_shc(-h, 0, h, 0, 60)
	_rod(-h * 0.2, 0, h * 0.8, 0, 34, "c3cad4")
	_cap(-h, 0, -h * 0.2, 0, 62, "15171b")
	_cap(-h, -5, -h * 0.2, -5, 50, "464c58")
	var g := PackedVector2Array()
	for k in 7:
		g.append_array([Vector2(-h + k * h * 0.13, -46), Vector2(-h + k * h * 0.13, 38)])
	_many(g, 10, "15171b")
	_disc(h, 0, 98, "5c6470")
	_disc(h - 2, -4, 90, "cdd4dd")
	_disc(h, 0, 62, "7c8490")
	_disc(h, 0, 52, "e6ebf0")
	_box(h - 27, -27, 54, 54, "4a515c", 5)
	_box(h - 21, -24, 42, 42, "aab2bd", 4)
	_cap(h - 66, 0, h - 88, 34, 12, "e2582a")

static func _d_spraycan(h: float, s: int) -> void:
	var c := _pk(["f0893a", "36a8a0", "9a62c8"], s)
	_shc(-h, 0, h, 0, 90)
	_box(-h - 98, -88, h * 2 + 130, 176, "5c6470", 26)
	_box(-h - 92, -84, h * 2 + 118, 160, "d3dae2", 22)
	_box(-h - 58, -88, h * 2 + 58, 176, c.darkened(0.3), 2)
	_box(-h - 58, -88, h * 2 + 58, 160, c, 2)
	_box(-h - 58, -66, h * 2 + 58, 28, c.lightened(0.45), 2)
	_box(-h - 10, -26, h * 1.4, 66, "fffdf4", 8)
	_text(-h - 10 + h * 0.7, 6, "WD", 56, "2b2e35")
	_box(h + 30, -56, 26, 112, "aab2bd", 10)
	_slab(h + 52, -44, 44, 88, "e2412f" if s % 2 == 0 else "f4f1e6", 12, 8)
	_disc(h + 74, -4, 11, "2b2e35")

static func _d_wirecoil(_h: float, s: int) -> void:
	var c := _pk(["e08a3c", "7a5ac0", "35a59b"], s)
	_shd(0, 0, 92)
	for k in 5:
		_ring(sin(k * 2.0) * 3, cos(k * 2.7) * 3, 86 - k * 9, 11, c.darkened(0.38))
		_ring(sin(k * 2.0) * 3 - 1, cos(k * 2.7) * 3 - 2, 86 - k * 9, 6, c.lightened(k % 2 * 0.18))
	for k in 3:
		_at(0, 0, k * TAU / 3 + 0.4)
		_slab(38, -8, 58, 16, "f4f1e6", 5, 4)
	_at()
	_path(_curve([86, 0, 98, 24, 84, 52, 96, 66]), 10, c.darkened(0.38))
	_path(_curve([86, 0, 98, 24, 84, 52, 96, 66]), 5, c)

static func _d_coilspring(h: float, _s: int) -> void:
	var x := h + 88.0
	_shc(-h, 0, h, 0, 84, 0.8)
	var back := PackedVector2Array()
	var fr := PackedVector2Array()
	var n := 8
	for k in n:
		var a := -x + 10 + k * (x * 2 - 20) / n
		var w := (x * 2 - 20) / n
		fr.append_array([Vector2(a, 84), Vector2(a + w * 0.55, -84)])
		back.append_array([Vector2(a + w * 0.55, -82), Vector2(a + w, 82)])
	_many(back, 13, "3c424c")
	_many(fr, 25, "565e6a")
	_many(Transform2D(0, Vector2(-2, 0)) * fr, 16, "c7ced8")
	_many(Transform2D(0, Vector2(-5, 0)) * fr, 4, "ffffff")
	_cap(-x + 8, -70, -x + 8, 82, 12, "8a94a1")
	_cap(x - 8, -82, x - 8, 70, 12, "8a94a1")

static func _d_washer(_h: float, s: int) -> void:
	var c := _pk(["b9c1cc", "dcb050", "a8a4a0"], s)
	_shd(0, 0, 97, 0.7)
	_ring(0, 0, 70, 54, c.darkened(0.38))
	_ring(-2, -3, 70, 43, c)
	_arc(-2, -3, 74, 3.3, 4.7, 12, Color(1, 1, 1, 0.6))

static func _d_engine4g63(h: float, _s: int) -> void:
	var x := h + 96.0
	_shb(-x + 18, -96, x * 2 - 22, 150, 10, 1.6)
	_shd(-20, 74, 26, 1.2)
	# exhaust manifold and turbo along the front
	for k in 4:
		var px := -x * 0.47 + k * x * 0.42
		var q := _curve([px, 40, px, 62, lerpf(px, 6, 0.6), 74, 6, 78])
		_path(q, 21, "5a3a26")
		_path(Transform2D(0, Vector2(-1, -2)) * q, 14, "a9673c")
		_path(Transform2D(0, Vector2(-3, -5)) * q, 4, "dba06a")
	_cap(14, 78, x * 0.42, 80, 11, "565e6a")
	_disc(6, 76, 23, "4f3322")
	_disc(5, 74, 19, "a9673c")
	_disc(5, 74, 9, "3a2417")
	_disc(x * 0.46, 74, 26, "565e6a")
	_disc(x * 0.46 - 1, 72, 23, "d0d7df")
	_ring(x * 0.46, 73, 14, 4, "8a94a1")
	_disc(x * 0.46, 73, 9, "2b2e35")
	_cap(x * 0.46 + 14, 58, x * 0.46 + 42, 58, 10, "565e6a")
	_cap(x * 0.46 + 14, 56, x * 0.46 + 42, 56, 7, "d0d7df")
	# block, deck, bores
	_box(-x + 18, -56, x * 2 - 22, 106, "3c424c", 9)
	_box(-x + 22, -54, x * 2 - 30, 98, "8b95a2", 8)
	_box(-x + 30, -48, x * 2 - 46, 84, "c2cad4", 7)
	var hot := PackedVector2Array()
	for k in 5:
		for y: float in [-41.0, 29.0]:
			_disc(-x + 40 + k * (x * 2 - 64) / 4.0, y, 5.5, "4a515c")
	for k in 4:
		var bx := -x + 40 + (k + 0.5) * (x * 2 - 64) / 4.0
		hot.append_array([Vector2(bx, -44), Vector2(bx + 6, -44), Vector2(bx, 32), Vector2(bx + 6, 32)])
		_disc(bx, -6, 32, "6b7480")
		_disc(bx, -6, 29, "1b1d22")
		var up := k == 0 or k == 3
		_disc(bx, -6 if up else -4, 27.0 if up else 24.0, "e3e8ee" if up else "737c88")
		_ring(bx, -5, 19, 2.5, "aab2bd" if up else "565e6a")
		for q: Array in [[-8, -8], [8, -8], [-8, 7], [8, 7]]:
			_disc(bx + q[0], -5 + q[1], 5.5, "b9c1cc" if up else "5f6874")
	_many(hot, 6, "4a7f9e")
	# cam cover
	_shb(-x + 26, -98, x * 2 - 40, 44, 8, 0.5)
	_box(-x + 26, -98, x * 2 - 40, 44, "7a1712", 9)
	_box(-x + 28, -97, x * 2 - 44, 37, "d8402f", 8)
	_box(-x + 36, -93, x * 2 - 60, 7, "f07a63", 3)
	_text(-18, -76, "4G63 TURBO 16V", 19, "fff3dc")
	_disc(x - 36, -78, 13, "15171b")
	_disc(x - 37, -79, 10, "464c58")
	# timing belt
	_box(-x - 2, -88, 24, 134, "15171b", 11)
	_box(-x + 4, -82, 12, 122, "464c58", 5)
	for y: float in [-70.0, -42.0, 26.0]:
		_disc(-x + 10, y, 14, "2b2e35")
		_disc(-x + 9, y - 1, 11, "cdd4dd")
		_disc(-x + 9, y - 1, 4, "4a515c")

static func _d_toolbox(h: float, _s: int) -> void:
	var x := h + 92.0
	_shb(-x, -92, x * 2, 184, 10, 1.6)
	# the lid, folded back
	_box(-x, -92, x * 2, 66, "7c3a10", 10)
	_box(-x + 4, -89, x * 2 - 8, 58, "f0822e", 9)
	_box(-x + 14, -80, x * 2 - 28, 42, "c4601a", 6)
	_text(-x * 0.42, -58, "GARAGE", 24, "ffe2b8")
	_disc(x * 0.4, -59, 13, "ffe2b8")
	_poly(_starp(x * 0.4, -59, 11, 7, 8), "c4601a")
	_box(x * 0.62, -72, 34, 26, "2b2e35", 3)
	_text(x * 0.62 + 17, -59, "VR-4", 12, "ffffff")
	for y: float in [-0.7, 0.7]:
		_box(y * x - 14, -34, 28, 14, "aab2bd", 3)
	# the box
	_box(-x, -26, x * 2, 118, "7c3a10", 8)
	_box(-x + 4, -23, x * 2 - 8, 108, "f0822e", 7)
	_box(-x + 12, -16, x * 2 - 24, 94, "2a2422", 5)
	_box(-x + 12, -16, x * 2 - 24, 36, "4b525d", 4)
	for k in 6:   # sockets, big to small
		var r := 14.5 - k * 1.4
		_disc(-x + 32 + k * 27, 2, r, "7c8490")
		_disc(-x + 31 + k * 27, 0, r * 0.88, "e0e5eb")
		_poly(_ell(-x + 32 + k * 27, 1, r * 0.5, r * 0.5, 0, 6), "2b2e35")
	for k in 4:
		_box(x * 0.32 + k * 20, -10, 15, 24, ["e8b43c", "56a8d8", "d86a8a", "8cc05a"][k], 3)
	_seg(-x + 12, 20, x - 12, 20, 3, "15171b")
	_rod(-x + 34, 34, 26, 34, 6, "c3cad4")   # spanner
	for q: float in [-x + 30.0, 28.0]:
		_disc(q, 34, 13, "7c8490")
		_disc(q - 1, 33, 10.5, "dfe4ea")
		_disc(q, 34, 5.5, "2a2422")
	_rod(-x + 30, 60, -20, 60, 11, "36a8a0")   # screwdriver
	_rod(-10, 60, 40, 60, 4, "c3cad4")
	_rod(62, 28, x - 34, 62, 7, "d9a35c")   # hammer
	_poly(Transform2D(0.62, Vector2(60, 30)) * _rr(-10, -20, 20, 40, 5), "4a515c")
	_poly(Transform2D(0.62, Vector2(58, 28)) * _rr(-8, -17, 14, 32, 4), "aab2bd")
	_box(-34, -96, 68, 12, "2b2e35", 6)

## White four-door on a two-post lift. Much bigger than the players' cars and nothing like their colours.
static func _d_galantlift(h: float, _s: int) -> void:
	var x := h + 90.0
	_shb(-x * 0.42, -99, x * 0.84, 198, 6, 0.5)
	_box(-x * 0.42, -99, x * 0.84, 198, "3a3f48", 6)
	_box(-x * 0.42 + 4, -96, x * 0.84 - 8, 190, "5f6874", 5)
	for sy: float in [-1.0, 1.0]:
		var hz := PackedVector2Array()
		for k in 7:
			hz.append_array([Vector2(-x * 0.36 + k * x * 0.11, sy * 88 + 7), Vector2(-x * 0.36 + k * x * 0.11 + 8, sy * 88 - 7)])
		_box(-x * 0.4, sy * 88 - 8, x * 0.8, 16, "ffcf33", 3)
		_many(hz, 7, "1d1e22")
		for sx: float in [-1.0, 1.0]:
			_rod(sx * 10, sy * 76, sx * x * 0.44, sy * 40, 6, "e2582a")
	# car
	var body := _smooth([-x + 2, 0, -x + 5, -34, -x + 22, -45, -x * 0.3, -47, x * 0.3, -47, x - 26, -44, x - 5, -32, x, 0, x - 5, 32, x - 26, 44, x * 0.3, 47, -x * 0.3, 47, -x + 22, 45, -x + 5, 34])
	_sh(body, 2.0)
	for q: Array in [[-0.62, -1], [-0.62, 1], [0.62, -1], [0.62, 1]]:
		_box(q[0] * x - 18, q[1] * 43 - 7, 36, 14, "15171b", 4)
	_poly(body, "8f9aa8")
	_poly(_scaled(body, 0.965, Vector2.ZERO, Vector2(-1, -2)), "f5f8fb")
	_poly(_v([x * 0.16, -36, x * 0.4, -30, x * 0.44, 0, x * 0.4, 30, x * 0.16, 36, x * 0.2, 0]), "2c3644")
	_poly(_v([-x * 0.5, -34, -x * 0.62, -26, -x * 0.65, 0, -x * 0.62, 26, -x * 0.5, 34, -x * 0.53, 0]), "2c3644")
	_box(-x * 0.42, -41, x * 0.52, 6, "2c3644", 2)
	_box(-x * 0.42, 35, x * 0.52, 6, "2c3644", 2)
	_box(-x * 0.44, -31, x * 0.58, 62, "e3e9f0", 9)
	_box(-x * 0.3, -14, x * 0.26, 28, "aab6c4", 4)   # sunroof
	_poly(_v([x * 0.2, -28, x * 0.36, -23, x * 0.3, -4, x * 0.22, -2]), "8fa8c4")
	_many(_v([x * 0.5, -24, x - 18, -20, x * 0.5, 24, x - 18, 20, -x + 26, -28, -x * 0.7, -30, -x + 26, 28, -x * 0.7, 30]), 2.5, "bcc7d3")
	_box(x * 0.62, -12, 22, 24, "c9d3de", 4)   # bonnet vent
	_box(x - 14, -36, 9, 17, "ffe9a0", 3)
	_box(x - 14, 19, 9, 17, "ffe9a0", 3)
	_box(-x + 5, -37, 7, 20, "e2412f", 3)
	_box(-x + 5, 17, 7, 20, "e2412f", 3)
	_box(-x + 13, -40, 11, 80, "8f9aa8", 5)   # boot spoiler
	_box(-x + 13, -40, 8, 80, "ffffff", 4)
	_cap(x * 0.14, -48, x * 0.1, -55, 5, "e3e9f0")
	_cap(x * 0.14, 48, x * 0.1, 55, 5, "e3e9f0")

static func _d_vise(h: float, _s: int) -> void:
	var x := h + 94.0
	var c := Color("3d7f8c")
	_shb(-x * 0.55, -74, x * 1.0, 148, 16, 1.0)
	_box(-x * 0.55, -74, x * 1.0, 148, "2b2e35", 18)
	_box(-x * 0.55 + 4, -71, x - 8, 138, c.darkened(0.25), 16)
	for q: Array in [[-x * 0.44, -54], [-x * 0.44, 54], [x * 0.34, -54], [x * 0.34, 54]]:
		_screw(q[0], q[1], 13)
	_shc(-x * 0.4, 0, x - 20, 0, 24, 1.5)
	_rod(0, 0, x - 26, 0, 19, "aab2bd")   # screw
	var g := PackedVector2Array()
	for k in 9:
		g.append_array([Vector2(x * 0.42 + k * 8, -17), Vector2(x * 0.42 + k * 8 + 4, 17)])
	_many(g, 3, "565e6a")
	_shb(-x * 0.62, -52, x * 0.5, 104, 10, 1.6)
	_slab(-x * 0.7, -48, x * 0.58, 96, c, 14, 7)   # fixed part with anvil
	_slab(-x, -24, x * 0.36, 48, c.lightened(0.08), 10, 6)
	_shb(x * 0.13, -52, x * 0.27, 104, 10, 1.6)
	_slab(x * 0.13, -48, x * 0.27, 96, c, 12, 7)   # sliding jaw
	_box(-x * 0.14, -66, 17, 132, "565e6a", 3)
	_box(-x * 0.14, -64, 12, 124, "dfe4ea", 3)
	_box(x * 0.13 - 14, -66, 17, 132, "565e6a", 3)
	_box(x * 0.13 - 12, -64, 12, 124, "dfe4ea", 3)
	_slab(-x * 0.14 + 15, -84, x * 0.27 - 28, 150, "d9a35c", 3, 4)   # plank being held
	_many(_v([-x * 0.14 + 24, -74, -x * 0.14 + 24, 40, -x * 0.14 + 30, -40, -x * 0.14 + 30, 58]), 2, "b57e3c")
	_text(-x * 0.42, 0, "125", 26, c.lightened(0.5))
	_shc(x - 14, -72, x - 14, 72, 8, 1.4)
	_disc(x - 16, 0, 20, "565e6a")
	_disc(x - 17, -2, 16, "c3cad4")
	_rod(x - 14, -72, x - 14, 72, 7, "c3cad4")
	_ball(x - 14, -76, 12, Color("e2582a"))
	_ball(x - 14, 76, 12, Color("e2582a"))

# ================================================================ christmas
static func _dumpling(x: float, y: float, r: float, rot: float) -> void:
	_at(x, y, rot)
	var p := PackedVector2Array()
	for i in 17:
		var t := PI * i / 16.0
		p.append(Vector2(cos(t) * r, -sin(t) * r * (0.95 + 0.07 * (i % 2))))
	p.append(Vector2(-r * 0.6, r * 0.2))
	p.append(Vector2(r * 0.6, r * 0.2))
	_sh(p, 0.4)
	_poly(p, "c9a468")
	_poly(_scaled(p, 0.93), "f7e6bd")
	_arc(0, 0, r * 0.68, PI + 0.25, TAU - 0.25, r * 0.07, "d9bd86")
	_oval(-r * 0.15, -r * 0.28, r * 0.36, r * 0.17, "fff8e2", -0.2)
	_at()

static func _d_pierogi(_h: float, _s: int) -> void:
	_shd(0, 0, 99)
	_disc(0, 0, 99, "1b4a78")
	_disc(-1, -2, 95, "2f6fa8")
	for k in 12:
		_at(0, 0, k * TAU / 12)
		_disc(85, 0, 6, "f6f0dc")
	_at()
	_disc(0, 0, 76, "f6f0dc")
	_disc(2, 3, 73, "fffaf0")
	for k in 6:
		var d := Vector2.from_angle(k * TAU / 6 + 0.2) * 44
		_dumpling(d.x, d.y + 8, 29, d.angle() + PI / 2)
	_dumpling(0, 10, 29, 0.3)
	for q: Array in [[-24, -30], [20, -36], [44, 8], [8, 40], [-40, 14], [-8, 2], [12, -8], [-16, 34]]:
		_box(q[0], q[1], 8, 6, "b8702c", 2)
	for q: Array in [[-6, -44], [34, 24], [-32, -8]]:
		_poly(_leafp(q[0], q[1], 13, 4, q[0] * 0.3), "4f9a3c")

static func _d_wafer(h: float, _s: int) -> void:
	var x := h + 92.0
	_shb(-x, -88, x * 2, 176, 8)   # napkin with hay, the wafer on top
	_box(-x, -88, x * 2, 176, "a51d2c", 8)
	_box(-x + 4, -86, x * 2 - 8, 168, "cf3040", 6)
	var hay := PackedVector2Array()
	for k in 26:
		var p := Vector2(sin(k * 2.1) * x * 0.62, cos(k * 1.37) * 62)
		hay.append_array([p, p + Vector2.from_angle(k * 1.9) * 34])
	_many(hay, 4, "e3bf62")
	_shb(-x + 22, -64, x * 2 - 44, 128, 3, 0.6)
	_box(-x + 22, -64, x * 2 - 44, 128, "d9cdb4", 3)
	_box(-x + 23, -64, x * 2 - 48, 124, "fffdf5", 3)
	_ci.draw_rect(Rect2(-x + 32, -55, x * 2 - 66, 106), Color("dccfb2"), false, 3)
	_poly(_starp(0, -26, 22, 9, 8), "dccfb2")
	_poly(_v([-52, 34, -34, 4, -16, 34]), "e6dbc2")
	_poly(_v([52, 34, 34, 4, 16, 34]), "e6dbc2")
	_disc(-34, 0, 7, "dccfb2")
	_disc(34, 0, 7, "dccfb2")
	_cap(-10, 28, 10, 28, 9, "dccfb2")
	_disc(9, 22, 6, "e6dbc2")

static func _d_snowglobe(_h: float, _s: int) -> void:
	_shd(0, 0, 97, 1.5)
	_disc(0, 0, 97, "6e3a1c")
	_disc(-1, -2, 93, "a8602f")
	_ring(0, 0, 84, 5, "e8c25a")
	_disc(0, 0, 78, "5d90b8")
	_disc(0, 0, 74, "a9d6f0")
	_poly(_ell(0, 34, 62, 32), "ffffff")
	_box(-26, 2, 38, 34, "b5562f", 3)
	_poly(_v([-34, 6, -7, -24, 20, 6]), "ffffff")
	_box(-18, 14, 10, 12, "ffd75a", 2)
	_box(-4, 14, 10, 22, "6e3a1c", 2)
	for k in 3:
		_poly(_v([18 + k * 3, 30 - k * 16, 38, 2 - k * 16, 58 - k * 3, 30 - k * 16]), "2f7a4a")
	var fl := PackedVector2Array()
	for k in 22:
		var p := Vector2.from_angle(k * 2.4) * (12.0 + k * 2.6)
		fl.append_array([p, p + Vector2(5, 0)])
	_many(fl, 5, "ffffff")
	_arc(0, 0, 62, 3.3, 4.5, 8, "ffffffcc")

static func _d_kompot(_h: float, _s: int) -> void:   # glass of dried-fruit compote
	_shd(0, 0, 97, 1.5)
	_disc(0, 0, 97, "c4d8dcd0")
	_ring(0, 0, 90, 8, "f2fbffe0")
	_disc(0, 0, 82, "7a3410")
	_disc(3, 4, 77, "b4591c")
	_disc(-26, -14, 29, "e8a452")
	_ring(-26, -14, 24, 5, "f6cf8c")
	_poly(_starp(-26, -14, 11, 4, 5), "8a4a1c")
	_oval(30, -22, 25, 18, "4a1c1c", 0.5)
	_oval(24, -28, 10, 5, "86484a", 0.5)
	_oval(18, 34, 27, 17, "5a2222", -0.4)
	_oval(12, 28, 10, 5, "94504c", -0.4)
	_cap(-44, 38, -10, 50, 6, "6a3416")
	_arc(0, 0, 66, 3.4, 4.5, 6, "ffffffa0")

static func _d_poppyroll(h: float, _s: int) -> void:
	_at(0, 0)
	var x := h + 92.0
	_shb(-x, -84, x * 2, 168, 70)
	_box(-x, -84, x * 2, 168, "9a5a1e", 70)
	_box(-x + 5, -82, x * 2 - 10, 156, "dd9f4e", 66)
	_box(-x + 14, -70, x * 2 - 28, 130, "f8e3b4", 56)
	var sp := PackedVector2Array()
	for i in 60:
		var t := i / 59.0
		var d := Vector2.from_angle(t * TAU * 2.3) * (10.0 + 45.0 * t)
		sp.append(Vector2(d.x * (x - 26) / 58.0, d.y))
	_path(sp, 17, "2c2836")
	_poly(_smooth([-x + 6, -30, -x + 26, -72, 0, -84, x - 26, -72, x - 6, -30, x - 34, -44, x * 0.3, -40, 0, -58, -x * 0.4, -44, -x + 34, -48]), "ffffffee")
	for k in 5:
		_box((k - 2) * x * 0.3 - 6, -74 + absf(k - 2) * 5, 12, 8, ["f0953c", "7db55a", "d8455a"][k % 3], 3)

static func _d_holly(_h: float, s: int) -> void:
	for k in 3:
		_at(0, 0, k * TAU / 3 + 0.5)
		var p := PackedVector2Array()
		for side: float in [-1.0, 1.0]:
			for i in 9:
				var t := i / 8.0 if side < 0 else 1.0 - i / 8.0
				p.append(Vector2(8 + t * 90, side * (sin(PI * t) * 34 + (9.0 if i % 2 == 1 else 0.0))))
		p.remove_at(p.size() - 1)
		p.remove_at(9)
		_sh(p, 0.7)
		_poly(p, "1f6b34")
		_poly(_scaled(p, 0.86, Vector2(50, 0), Vector2(-1, -2)), ["46a456", "57b562", "3d9a50"][(k + s) % 3])
		_many(_v([14, 0, 88, 0, 34, 0, 46, -16, 34, 0, 46, 16, 56, 0, 66, -13, 56, 0, 66, 13]), 3.5, "b9e6a6")
	_at()
	for q: Array in [[-14, -12], [16, -8], [0, 16]]:
		_ball(q[0], q[1], 18, Color("e02c3c"))

static func _d_pinecone(h: float, _s: int) -> void:
	var x := h + 94.0
	var p := _smooth([-x, 0, -x * 0.7, -62, 0, -80, x * 0.6, -50, x, 0, x * 0.6, 50, 0, 80, -x * 0.7, 62])
	_sh(p)
	_poly(p, "4f2e18")
	for k in 6:
		var t := k / 5.0
		var px := lerpf(x * 0.74, -x * 0.72, t)
		var hh := 26.0 + sin(PI * (0.15 + t * 0.75)) * 48.0
		var n := 3 if k % 2 == 0 else 4
		for j in n:
			var y := (j - (n - 1) * 0.5) * hh * 2.0 / n
			_oval(px, y, 21, hh / n * 0.98, "7d4a28")
			_oval(px + 6, y - 1, 13, hh / n * 0.72, "b5794a")
	_disc(-x * 0.9, 0, 12, "4f2e18")
	_many(_v([x * 0.62, -20, x * 0.7, -10, x * 0.2, -56, x * 0.28, -48, -x * 0.3, -54, -x * 0.22, -46]), 9, "ffffffcc")

static func _d_bell(_h: float, _s: int) -> void:
	_shd(0, 0, 90)
	_ball(0, 0, 92, Color("e8b83c"))
	_ring(0, 0, 62, 8, "b07a1c")
	_box(-62, -9, 124, 18, "4a3210", 9)
	_box(-9, -62, 18, 124, "4a3210", 9)
	for q: Vector2 in [Vector2(62, 0), Vector2(-62, 0), Vector2(0, 62), Vector2(0, -62)]:
		_disc(q.x, q.y, 14, "4a3210")
	_oval(-46, -50, 18, 10, "fff6cce0", -0.7)

static func _d_hazelnut(_h: float, _s: int) -> void:
	var p := _smooth([-94, 0, -62, -66, 20, -78, 74, -36, 98, 0, 74, 36, 20, 78, -62, 66])
	_sh(p)
	_poly(p, "7a441c")
	_poly(_scaled(p, 0.9, Vector2.ZERO, Vector2(-2, -5)), "b8743a")
	_poly(_smooth([-92, 0, -62, -58, -38, -40, -46, 0, -38, 40, -62, 58]), "e0bd8c")
	_many(_v([-20, -34, 60, -18, -20, 0, 74, 0, -20, 34, 60, 18]), 5, "8f5626")
	_oval(4, -44, 24, 9, "f0c08c", 0.12)

static func _d_carp(h: float, _s: int) -> void:
	var x := h + 97.0
	var pl := PackedVector2Array()
	for i in 48:
		var t := TAU * i / 48
		pl.append(Vector2(signf(cos(t)) * pow(absf(cos(t)), 0.8) * x, sin(t) * 97))
	_sh(pl, 1.2)
	_poly(pl, "b88a2c")
	_poly(_scaled(pl, 0.98), "f0cf72")
	_poly(_scaled(pl, 0.95), "ffffff")
	_poly(_scaled(pl, 0.83), "dfe7ee")
	_poly(_scaled(pl, 0.82, Vector2.ZERO, Vector2(1, 2)), "f8fafc")
	for k in 7:   # lettuce frill under the fish
		_poly(_blob(-x * 0.6 + k * x * 0.2, 26 + sin(k * 2.2) * 10, 27, 0.14, 6, k, 30), "6fb04a" if k % 2 == 0 else "8cc862")
	var body := _smooth([x * 0.76, 2, x * 0.66, -20, x * 0.42, -42, 0, -52, -x * 0.34, -34, -x * 0.54, -13, -x * 0.78, -46, -x * 0.74, 0, -x * 0.8, 44, -x * 0.54, 13, -x * 0.34, 34, 0, 44, x * 0.42, 36, x * 0.66, 20])
	_sh(body, 0.5)
	_poly(_smooth([x * 0.2, -44, 0, -70, -x * 0.26, -58, -x * 0.3, -34, 0, -40]), "8a5a26")
	_poly(_smooth([x * 0.16, 36, 0, 62, -x * 0.12, 54, -x * 0.1, 34]), "8a5a26")
	_poly(body, "7a4c1e")
	_poly(_scaled(body, 0.955, Vector2(0, -2), Vector2(-1, -2)), "c98d3e")
	_poly(_smooth([x * 0.6, 14, x * 0.3, 14, -x * 0.3, 6, -x * 0.4, 16, 0, 36, x * 0.4, 30]), "f0cf8c")
	var sc := PackedVector2Array()
	for k in 7:
		for j in 4:
			var c := Vector2(x * 0.3 - k * x * 0.095 - (j % 2) * 6, -30 + j * 15.0)
			if absf(c.y) > 34 - k * 3.6:
				continue
			for i in 4:
				sc.append_array([c + Vector2.from_angle(-1.3 + i * 0.65) * 10 * Vector2(-1, 1), c + Vector2.from_angle(-1.3 + (i + 1) * 0.65) * 10 * Vector2(-1, 1)])
	_many(sc, 2.6, "8a5a26")
	_arc(x * 0.32, -2, 33, 1.75, 4.55, 5, "7a4c1e")
	_disc(x * 0.58, -13, 8.5, "fff6dc")
	_disc(x * 0.585, -13, 5, "1c1612")
	_arc(x * 0.72, 4, 12, 1.4, 2.9, 3.5, "7a4c1e")
	_many(_v([-x * 0.72, -30, -x * 0.6, -8, -x * 0.7, 0, -x * 0.58, 0, -x * 0.73, 30, -x * 0.6, 8]), 3, "8a5a26")
	for q: Array in [[-x * 0.24, -66, 19], [x * 0.5, 60, 21], [x * 0.24, 72, 18], [-x * 0.46, 60, 20]]:
		_disc(q[0], q[1], q[2], "e6a81c")
		_disc(q[0], q[1], q[2] * 0.85, "fff3b0")
		var l := PackedVector2Array()
		for k in 3:
			l.append_array([Vector2(q[0], q[1]) + Vector2.from_angle(k * PI / 3) * q[2] * 0.72, Vector2(q[0], q[1]) - Vector2.from_angle(k * PI / 3) * q[2] * 0.72])
		_disc(q[0], q[1], q[2] * 0.72, "ffd94a")
		_many(l, 2.5, "fff3b0")

static func _d_firbranch(h: float, _s: int) -> void:
	var x := h + 92.0
	var stem := _curve([-x, 14, -x * 0.4, -6, x * 0.3, 4, x * 0.96, -10])
	var tw := [[-0.72, -0.5, -62], [-0.62, -0.38, 66], [-0.3, -0.04, -74], [-0.18, 0.1, 70], [0.14, 0.4, -64], [0.26, 0.52, 62], [0.56, 0.78, -42], [0.6, 0.84, 40]]
	var dark := PackedVector2Array()
	var lite := PackedVector2Array()
	var frost := PackedVector2Array()
	var wood := PackedVector2Array()
	var limbs := [stem]
	for q: Array in tw:
		limbs.append(_curve([q[0] * x, 4, (q[0] + q[1]) * 0.5 * x, q[2] * 0.55, q[1] * x + 14, q[2]]))
	for li in limbs.size():
		var p: PackedVector2Array = limbs[li]
		for i in p.size() - 1:
			wood.append_array([p[i], p[i + 1]])
			var dir := (p[i + 1] - p[i]).normalized()
			for j in 2:
				var o := p[i].lerp(p[i + 1], j / 2.0)
				var l := 30.0 - 10.0 * i / p.size() + (i * 7 + j * 5) % 7
				for sd: float in [-1.0, 1.0]:
					var e := o + dir.rotated(sd * (0.75 + 0.1 * (j % 2))) * l
					if (i + j) % 2 == 0:
						dark.append_array([o, e])
					else:
						lite.append_array([o, o.lerp(e, 0.86)])
					if (i * 3 + j + li) % 7 == 0:
						frost.append_array([o.lerp(e, 0.72), e])
	var inv := _cur.affine_inverse().basis_xform(Vector2(0.65, 1.0) * _lift)
	_many(Transform2D(0, inv * 0.7) * (dark + lite), 9, Color(0, 0, 0, 0.16))
	_many(dark, 8, "1f6a3e")
	_many(Transform2D(0, Vector2(2, 3)) * lite, 6, "1f6a3e")
	_many(wood, 7, "7a4a26")
	_many(lite, 4.5, "5cb46e")
	_many(frost, 4.5, "e8f8ff")
	# fairy lights
	var w := _curve([-x + 6, 34, -x * 0.7, -22, -x * 0.38, 28, -x * 0.08, -26, x * 0.2, 28, x * 0.48, -22, x * 0.86, 22])
	_path(w, 3.5, "123a22")
	for k in 9:
		var q := w[4 + k * 5 if 4 + k * 5 < w.size() else w.size() - 1]
		var c := _pk(["ffd75a", "ff8a4a", "8fe0ff", "ff8ad0"], k)
		_disc(q.x, q.y, 24, Color(c, 0.16))
		_disc(q.x, q.y, 15, Color(c, 0.28))
		_oval(q.x, q.y + 2, 7, 10, c)
		_disc(q.x - 2, q.y - 1, 3, "ffffff")
	for q: Array in [[-x * 0.52, 56, 25, "c02c4c"], [x * 0.02, -54, 27, "e0b03c"], [x * 0.46, 58, 24, "8a5ac8"]]:
		_shd(q[0], q[1], q[2], 0.7)
		_box(q[0] - 6, q[1] - q[2] - 8, 12, 12, "f0d488", 3)
		_ball(q[0], q[1], q[2], Color(q[3]))
		_arc(q[0], q[1], q[2] * 0.62, 0.3, 2.8, 4, "ffffff88")

static func _peg(x: float, y: float, robe: Variant, hood: Variant, k := 1.0) -> void:
	var c := _col(robe)
	var p := _smooth([x - 14 * k, y - 8 * k, x, y - 14 * k, x + 14 * k, y - 8 * k, x + 22 * k, y + 38 * k, x, y + 44 * k, x - 22 * k, y + 38 * k])
	_sh(p, 0.4)
	_poly(p, c.darkened(0.3))
	_poly(_scaled(p, 0.88, Vector2(x, y + 14 * k), Vector2(-0.5, -1)), c)
	_seg(x, y + 8 * k, x, y + 36 * k, 3 * k, c.darkened(0.25))
	_disc(x, y - 12 * k, 16 * k, _col(hood).darkened(0.15))
	_disc(x, y - 9 * k, 11 * k, "f6cfa8")
	_disc(x - 4 * k, y - 9 * k, 1.8 * k, "3a2618")
	_disc(x + 4 * k, y - 9 * k, 1.8 * k, "3a2618")

static func _d_nativity(_h: float, _s: int) -> void:
	var roof := _v([-99, -14, 0, -88, 99, -14, 88, 2, 0, -62, -88, 2])
	_shb(-74, -30, 148, 116, 4, 1.2)
	_sh(roof, 1.4)
	_box(-74, -30, 148, 116, "4a2c18", 4)
	_poly(_v([-74, -20, 0, -76, 74, -20]), "4a2c18")
	_box(-68, -26, 136, 108, "7a4c2a", 3)
	var pl := PackedVector2Array()
	for k in 6:
		pl.append_array([Vector2(-50 + k * 20, -40 + absf(k - 2.5) * 6), Vector2(-50 + k * 20, 70)])
	_many(pl, 2.5, "5e3a1f")
	_oval(0, -8, 52, 42, "ffd98a30")
	_oval(0, 2, 34, 30, "ffe8a840")
	_poly(_ell(0, 74, 82, 17), "e0b850")
	var hay := PackedVector2Array()
	for k in 40:
		var p := Vector2(sin(k * 2.3) * 72, 74 + cos(k * 1.7) * 13)
		hay.append_array([p, p + Vector2.from_angle(k * 2.7) * 13])
	_many(hay, 2.6, "fbe08e")
	# ox and donkey looking in
	for q: Array in [[-52, "8a5a34", "f0dcc0"], [52, "8c8a90", "d8d6da"]]:
		_oval(q[0], -6, 13, 18, q[1])
		_oval(q[0], 6, 9, 8, q[2])
		_disc(q[0] - 5, -10, 2.2, "1c1612")
		_disc(q[0] + 5, -10, 2.2, "1c1612")
		_seg(q[0] - 10, -20, q[0] - 19, -30, 5, "f0e4cc" if q[0] < 0 else "6c6a70")
		_seg(q[0] + 10, -20, q[0] + 19, -30, 5, "f0e4cc" if q[0] < 0 else "6c6a70")
	_peg(-31, 26, "4f86c8", "f4f8ff")
	_peg(33, 24, "9a5a30", "6a3c1e")
	_seg(56, 0, 56, 66, 4, "d9a35c")
	_arc(50, 0, 6, PI, TAU, 4, "d9a35c")
	_many(_v([-17, 74, 11, 52, 17, 74, -11, 52]), 5, "5e3a1f")   # crib
	_box(-19, 42, 38, 18, "8f5c30", 4)
	_oval(0, 43, 17, 9, "fbe08e")
	_oval(3, 43, 11, 6, "ffffff")
	_disc(-8, 41, 5.5, "f6cfa8")
	for q: Array in [[-66, 72, 1.0], [70, 76, -1.0]]:   # sheep
		_shd(q[0], q[1], 14, 0.5)
		_poly(_blob(q[0], q[1], 15, 0.1, 7), "ffffff")
		_oval(q[0] + 13 * q[2], q[1] - 5, 7, 6, "4a4048")
	_poly(roof, "5e3a1f")
	_poly(_v([-94, -14, 0, -84, 94, -14, 86, -4, 0, -68, -86, -4]), "d9a94a")
	var th := PackedVector2Array()
	for k in 15:
		var t := (k + 0.5) / 15.0
		th.append_array([Vector2(-92 + t * 88, -14 - t * 66), Vector2(-88 + t * 86, -3 - t * 64), Vector2(92 - t * 88, -14 - t * 66), Vector2(88 - t * 86, -3 - t * 64)])
	_many(th, 3, "a97628")
	_poly(_v([-4, -84, 34, -99, 42, -92, 40, -84, 4, -70]), "ffe9a0")   # comet
	_poly(_starp(0, -78, 21, 9, 8), "ffc93a")
	_poly(_starp(0, -78, 13, 6, 8), "fff6cc")

static func _d_barszcz(_h: float, _s: int) -> void:
	_shd(0, 0, 99)
	_disc(0, 0, 99, "c99a34")
	_disc(-1, -1, 97, "ffffff")
	_ring(0, 0, 90, 4, "e6b84a")
	for k in 12:
		_at(0, 0, k * TAU / 12 + 0.2)
		_poly(_leafp(76, -7, 14, 4, 1.0), "4f9a5c")
		_disc(83, 0, 3.6, "d8323f")
	_at()
	_shd(0, 0, 72, 0.7)
	_disc(0, 0, 72, "cfd8e2")
	_disc(-1, -2, 70, "ffffff")
	_disc(0, 0, 62, "5c0a24")
	_disc(2, 3, 59, "a3123c")
	_disc(6, 8, 46, "b81c48")
	var sw := PackedVector2Array()
	for i in 30:
		var t := i / 29.0
		sw.append(Vector2(-20, 24) + Vector2.from_angle(t * TAU * 1.5) * (3.0 + t * 17.0))
	_path(sw, 5, "f7c8d2")
	for q: Array in [[-22, -26, 0.2], [20, -30, 1.3], [32, 6, 2.4], [14, 36, 3.6]]:   # uszka
		_at(q[0], q[1], q[2])
		_shd(0, 0, 16, 0.3)
		_poly(_smooth([-19, 5, -11, -14, 0, -18, 11, -14, 19, 5, 9, 13, 0, 9, -9, 13]), "c9a468")
		_poly(_smooth([-17, 3, -10, -12, 0, -16, 10, -12, 17, 3, 8, 10, 0, 6, -8, 10]), "f9e9c2")
		_arc(0, 6, 9, 3.7, 5.7, 2.5, "d9bd86")
		_disc(0, 7, 4.5, "e0c48c")
	_at()
	for q: Array in [[-42, -4], [2, 4], [-2, -48], [44, 28], [-6, 50]]:
		_poly(_leafp(q[0], q[1], 12, 3.5, q[0]), "6fb04a")
		_poly(_leafp(q[0], q[1], 10, 3, q[0] + 1.4), "8cc862")
	_arc(0, 0, 54, 3.4, 4.3, 4, "ff9ab088")

# ================================================================ desk
static func _d_raspi(h: float, _s: int) -> void:
	var x := h + 88.0
	_shb(-x, -82, x * 2, 164, 14)
	_box(-x, -82, x * 2, 164, "0f5c33", 14)
	_box(-x + 3, -80, x * 2 - 6, 157, "23914f", 12)
	_many(_v([-x + 40, 20, -20, 20, -20, 20, 0, 40, 0, 40, 40, 40, -x + 50, 34, -30, 34, 10, -30, 50, -30, 50, -30, 64, -44, -x + 60, 50, 20, 60]), 3, "46b574")
	for q: Array in [[-x + 13, -68], [-x + 13, 68], [x - 60, -68], [x - 60, 68]]:
		_disc(q[0], q[1], 9, "e8c25a")
		_disc(q[0], q[1], 5, "0f3a22")
	_box(-x + 26, -78, x * 1.16, 22, "15171b", 3)
	var pins := PackedVector2Array()
	for k in 16:
		for y: float in [-72.0, -62.0]:
			var px := -x + 32 + k * (x * 1.16 - 14) / 15.0
			pins.append_array([Vector2(px - 2.5, y), Vector2(px + 2.5, y)])
	_many(pins, 5, "f0cf72")
	_slab(-x * 0.42, -36, 58, 58, "c9ced6", 4, 5)
	_poly(_blob(-x * 0.42 + 29, -2, 13, 0.16, 5, 0.4), "d8325f")
	_poly(_leafp(-x * 0.42 + 29, -13, 14, 4, -2.3), "3d9a50")
	_poly(_leafp(-x * 0.42 + 29, -13, 14, 4, -0.8), "3d9a50")
	_slab(4, -24, 34, 42, "23262c", 3, 3)
	for y: float in [-52.0, 0.0, 48.0]:
		_shb(x - 50, y - 20, 62, 40, 3, 0.5)
		_slab(x - 50, y - 20, 62, 40, "dfe4ea", 3, 5)
		_box(x - 2, y - 13, 12, 26, "2f6fb8" if y == 0.0 else "2b2e35", 2)
	for k in 3:
		_slab(-x + 34 + k * 44, 58, 32, 27, "c9ced6", 3, 4)
	_disc(-x + 14, -40, 4.5, "ff5a48")
	_disc(-x + 14, -26, 4.5, "a6ff6a")

static func _d_phone(h: float, _s: int) -> void:
	var x := h + 94.0
	_shb(-x, -84, x * 2, 168, 30)
	_box(-x, -84, x * 2, 168, "15171b", 30)
	_box(-x + 3, -82, x * 2 - 6, 160, "565e6a", 28)
	_box(-x + 10, -74, x * 2 - 20, 146, "3a2f6e", 20)
	_poly(_v([-x + 24, 70, -x * 0.2, -72, x * 0.3, -72, -x * 0.3, 70]), "5a48a0")
	_disc(-x + 24, 0, 6, "15171b")
	_text(-x * 0.36, 0, "17:03", 50, "ffffff", PI / 2)
	for k in 2:
		_box(x * 0.06 + k * 52, -56, 42, 112, "ffffffe0", 10)
		_disc(x * 0.06 + 21 + k * 52, -38, 11, ["ff8a3c", "58c08a"][k])
		_seg(x * 0.06 + 14 + k * 52, -16, x * 0.06 + 14 + k * 52, 46, 5, "8a8fa0")
		_seg(x * 0.06 + 28 + k * 52, -16, x * 0.06 + 28 + k * 52, 26, 5, "b9becc")

static func _d_cactus(_h: float, s: int) -> void:
	var c := _pk(["f0a27a", "f4f0e6", "b08ad8"], s)
	_shd(0, 0, 97, 1.5)
	_disc(0, 0, 97, c.darkened(0.35))
	_disc(-2, -3, 92, c)
	_disc(0, 0, 76, "4a3324")
	_disc(1, 2, 73, "6b4a34")
	_shd(0, 0, 58, 0.6)
	var g := PackedVector2Array()
	var th := PackedVector2Array()
	for k in 10:
		var d := Vector2.from_angle(k * TAU / 10)
		g.append_array([d * 12, d * 58])
		for j in 4:
			var o := d.rotated(0.31) * (20.0 + j * 13)
			for e: float in [-0.7, 0.7]:
				th.append_array([o, o + d.rotated(0.31 + e) * 9])
	_poly(_blob(0, 0, 60, 0.05, 10, 1.57, 60), "2c6e3e")
	_poly(_blob(-1, -2, 56, 0.05, 10, 1.57, 60), "52a860")
	_many(g, 5, "2c6e3e")
	_many(th, 2.6, "f6f8dc")
	for k in 6:
		_poly(_leafp(4, -3, 24, 8, k * TAU / 6), "ff7fb2")
	_disc(4, -3, 8, "ffe06a")

static func _d_breadboard(h: float, _s: int) -> void:
	var x := h + 96.0
	_shb(-x, -86, x * 2, 172, 8)
	_box(-x, -86, x * 2, 172, "b9b4a6", 8)
	_box(-x + 2, -84, x * 2 - 4, 164, "f7f4ea", 7)
	_box(-x + 6, -5, x * 2 - 12, 10, "d2cdbe", 2)
	_many(_v([-x + 10, -76, x - 10, -76, -x + 10, 60, x - 10, 60]), 4, "e0483a")
	_many(_v([-x + 10, -58, x - 10, -58, -x + 10, 76, x - 10, 76]), 4, "3f74c4")
	var hs := PackedVector2Array()
	for k in 19:
		var px := -x + 14 + k * (x * 2 - 28) / 18.0
		for y: float in [-67.0, 68.0, -46.0, -34.0, -22.0, 18.0, 30.0, 42.0]:
			hs.append_array([Vector2(px - 2.7, y), Vector2(px + 2.7, y)])
	_many(hs, 5.4, "6b675e")
	_slab(-x * 0.42, -20, 72, 40, "23262c", 4, 4)
	_disc(-x * 0.42 + 10, 0, 5, "565e6a")
	for q: Array in [["ff8a3c", -x * 0.72, -34, -x * 0.5, -72, -x * 0.2, -28], ["9a62c8", x * 0.02, 36, x * 0.3, 88, x * 0.56, 30], ["e8c23c", x * 0.1, -30, x * 0.35, -70, x * 0.62, -20]]:
		var w := _curve([q[1], q[2], q[3], q[4], q[5], q[6]])
		_shl(w, 9, 0.5)
		_path(w, 9, _col(q[0]).darkened(0.35))
		_path(w, 5, q[0])
	for q: Array in [[x * 0.3, 10, "ff5a48"], [x * 0.52, 10, "9ae65a"], [x * 0.74, 10, "ffd23c"]]:
		_disc(q[0], q[1], 24, Color(_col(q[2]), 0.25))
		_ball(q[0], q[1], 14, Color(q[2]))

static func _d_glasses(h: float, _s: int) -> void:
	var d := h * 0.98
	for q: float in [-1.0, 1.0]:
		_at(q * d, 18)
		_ring(6, 9, 68, 13, Color(0, 0, 0, 0.14))
		_disc(0, 0, 66, "bfe4f040")
		_ring(0, 0, 68, 15, "4a2418")
		_ring(-1, -2, 68, 8, "b5622f")
		_poly(_v([-30, -46, -8, -56, -40, 34, -52, 18]), "ffffff70")
		_poly(_v([4, -58, 14, -56, -22, 48, -30, 42]), "ffffff50")
	_at()
	_arc(0, 14, maxf(d - 64, 12), PI + 0.2, TAU - 0.2, 14, "4a2418")
	for q: float in [-1.0, 1.0]:   # folded arms behind
		_shc(q * (d + 62), -22, -q * d * 0.5, -72 - q * 6, 7, 0.6)
		_cap(q * (d + 62), -22, q * (d + 58), -50, 9, "4a2418")
		_cap(q * (d + 58), -52, -q * d * 0.5, -72 - q * 6, 8, "4a2418")
		_cap(q * (d + 57), -53, -q * d * 0.5, -73 - q * 6, 4, "b5622f")

static func _d_floppy(_h: float, s: int) -> void:
	var c := _pk(["454b5c", "e0703a", "7a5ac0"], s)
	_shb(-86, -86, 172, 172, 7)
	_box(-86, -86, 172, 172, c.darkened(0.4), 7)
	_box(-83, -84, 166, 165, c, 6)
	_box(-50, -84, 104, 58, "7c8490", 3)
	_box(-48, -84, 98, 54, "d3dae2", 3)
	_box(16, -76, 20, 38, c.darkened(0.4), 2)
	_box(-66, -10, 132, 91, "fffdf2", 4)
	_box(-66, -10, 132, 20, "ffb04a", 4)
	_text(0, 32, ["DOOM", "TURBO.PAS", "BACKUP"][s % 3], [36, 21, 27][s % 3], "2b2e35")
	_many(_v([-54, 54, 54, 54, -54, 67, 54, 67]), 3, "aab6c4")
	_box(-78, 64, 9, 9, "15171b", 1)
	_box(70, 64, 9, 9, "15171b", 1)

static func _d_sodacan(_h: float, s: int) -> void:
	var c := _pk(["8ce03c", "ff7a3c", "b07af0"], s)
	_shd(0, 0, 97, 1.7)
	_disc(0, 0, 97, c.darkened(0.45))
	_disc(-2, -3, 93, c)
	_disc(0, 0, 84, "6f7885")
	_disc(-2, -2, 79, "e6ebf0")
	_disc(1, 2, 70, "b9c1cc")
	_oval(0, -36, 24, 19, "23262c")
	_poly(_rr(-16, -30, 32, 60, 15), "7c8490")
	_poly(_rr(-14, -30, 28, 56, 13), "f2f6fa")
	_oval(0, 12, 8, 9, "8a94a1")
	_disc(0, -10, 6, "8a94a1")
	_arc(0, 0, 60, 2.2, 3.6, 7, "ffffffcc")

static func _d_resistor(h: float, s: int) -> void:
	var x := h + 98.0
	_many(_v([-x, 0, -h * 0.4, 0, h * 0.4, 0, x, 0]), 22, "7c8490")
	_many(_v([-x, -4, -h * 0.4, -4, h * 0.4, -4, x, -4]), 9, "eef2f6")
	var p := _smooth([-h * 0.72, 0, -h * 0.66, -84, -h * 0.4, -92, -h * 0.26, -64, h * 0.26, -64, h * 0.4, -92, h * 0.66, -84, h * 0.72, 0, h * 0.66, 84, h * 0.4, 92, h * 0.26, 64, -h * 0.26, 64, -h * 0.4, 92, -h * 0.66, 84])
	_sh(p)
	_poly(p, "9a7440")
	_poly(_scaled(p, 0.93, Vector2.ZERO, Vector2(-1, -5)), "ecd09a")
	var cs := ["8a3a1c", "e8762c", "e0b43c", "7a4ac0", "3f9a50", "2b2e35"]
	for k in 4:
		var bx: float = [-0.48, -0.16, 0.08, 0.46][k] * h
		var by := 78.0 if k == 0 or k == 3 else 60.0
		_box(bx - 8, -by, 17, by * 2 - 6, cs[(s + k * 2) % 6], 3)

static func _d_paperclip(h: float, s: int) -> void:
	var c := _pk(["d3dae2", "ff8ab8", "ffc45a"], s)
	var x := h + 86.0
	var p := PackedVector2Array([Vector2(-x * 0.3, -26)])
	for q: Array in [[x * 0.5, 4, 30, -1.57, 1.57], [-x * 0.62, -4, 38, 1.57, 4.71], [x - 62, 0, 74 - 2, -1.57, 1.57]]:
		for i in 9:
			p.append(Vector2(q[0], q[1]) + Vector2.from_angle(lerpf(q[3], q[4], i / 8.0)) * q[2])
	p.append(Vector2(-x * 0.55, 72))
	_shl(p, 17)
	_path(p, 20, c.darkened(0.45))
	_path(Transform2D(0, Vector2(-1, -3)) * p, 11, c)

static func _d_laptop(h: float, _s: int) -> void:
	var x := h + 93.0
	_shb(-x, -98, x * 2, 196, 8, 1.3)
	_box(-x, -98, x * 2, 104, "15171b", 9)   # screen
	_box(-x + 3, -96, x * 2 - 6, 100, "2b2f3a", 8)
	_box(-x + 9, -90, x * 2 - 18, 86, "1a2036", 3)
	_box(-x + 9, -90, x * 2 - 18, 9, "39415e", 2)
	for k in 3:
		_disc(-x + 16 + k * 8, -85.5, 2.6, ["ff6a5a", "ffc84a", "5ad07a"][k])
	_box(-x + 9, -81, 34, 77, "232a45", 0)
	_lines(-x + 14, -74, 22, 8, 8.5, 3, "6f7aa8", 1)
	var code := [["ff8ad0", [[0, 14], [0, 20], [2, 12], [1, 16], [0, 10]]], ["7ae0ff", [[18, 34], [24, 30], [30, 24], [22, 44], [14, 20]]], ["ffd27a", [[58, 24], [60, 34], [62, 30], [74, 20], [40, 34]]], ["a6f08a", [[88, 22], [100, 30], [98, 14], [100, 26], [80, 16]]]]
	var at := [0, 2, 3, 5, 7]
	for c: Array in code:
		var p := PackedVector2Array()
		for i in 5:
			var ind: float = [0, 8, 16, 8, 0][i]
			for j in 2:
				var y: float = -74.0 + (at[i] + j * (1 if i in [0, 2, 3] else 0)) * 8.5
				var a: float = -x + 50 + ind + c[1][i][0] * 1.1 + j * 7
				p.append_array([Vector2(a, y), Vector2(minf(a + c[1][i][1] * (1.1 - j * 0.35), x - 14), y)])
		_many(p, 4, c[0])
	_poly(_v([x - 60, -90, x - 34, -90, x - 74, -4, x - 100, -4]), "ffffff10")
	_box(-x + 14, 3, x * 2 - 28, 9, "3a404c", 3)   # hinge
	_box(-x, 8, x * 2, 90, "6b7480", 9)   # deck
	_box(-x + 2, 9, x * 2 - 4, 85, "c9d0d9", 8)
	_box(-x + 13, 15, x * 2 - 26, 45, "8f98a5", 4)
	var keys := PackedVector2Array()
	for r in 4:
		for k in 14:
			var w := (x * 2 - 32) / 14.0
			if r == 3 and k > 3 and k < 9:
				continue
			keys.append_array([Vector2(-x + 17 + k * w, 21 + r * 11), Vector2(-x + 17 + (k + 0.8) * w, 21 + r * 11)])
	keys.append_array([Vector2(-x + 17 + (x * 2 - 32) / 14.0 * 4, 54), Vector2(-x + 17 + (x * 2 - 32) / 14.0 * 8.8, 54)])
	_many(keys, 8.6, "2b2f3a")
	_box(-30, 65, 60, 26, "8f98a5", 4)
	_box(-29, 66, 58, 24, "dbe1e8", 4)
	_poly(Transform2D(0.2, Vector2(-x + 36, 77)) * _rr(-14, -8, 28, 16, 3), "ff8a3c")
	_poly(Transform2D(-0.1, Vector2(x - 34, 78)) * _rr(-13, -8, 26, 16, 3), "7a5ac0")
	_disc(x - 34, 78, 5, "ffffff")

static func _d_mechkeyboard(h: float, _s: int) -> void:
	var x := h + 94.0
	var coil := PackedVector2Array()
	for i in 90:
		var t := i / 89.0
		coil.append(Vector2(x * 0.5 - t * 110 + cos(t * 70) * 7, -88 + sin(t * 70) * 9 - 2))
	_path(coil, 7, "8a3a86")
	_path(coil, 3.5, "ff8ad0")
	_shb(-x, -74, x * 2, 160, 16, 1.4)
	for k in 6:   # light spilling out from under it
		_box(-x - 5 + k * (x * 2 + 10) / 6.0, -79, (x * 2 + 10) / 6.0, 170, Color.from_hsv(fmod(0.46 + k * 0.09, 1.0), 0.7, 1.0, 0.4), 16 if k in [0, 5] else 0)
	_box(-x, -74, x * 2, 160, "0f1116", 15)
	_box(-x + 3, -72, x * 2 - 6, 153, "3a3f4e", 13)
	_box(-x + 11, -64, x * 2 - 22, 138, "14161d", 8)
	var u := (x * 2 - 28) / 16.0
	var rows := [[1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2], [1.5, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1.5, 1], [1.75, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2.25, 1], [2.25, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1.75, 1, 1], [1.25, 1.25, 1.25, 6.25, 1, 1, 1, 1, 1, 1]]
	var glow := PackedVector2Array()
	var a := PackedVector2Array()
	var at := PackedVector2Array()
	var m := PackedVector2Array()
	var mt := PackedVector2Array()
	for r in 5:
		var px := -x + 14.0
		var y := -50.0 + r * 27.5
		glow.append_array([Vector2(-x + 12, y + 13), Vector2(x - 12, y + 13)])
		for k: int in rows[r].size():
			var w: float = rows[r][k] * u
			var mod: bool = rows[r][k] != 1 and rows[r][k] < 6
			(m if mod else a).append_array([Vector2(px + 1.5, y), Vector2(px + w - 1.5, y)])
			(mt if mod else at).append_array([Vector2(px + 4.5, y - 2), Vector2(px + w - 4.5, y - 2)])
			px += w
	_many(glow, 5, "ff5ad8")
	_many(a, 24, "a9a5b8")
	_many(at, 17, "f6f2ea")
	_many(m, 24, "3f3670")
	_many(mt, 17, "7564c0")
	_box(-x + 15.5, -62, u - 3, 24, "b04a1c", 4)
	_box(-x + 18.5, -60, u - 9, 17, "ff9a4a", 3)
	_disc(x - 27, -50, 13, "0f1116")
	_disc(x - 28, -51, 11, "d3dae2")
	_seg(x - 28, -51, x - 24, -59, 3, "565e6a")
	for q: Array in [["W", 2.0, 1], ["A", 2.25, 2], ["S", 3.25, 2], ["D", 4.25, 2]]:
		var kx: float = -x + 14 + (q[1] + (1.0 if q[0] == "W" else 0.0)) * u
		_text(kx, -52 + q[2] * 27.5, q[0], 12, "e0553a")

static func _d_monitorfoot(h: float, _s: int) -> void:
	var x := h + 98.0
	_poly(_v([-x + 14, -48, x - 14, -48, x * 0.72, 98, -x * 0.72, 98]), "e4f6ff28")   # screen light on the desk
	_poly(_v([-x + 30, -48, x - 30, -48, x * 0.5, 60, -x * 0.5, 60]), "e4f6ff28")
	var base := _smooth([-66, -30, 0, -40, 66, -30, 78, 24, 66, 72, 0, 82, -66, 72, -78, 24])
	_sh(base, 0.8)
	_poly(base, "565e6a")
	_poly(_scaled(base, 0.95, Vector2(0, 20), Vector2(-1, -2)), "cdd4dd")
	_poly(_scaled(base, 0.82, Vector2(0, 20), Vector2(-1, -2)), "dfe5eb")
	_shb(-17, -50, 34, 78, 8, 1.2)
	_box(-17, -56, 34, 82, "565e6a", 9)
	_box(-14, -56, 26, 78, "aab4c0", 7)
	_ring(-1, 10, 8, 3, "7c8490")
	# things people park on a monitor foot
	_shb(28, 18, 36, 36, 3, 0.4)
	_poly(Transform2D(0.2, Vector2(44, 34)) * _rr(-19, -19, 38, 38, 2), "ffe26a")
	_text(44, 34, "PIN?", 14, "5a4a1c", 0.2)
	for q: Array in [[-46, 36, "e8c25a"], [-36, 48, "c8804a"], [-52, 52, "d3dae2"]]:
		_disc(q[0], q[1], 11, _col(q[2]).darkened(0.4))
		_disc(q[0] - 1, q[1] - 1, 9, q[2])
	_shb(-x, -98, x * 2, 46, 8, 2.2)
	_box(-x + 30, -99, x * 2 - 60, 30, "15171b", 14)
	_box(-x, -88, x * 2, 40, "15171b", 8)
	_box(-x + 3, -86, x * 2 - 6, 27, "464c58", 7)
	_box(-x + 6, -56, x * 2 - 12, 7, "bfeaff", 3)
	_slab(-15, -96, 30, 22, "2b2e35", 6, 4)   # webcam
	_disc(0, -78, 6, "6fb8e0")
	_disc(x - 20, -73, 4, "7ae08a")
	_many(_v([-x + 24, -72, -34, -72, 34, -72, x - 34, -72]), 3, "2b2e35")

static func _d_solderstation(h: float, _s: int) -> void:
	var x := h + 94.0
	_shb(-x, -88, x * 1.06, 150, 12, 1.6)   # control box
	_box(-x, -88, x * 1.06, 150, "15305c", 12)
	_box(-x + 4, -85, x * 1.06 - 8, 140, "3f78c0", 10)
	_box(-x + 12, -76, x * 1.06 - 24, 60, "23262c", 7)
	_box(-x + 18, -70, x * 0.6, 48, "3a0d08", 4)
	_text(-x + 18 + x * 0.3, -46, "350°", 38, "ff6a3c")
	for k in 3:
		_disc(-x * 0.16, -64 + k * 17, 5, ["7ae08a", "ffc84a", "565e6a"][k])
	_disc(-x + 40, 20, 25, "15305c")
	_disc(-x + 39, 18, 22, "e6ebf0")
	_seg(-x + 39, 18, -x + 52, 4, 5, "e0553a")
	_disc(-x * 0.3, 20, 13, "15171b")
	_disc(-x * 0.3, 20, 8, "9aa5b4")
	_slab(-x + 78, 6, 26, 28, "e0553a", 5, 4)
	var w := _curve([-x * 0.3, 20, -x * 0.24, 84, x * 0.1, 96, x * 0.4, 84, x * 0.9, 88, x * 0.95, 52])
	_shl(w, 10, 0.6)
	_path(w, 11, "15171b")
	_path(w, 5, "464c58")
	# iron in its spring holder
	_shb(x * 0.2, -92, x * 0.78, 74, 10, 1.0)
	_box(x * 0.2, -92, x * 0.78, 74, "23262c", 12)
	_box(x * 0.2 + 4, -89, x * 0.78 - 8, 66, "565e6a", 10)
	_box(x * 0.24, -83, 42, 50, "a9761c", 6)   # sponge
	_box(x * 0.24, -83, 42, 46, "ffd64a", 6)
	_disc(x * 0.24 + 14, -66, 4, "d9a92e")
	_disc(x * 0.24 + 30, -52, 5, "d9a92e")
	_shc(x * 0.88, 46, x * 0.72, -52, 14, 1.4)
	_seg(x * 0.72, -52, x * 0.68, -76, 5, "8a94a1")
	_rod(x * 0.72, -52, x * 0.77, -20, 7, "d3dae2")
	var sp := PackedVector2Array()
	for k in 7:
		var q := Vector2(x * 0.70, -62).lerp(Vector2(x * 0.79, -8), k / 6.0)
		sp.append_array([q + Vector2(-15 - k, 4), q + Vector2(15 + k, -4)])
	_many(sp, 5, "aab4c0")
	_cap(x * 0.8, 0, x * 0.94, 58, 14, "15171b")
	_cap(x * 0.8 - 1, -1, x * 0.94 - 1, 56, 10, "ff8a3c")
	_cap(x * 0.8, 0, x * 0.82, 8, 15, "2b2e35")
	# solder reel
	_shd(x * 0.34, 34, 34, 0.9)
	_disc(x * 0.34, 34, 35, "15171b")
	_disc(x * 0.34 - 1, 33, 32, "3f4552")
	for k in 3:
		_ring(x * 0.34, 34, 27 - k * 5, 4, "d3dae2" if k % 2 == 0 else "aab4c0")
	_disc(x * 0.34, 34, 11, "15171b")
	_path(_curve([x * 0.34 + 24, 44, x * 0.34 + 44, 58, x * 0.34 + 30, 72, x * 0.34 + 50, 78]), 3.5, "d3dae2")

# ================================================================ garden
static func _d_birdbath(_h: float, _s: int) -> void:
	_shd(0, 0, 98, 1.7)
	_disc(0, 0, 98, "7f7a70")
	_disc(-1, -2, 95, "cfc8ba")
	for k in 12:
		_at(0, 0, k * TAU / 12)
		_box(81, -14, 11, 28, "b5ad9d", 4)
	_at()
	_disc(0, 0, 77, "8d8779")
	_disc(2, 3, 74, "3f92bf")
	_disc(3, 5, 66, "62b6dd")
	_ring(16, 14, 24, 3.5, "bfe8f8")
	_ring(16, 14, 38, 3, "bfe8f888")
	_arc(0, 0, 60, 3.3, 4.4, 6, "ffffffaa")
	_at(-36, -34, 0.8)   # sparrow on the rim
	_shc(-16, 0, 14, 0, 15, 0.6)
	_poly(_v([-20, -6, -52, -11, -50, 9, -20, 6]), "5e3f26")
	_oval(-4, 0, 26, 17, "8f6238")
	_oval(-8, -9, 19, 7, "6b4728", 0.12)
	_oval(-8, 9, 19, 7, "6b4728", -0.12)
	_disc(19, 0, 13, "a87444")
	_poly(_v([30, -5, 41, 0, 30, 5]), "f0b03c")
	_disc(23, -7, 2.6, "1c1612")
	_disc(23, 7, 2.6, "1c1612")
	_at()
	_poly(_leafp(30, -44, 28, 9, 0.6), "e0a03c")

static func _d_strawhat(_h: float, _s: int) -> void:
	_shd(0, 0, 97)
	_disc(0, 0, 98, "a87a2c")
	_disc(-1, -2, 95, "f0d080")
	for k in 4:
		_ring(0, 0, 88 - k * 9, 2.5, "cfa34a")
	var m := PackedVector2Array()
	for k in 40:
		var d := Vector2.from_angle(k * TAU / 40)
		m.append_array([d * (92 if k % 2 == 0 else 84), d * 98])
	_many(m, 3, "a87a2c")
	_shd(0, 0, 54, 1.1)
	_disc(0, 0, 57, "b0443c")
	_disc(-1, -1, 54, "e0685a")
	_disc(-1, -2, 47, "f7dc92")
	_oval(-4, -4, 26, 14, "d9b458", 0.3)
	_oval(-3, -6, 24, 11, "e8c870", 0.3)
	_arc(0, 0, 36, 3.4, 5.4, 3, "cfa34a")
	_poly(_v([44, 26, 82, 40, 74, 50, 66, 48, 64, 62, 36, 40]), "b0443c")
	_poly(_blob(48, 34, 15, 0.26, 6, 0, 30), "ffffff")
	_disc(48, 34, 6, "ffc83c")

static func _d_molehill(_h: float, s: int) -> void:
	_sh(_blob(0, 6, 90, 0.05, 7, 1.0), 0.5)
	_poly(_blob(0, 4, 92, 0.05, 7, 1.0), "4a3220")
	_poly(_blob(-2, -2, 80, 0.06, 6, 2.0), "6b4a30")
	_poly(_blob(-6, -10, 58, 0.08, 6, 0.4), "85603f")
	for q: Array in [[-60, 34, 11], [54, -44, 9], [62, 30, 13], [-46, -52, 10], [10, 72, 10], [-74, -6, 8]]:
		_disc(q[0], q[1], q[2], "4a3220")
		_disc(q[0] - 2, q[1] - 3, q[2] * 0.75, "9a7350")
	if s % 3 == 2:
		_poly(_blob(-4, -8, 34, 0.08, 5), "2a1a10")
		return
	_oval(-4, 0, 38, 32, "2a1a10")   # someone is at home
	_oval(-4, -10, 30, 31, "3c3a46")
	_oval(-6, -14, 24, 23, "565466")
	_oval(-4, 7, 12, 10, "f0a0a0")
	_disc(-4, 11, 6.5, "e0708a")
	for q: float in [-1.0, 1.0]:
		_disc(-4 + q * 11, -7, 4.5, "ffffff")
		_disc(-4 + q * 11, -6, 2.6, "15121a")
		_oval(-4 + q * 34, 13, 13, 9, "e8a098", q * 0.5)
		_many(_v([-4 + q * 40, 14, -4 + q * 46, 22, -4 + q * 34, 17, -4 + q * 37, 25]), 3, "fff0e6")

static func _d_pumpkin(_h: float, s: int) -> void:
	_sh(_blob(0, 0, 94, 0.045, 9))
	_poly(_blob(0, 0, 97, 0.045, 9), "a8480f")
	for k in 9:
		var d := Vector2.from_angle(k * TAU / 9 + 0.17) * 50
		_oval(d.x, d.y, 45, 26, "f0842a" if k % 2 == 0 else "e87520", d.angle())
	for k in 9:
		var d := Vector2.from_angle(k * TAU / 9 + 0.17)
		_seg(d.x * 26, d.y * 26 - 6, d.x * 78, d.y * 78 - 6, 7, "ffab58")
	_disc(0, 0, 24, "a8480f")
	_poly(_starp(0, 0, 25, 14, 5, s * 0.4), "4b7a30")
	_shc(0, 0, 22, -20, 9, 0.5)
	_rod(0, 0, 22, -20, 9, "7da04a")
	_path(_curve([14, 10, 44, 24, 40, 46, 62, 44, 60, 62]), 4.5, "4b7a30")

static func _d_hedgehog(h: float, _s: int) -> void:
	var x := h + 96.0
	var body := _smooth([-x, 0, -x * 0.8, -66, -x * 0.1, -90, x * 0.42, -62, x * 0.62, -32, x, -6, x, 6, x * 0.62, 32, x * 0.42, 62, -x * 0.1, 90, -x * 0.8, 66])
	_sh(body)
	_poly(_smooth([x * 0.3, -52, x * 0.62, -34, x * 0.98, -8, x * 0.98, 8, x * 0.62, 34, x * 0.3, 52]), "e8c79a")
	for q: float in [-1.0, 1.0]:
		_disc(x * 0.46, q * 40, 14, "b58a5c")
		_disc(x * 0.47, q * 40, 8, "f0b0a0")
		_disc(x * 0.7, q * 17, 7, "1c1612")
		_disc(x * 0.71, q * 17 - 2, 2.4, "ffffff")
	_disc(x * 0.98, 0, 11, "1c1612")
	var p := _ell(-x * 0.22, 0, x * 0.7, 82)
	_poly(p, "5a3c26")
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	for r in 5:
		for k in 24 - r * 4:
			var d := Vector2.from_angle((k + 0.5 * (r % 2)) * TAU / (24 - r * 4))
			var o := Vector2(-x * 0.22, 0) + Vector2(d.x * x * 0.68, d.y * 80) * (1.0 - r * 0.2)
			(a if (k + r) % 2 == 0 else b).append_array([o * 1.0, o + (d + Vector2(-0.7, 0)).normalized() * 24])
	_many(a, 6, "3a2616")
	_many(b, 5, "c09a6c")
	_poly(_leafp(-x * 0.5, -10, 46, 14, 0.5), "e0a03c")   # leaf it carries
	_seg(-x * 0.5, -10, -x * 0.5 + 34, 9, 3, "a86a1c")

static func _d_gloves(h: float, s: int) -> void:
	var c := _pk(["f0a03c", "b87ad8"], s)
	for g in 2:
		_at(-h * 0.5 + g * h * 0.9, -24 + g * 46, -0.35 + g * 0.55, 0.82)
		var p := _smooth([-96, -34, -34, -36, -4, -44, 26, -74, 40, -62, 28, -34, 44, -34, 88, -36, 92, -22, 60, -14, 98, -10, 100, 6, 62, 6, 92, 14, 90, 30, 58, 26, 74, 38, 68, 50, 34, 44, -30, 38, -96, 36], 5)
		_sh(p, 0.7)
		_poly(p, c.darkened(0.35))
		_poly(_scaled(p, 0.92, Vector2.ZERO, Vector2(-1, -2)), c)
		_box(-98, -36, 34, 74, "5a8a3c", 8)
		_box(-94, -32, 24, 62, "84b858", 6)
		for q: Array in [[-8, 0, 11], [14, 18, 8], [16, -18, 8]]:
			_disc(q[0], q[1], q[2], c.lightened(0.45))
	_at()

static func _d_butterfly(_h: float, s: int) -> void:
	var c := _pk(["ff9a3c", "b884f0", "ffffff", "ff86b4"], s)
	for q: float in [-1.0, 1.0]:
		var up := _smooth([4, q * 6, 34, q * 34, 74, q * 88, 88, q * 60, 66, q * 20])
		var lo := _smooth([-2, q * 6, -20, q * 46, -58, q * 74, -76, q * 40, -40, q * 10])
		_sh(up, 1.2)
		_sh(lo, 1.2)
		_poly(lo, "2f2438")
		_poly(_scaled(lo, 0.8, Vector2(-42, q * 38)), c.lightened(0.25) if c != Color.WHITE else Color("ffe9a0"))
		_poly(up, "2f2438")
		_poly(_scaled(up, 0.8, Vector2(56, q * 46)), c)
		_disc(66, q * 62, 9, "2f2438")
		_disc(66, q * 62, 5, "ffffff")
		_disc(-52, q * 48, 7, "2f2438")
		_path(_curve([38, q * 3, 62, q * 8, 84, q * 24]), 4, "2f2438")
	_cap(-44, 0, 34, 0, 9, "2f2438")
	_disc(38, 0, 11, "2f2438")
	_seg(-36, -3, 22, -3, 4, "8a7a98")

static func _d_carrot(h: float, _s: int) -> void:
	var x := h + 96.0
	for k in 5:
		var f := _leafp(-h * 0.72, 0, 118 - absf(k - 2) * 12, 24, PI + (k - 2) * 0.33)
		_poly(f, "3c7f34" if k % 2 == 0 else "62ae4a")
	var p := _smooth([-h * 0.92, 0, -h * 0.84, -58, -h * 0.4, -68, h * 0.5, -36, x, 0, h * 0.5, 36, -h * 0.4, 68, -h * 0.84, 58])
	_sh(p)
	_poly(p, "b8560f")
	_poly(_scaled(p, 0.93, Vector2.ZERO, Vector2(-1, -5)), "ff8a2c")
	_many(_v([-h * 0.5, -56, -h * 0.4, -20, -h * 0.1, 52, 0, 20, h * 0.2, -46, h * 0.28, -20, h * 0.6, 28, h * 0.66, 8]), 8, "d0661a")
	_seg(-h * 0.5, -30, h * 0.5, -16, 10, "ffb870")

static func _d_ladybird(_h: float, _s: int) -> void:
	var lg := _v([-40, -60, -56, -92, 0, -70, 0, -98, 36, -60, 54, -88, -40, 60, -56, 92, 0, 70, 0, 98, 36, 60, 54, 88])
	_many(lg, 9, "1c1518")
	_shd(0, 0, 80)
	_disc(56, 0, 38, "1c1518")
	_disc(72, -16, 9, "ffffff")
	_disc(72, 16, 9, "ffffff")
	_path(_curve([84, -12, 96, -22, 99, -34]), 5, "1c1518")
	_path(_curve([84, 12, 96, 22, 99, 34]), 5, "1c1518")
	_disc(-8, 0, 78, "8f1c14")
	_disc(-10, -3, 74, "f04a30")
	_disc(-30, -30, 24, "ff8468")
	_seg(-84, 0, 68, 0, 7, "1c1518")
	for q: Array in [[-46, -34, 13], [-46, 34, 13], [4, -44, 14], [4, 44, 14], [-14, -16, 9], [-14, 16, 9], [42, -22, 10], [42, 22, 10]]:
		_disc(q[0], q[1], q[2], "1c1518")

static func _d_leaf(h: float, s: int) -> void:
	var c := _pk(["e8a030", "d8642c", "c8b43c", "b0502c"], s)
	var x := h + 94.0
	var p := PackedVector2Array()
	for i in 25:   # oak-like lobes
		var t := i / 24.0
		p.append(Vector2(-x * 0.7 + t * x * 1.7, -sin(PI * pow(t, 0.8)) * (62 + 24 * absf(sin(t * PI * 3.5)))))
	for i in range(23, 0, -1):
		var t := i / 24.0
		p.append(Vector2(-x * 0.7 + t * x * 1.7, sin(PI * pow(t, 0.8)) * (62 + 24 * absf(sin(t * PI * 3.5)))))
	_sh(p, 0.7)
	_poly(p, c.darkened(0.3))
	_poly(_scaled(p, 0.92, Vector2(x * 0.1, 0), Vector2(-1, -4)), c)
	var m := _v([-x, 6, -x * 0.6, 0, -x * 0.6, 0, x * 0.8, 0])
	for k in 4:
		var a := -x * 0.35 + k * x * 0.28
		m.append_array([Vector2(a, 0), Vector2(a + x * 0.2, -44), Vector2(a, 0), Vector2(a + x * 0.2, 44)])
	_many(m, 7, c.darkened(0.4))

static func _d_barbecue(_h: float, _s: int) -> void:
	for q: float in [-1.0, 1.0]:
		_shb(q * 90 - 10, -30, 20, 60, 8, 1.6)
		_box(q * 90 - 10, -30, 20, 60, "6b4526", 9)
		_box(q * 90 - 8, -28, 14, 54, "c98a4c", 7)
	_shd(0, 0, 90, 1.8)
	_disc(0, 0, 90, "15171b")
	_disc(-1, -2, 87, "4a505c")
	_disc(0, 0, 80, "15171b")
	_disc(0, 0, 77, "3a1a12")
	for k in 26:   # coals
		var d := Vector2.from_angle(k * 2.4) * sqrt((k + 0.5) / 26.0) * 70
		_poly(_blob(d.x, d.y, 11, 0.16, 5, k, 12), ["5a2a1c", "e8501c", "ff9a34", "8a3318"][k % 4])
	var g := PackedVector2Array()
	for k in 15:
		var y := -70.0 + k * 10
		var w := sqrt(maxf(0.0, 77.0 * 77.0 - y * y))
		g.append_array([Vector2(-w, y), Vector2(w, y)])
	_many(g, 2.8, "c3cad4")
	_many(_v([-30, -71, -30, 71, 30, -71, 30, 71]), 4, "9aa5b4")
	_ring(0, 0, 77, 4, "c3cad4")
	for q: Array in [[-46, -30, -8, -46], [-40, -10, -2, -26]]:   # kiełbasa
		_shc(q[0], q[1], q[2], q[3], 9, 0.3)
		_cap(q[0], q[1], q[2], q[3], 10, "6e2412")
		_cap(q[0] - 0.5, q[1] - 1.5, q[2] - 0.5, q[3] - 1.5, 7.5, "c4552c")
		var a := Vector2(q[0], q[1])
		var b := Vector2(q[2], q[3])
		var ct := PackedVector2Array()
		for k in 4:
			ct.append_array([a.lerp(b, 0.12 + k * 0.25) + Vector2(-2, -6), a.lerp(b, 0.12 + k * 0.25) + Vector2(4, 5)])
		_many(ct, 2.5, "6e2412")
	var st := _smooth([14, -52, 42, -58, 62, -36, 50, -14, 26, -10, 12, -28])
	_sh(st, 0.3)
	_poly(st, "5a2414")
	_poly(_scaled(st, 0.88, Vector2(36, -34), Vector2(-1, -2)), "9a4a2c")
	_many(_v([22, -46, 36, -18, 32, -50, 48, -20, 44, -52, 58, -30]), 3, "5a2414")
	_rod(-46, 24, -14, 40, 11, "ffc93c")   # corn
	_many(_v([-44, 17, -48, 30, -36, 21, -40, 34, -28, 25, -32, 38, -20, 29, -24, 42]), 2, "d99a1c")
	_seg(-4, 52, 66, 14, 3.5, "d9a35c")   # skewer
	for k in 5:
		_at(8 + k * 12, 45.5 - k * 6.5, -0.5)
		_box(-6, -10, 12, 20, ["e0483a", "8cc05a", "a8643c", "ffc93c", "a05ab0"][k], 4)
	_at()

static func _d_wheelbarrow(h: float, _s: int) -> void:
	var x := h + 96.0
	for q: float in [-1.0, 1.0]:
		_shc(-x + 10, q * 62, x * 0.5, q * 40, 7, 1.6)
		_rod(-x + 10, q * 62, x * 0.62, q * 26, 7, "c98a4c")
		_cap(-x + 8, q * 62, -x + 44, q * 58, 11, "23262c")
		_cap(-x + 8, q * 62 - 3, -x + 44, q * 58 - 3, 6, "5a616e")
	_shb(x * 0.66, -14, x * 0.34, 28, 12, 1.0)
	_box(x * 0.66, -15, x * 0.34, 30, "15171b", 13)
	_box(x * 0.7, -7, x * 0.26, 12, "565e6a", 5)
	_seg(x * 0.83, -30, x * 0.83, 30, 6, "8a94a1")
	var tub := _smooth([-x * 0.56, -72, 0, -88, x * 0.5, -74, x * 0.7, -40, x * 0.7, 40, x * 0.5, 74, 0, 88, -x * 0.56, 72, -x * 0.62, 0])
	_sh(tub, 1.8)
	_poly(tub, "1f6a58")
	_poly(_scaled(tub, 0.975, Vector2.ZERO, Vector2(-1, -2)), "42b394")
	var ins := _scaled(tub, 0.87, Vector2(0, 0))
	_poly(ins, "1f6a58")
	_poly(_scaled(tub, 0.83, Vector2.ZERO, Vector2(2, 3)), "4a3220")
	_poly(_blob(-20, 2, 56, 0.09, 6, 1.0), "644529")
	_poly(_blob(34, -4, 46, 0.09, 5, 2.0), "6f4e30")
	for q: Array in [[-70, 30], [58, 38], [-54, -44], [10, 48], [66, -30]]:
		_disc(q[0], q[1], 6, "8a6540")
	for q: Array in [[-46, 8, "ff86b4"], [2, -22, "ffffff"], [44, 12, "ffb03c"]]:   # seedlings
		for k in 6:
			_poly(_leafp(q[0], q[1], 30, 9, k * TAU / 6 + q[0]), "3f8a3a" if k % 2 == 0 else "6dbb50")
		_poly(_blob(q[0], q[1], 15, 0.24, 6, 0, 36), q[2])
		_disc(q[0], q[1], 6, "ffd84a" if q[2] != "ffb03c" else "8a4a1c")
	_shc(-x * 0.36, 52, x * 0.36, 44, 5, 0.5)
	_rod(-x * 0.42, 56, x * 0.24, 46, 5, "d9a35c")
	_poly(_smooth([x * 0.22, 32, x * 0.44, 30, x * 0.54, 42, x * 0.46, 56, x * 0.24, 60]), "6b7480")
	_poly(_smooth([x * 0.24, 34, x * 0.43, 33, x * 0.51, 42, x * 0.44, 52, x * 0.25, 56]), "c3cad4")

static func _d_sleepcat(_h: float, s: int) -> void:
	var c := _pk(["f0a04c", "9aa0ae"], s)
	var d := c.darkened(0.28)
	var o := c.darkened(0.45)
	var body := _smooth([-88, 4, -78, -52, -30, -86, 30, -84, 78, -48, 92, 6, 72, 60, 24, 86, -32, 82, -74, 52])
	_sh(body, 1.3)
	_poly(body, o)
	_poly(_scaled(body, 0.96), c)
	_poly(_smooth([-60, 0, -48, -40, -8, -58, 40, -50, 62, -10, 50, 30, 10, 40, -36, 34]), c.lightened(0.12))
	for k in 6:   # stripes across the back
		var a := -2.75 + k * 0.5
		var e := Vector2.from_angle(a)
		_path(_curve([e.x * 84, e.y * 78, e.x * 66 + 5, e.y * 62, e.x * 50, e.y * 46]), 10, d)
	# tail wrapped round the front
	_disc(78, 8, 12.5, c)
	var t := _curve([79, 6, 78, 34, 62, 70, 22, 84, -26, 76, -56, 56])
	_path(t, 32, o)
	_path(t, 25, c)
	_disc(-56, 56, 16, o)
	_disc(-55, 56, 12.5, "fff4e4")
	for k in 4:
		var q := t[4 + k * 6]
		var n := (t[5 + k * 6] - q).normalized().orthogonal() * 12
		_seg(q.x - n.x, q.y - n.y, q.x + n.x, q.y + n.y, 8, d)
	# head tucked in
	_at(-34, 14, -0.25)
	for q: float in [-1.0, 1.0]:
		_poly(_v([q * 14, -28, q * 40, -52, q * 40, -12]), o)
		_poly(_v([q * 19, -28, q * 36, -44, q * 36, -16]), "f7b8b0")
	_sh(_ell(0, 0, 42, 35), 0.5)
	_oval(0, 0, 43, 36, o)
	_oval(0, -1, 40, 33, c)
	_many(_v([0, -32, 0, -16, -11, -30, -8, -17, 11, -30, 8, -17]), 6, d)
	_oval(0, 14, 19, 13, "fff4e4")
	_arc(-18, -2, 8, 0.2, 2.94, 3.5, "3a2618")
	_arc(18, -2, 8, 0.2, 2.94, 3.5, "3a2618")
	_poly(_v([-5, 6, 5, 6, 0, 12]), "e0707a")
	_many(_v([0, 12, -7, 18, 0, 12, 7, 18]), 2.5, "3a2618")
	_many(_v([-20, 12, -50, 8, -20, 16, -50, 20, 20, 12, 50, 8, 20, 16, 50, 20]), 1.8, "ffffffd0")
	_at()
	_oval(2, 40, 15, 11, o, 0.3)
	_oval(1, 39, 12.5, 9, "fff4e4", 0.3)
	for q: Array in [[-74, -62, 20], [-88, -84, 28]]:
		_text(q[0], q[1], "z", q[2], "ffffff")

static func _d_gnome(h: float, _s: int) -> void:
	var x := h + 97.0   # lying on his back, hat to the left
	for q: float in [-1.0, 1.0]:
		_shc(x * 0.62, q * 30, x - 22, q * 34, 24)
		_cap(x * 0.6, q * 28, x - 34, q * 33, 23, "3f5a8a")
		_cap(x - 36, q * 34, x - 22, q * 38, 24, "3a2416")
		_cap(x - 36, q * 34 - 3, x - 22, q * 38 - 3, 18, "7a4c2a")
	var coat := _smooth([-x * 0.08, -44, x * 0.2, -64, x * 0.62, -66, x * 0.74, 0, x * 0.62, 66, x * 0.2, 64, -x * 0.08, 44])
	_sh(coat, 1.4)
	for q: float in [-1.0, 1.0]:   # arms
		_shc(x * 0.12, q * 52, x * 0.44, q * 82, 17, 0.8)
		_cap(x * 0.1, q * 50, x * 0.4, q * 78, 18, "17615a")
		_cap(x * 0.1, q * 50 - 2, x * 0.4, q * 78 - 2, 14, "35a596")
		_disc(x * 0.45, q * 82, 15, "c98a64")
		_disc(x * 0.45, q * 82 - 1, 12, "f6cfa8")
	_poly(coat, "17615a")
	_poly(_scaled(coat, 0.94, Vector2(x * 0.3, 0), Vector2(0, -2)), "35a596")
	_box(x * 0.46, -65, 22, 130, "2b1c14", 5)
	_box(x * 0.46 - 6, -17, 34, 34, "a9761c", 6)
	_box(x * 0.46 + 1, -10, 20, 20, "ffd34a", 4)
	_box(x * 0.46 + 6, -5, 10, 10, "2b1c14", 2)
	var hat := _smooth([-x, 10, -x * 0.7, -26, -x * 0.32, -56, -x * 0.2, -50, -x * 0.16, 0, -x * 0.2, 50, -x * 0.32, 56, -x * 0.66, 34])
	_sh(hat, 1.4)
	_disc(-x * 0.1, 0, 46, "c98a64")
	_disc(-x * 0.1, -1, 43, "f6cfa8")
	var beard := _smooth([-x * 0.12, -44, x * 0.1, -46, x * 0.3, -24, x * 0.44, 2, x * 0.3, 26, x * 0.1, 46, -x * 0.12, 44, -x * 0.02, 0])
	_sh(beard, 0.4)
	_poly(beard, "c9ccd6")
	_poly(_scaled(beard, 0.92, Vector2(x * 0.1, 0), Vector2(-1, -2)), "ffffff")
	_many(_v([x * 0.08, -26, x * 0.24, -18, x * 0.1, 0, x * 0.32, 2, x * 0.08, 26, x * 0.24, 18]), 4, "d3d7e2")
	_poly(hat, "8f1c1c")
	_poly(_scaled(hat, 0.93, Vector2(-x * 0.4, 0), Vector2(-1, -3)), "e2453a")
	_path(_curve([-x * 0.86, -4, -x * 0.6, -16, -x * 0.36, -32]), 9, "ff8a74")
	_seg(-x * 0.22, -44, -x * 0.22, 44, 14, "8f1c1c")
	for q: float in [-1.0, 1.0]:
		_disc(-x * 0.1, q * 17, 5.5, "2b1c14")
		_disc(-x * 0.1 - 1.5, q * 17 - 2, 2, "ffffff")
		_disc(-x * 0.01, q * 29, 9, "f0a08a")
	_shd(x * 0.01, 0, 13, 0.4)
	_ball(x * 0.01, 0, 14, Color("f0a484"))

# ================================================================ darkroom (everything lit by the red lamp)
static func _d_paperbox(h: float, _s: int) -> void:
	var x := h + 88.0
	_shb(-x, -84, x * 2, 168, 5, 1.3)
	_box(-x, -84, x * 2, 168, "1c0f0e", 5)
	_box(-x + 3, -83, x * 2 - 6, 162, "d9a04c", 4)
	_box(-x + 3, -83, 38, 162, "2a1815", 4)
	_text(-x + 22, 0, "MULTIGRADE", 22, "f6e2cc", -PI / 2)
	_box(-x + 52, -70, x * 2 - 68, 70, "2a1f20", 2)
	_disc(x - 50, -48, 11, "f6e2cc")
	_poly(_v([-x + 52, 0, -x + 52, -20, -x + 82, -48, -x + 112, -16, -x + 132, -34, x - 16, -8, x - 16, 0]), "a88c7c")
	_text(18, 24, "FB  18x24", 24, "2a1815")
	_box(-x + 58, 46, x * 2 - 82, 24, "b83a22", 4)
	_text(20, 58, "OPEN IN THE DARK", 13, "ffe9d2")

static func _d_devtank(_h: float, _s: int) -> void:
	_shd(0, 0, 97, 2.0)
	_disc(0, 0, 97, "0e0808")
	_disc(-1, -2, 93, "4a3b3a")
	var g := PackedVector2Array()
	for k in 36:
		var d := Vector2.from_angle(k * TAU / 36)
		g.append_array([d * 80, d * 92])
	_many(g, 5, "211615")
	_disc(0, 0, 78, "0e0808")
	_disc(-1, -2, 74, "5c4a48")
	_ring(0, 0, 60, 4, "392b2a")
	_shd(0, 0, 42, 0.8)
	_disc(0, 0, 45, "8a2a18")
	_disc(-1, -2, 41, "e0643c")
	_disc(0, 0, 28, "b8452a")
	for k in 3:
		_at(0, 0, k * TAU / 3)
		_box(6, -5, 28, 10, "f2916a", 4)
	_at()
	_arc(0, 0, 68, 3.4, 4.6, 6, "f6cdb880")

static func _d_slr(h: float, _s: int) -> void:
	var x := h + 92.0   # camera seen from above, lens pointing down
	_shb(-x, -58, x * 2, 74, 16, 1.4)
	_shb(-48, 0, 96, 96, 12, 1.4)
	_box(-46, 6, 92, 90, "0e0808", 9)
	_box(-43, 8, 86, 85, "4a3b3a", 8)
	for q: Array in [[16, "e9d6c6"], [42, "2a1c1b"], [66, "2a1c1b"]]:
		_box(-46, q[0], 92, 16 if q[0] != 16 else 8, q[1], 3)
	var rb := PackedVector2Array()
	for k in 14:
		rb.append_array([Vector2(-42 + k * 6.4, 43), Vector2(-42 + k * 6.4, 57), Vector2(-42 + k * 6.4, 67), Vector2(-42 + k * 6.4, 81)])
	_many(rb, 3, "6e5b58")
	_box(-x, -60, x * 2, 76, "0e0808", 18)
	_box(-x + 3, -58, x * 2 - 6, 69, "2f2322", 16)
	_box(-x + 3, -58, x * 2 - 6, 46, "cdb8aa", 15)
	_box(-x + 8, -55, x * 2 - 16, 12, "efdccd", 6)
	_poly(_v([-40, -72, 40, -72, 50, 12, -50, 12]), "0e0808")
	_poly(_v([-37, -69, 37, -69, 46, 9, -46, 9]), "b8a294")
	_poly(_v([-26, -60, 26, -60, 30, -10, -30, -10]), "d9c6b8")
	_text(0, -2, "PRAKTIK", 15, "1c1110")
	_disc(-x + 40, -34, 22, "1c1110")
	_disc(-x + 39, -36, 18, "e9d6c6")
	_disc(-x + 40, -35, 8, "6e5b58")
	_disc(x - 46, -34, 20, "1c1110")
	_disc(x - 47, -36, 16, "e9d6c6")
	_seg(x - 47, -36, x - 40, -48, 4, "b83a22")
	_disc(x - 16, -36, 9, "1c1110")
	_disc(x - 17, -37, 6.5, "f2916a")
	for q: float in [-1.0, 1.0]:
		_ring(q * (x - 2), -26, 7, 4, "cdb8aa")

static func _d_funnel(_h: float, _s: int) -> void:
	_shd(0, 0, 90, 1.5)
	_poly(_v([70, -22, 99, -12, 99, 12, 70, 22]), "a63c24")
	_disc(0, 0, 91, "7a2413")
	_disc(-1, -2, 88, "f08a62")
	_disc(0, 0, 78, "8f2f1a")
	_disc(3, 4, 74, "c9553a")
	_disc(4, 6, 52, "a63c24")
	_disc(5, 8, 32, "7a2413")
	_disc(6, 9, 17, "1c0a08")
	for k in 4:
		var d := Vector2.from_angle(k * TAU / 4 + 0.6)
		_seg(d.x * 24 + 5, d.y * 24 + 8, d.x * 68 + 2, d.y * 68 + 3, 5, "e07a54")
	_arc(0, 0, 64, 3.3, 4.4, 8, "ffd2ba90")

static func _d_graduate(_h: float, _s: int) -> void:   # measuring jug from above
	_shd(0, 0, 84, 1.7)
	_poly(_v([60, -28, 99, 0, 60, 28]), "d9b8a8")
	_poly(_v([60, -18, 88, 0, 60, 18]), "8f4a34")
	_arc(-78, 0, 24, 1.3, 5.0, 12, "d9b8a8")
	_disc(0, 0, 82, "d9b8a8")
	_disc(-1, -2, 78, "f7dfd0")
	_disc(0, 0, 70, "6e2a1c")
	_disc(2, 4, 66, "a84e30")
	_disc(4, 7, 52, "bd6040")
	var t := PackedVector2Array()
	for k in 9:
		var d := Vector2.from_angle(1.9 + k * 0.27)
		t.append_array([d * (48 if k % 4 == 0 else 56), d * 68])
	_many(t, 4.5, "fbe6d4")
	_arc(0, 0, 56, 3.6, 4.7, 7, "ffe2d0a0")

static func _d_loupe(h: float, _s: int) -> void:
	_shd(h * 0.6, 0, 98)
	_shc(-h - 70, 0, -20, 0, 20)
	_cap(-h - 76, 0, -8, 0, 21, "1c1110")
	_cap(-h - 76, -3, -8, -3, 15, "7a4a34")
	_seg(-h - 70, -8, -30, -8, 5, "c98a68")
	var c := h * 0.6
	_disc(c, 0, 96, "1c1110")
	_disc(c - 1, -2, 91, "cdb8aa")
	_disc(c, 0, 80, "1c1110")
	_disc(c, 0, 76, "e8cbb8")
	_disc(c + 4, 6, 66, "f8e4d6")
	var g := PackedVector2Array()   # the enlarged grain
	for k in 40:
		var d := Vector2.from_angle(k * 2.4) * sqrt(k / 40.0) * 64
		g.append_array([Vector2(c, 0) + d, Vector2(c, 0) + d + Vector2(5 + k % 4, 0)])
	_many(g, 6, "6e5048")
	_poly(_v([c - 50, -36, c - 22, -58, c - 2, -56, c - 52, -6]), "ffffffb0")

static func _d_negstrip(h: float, s: int) -> void:
	var x := h + 96.0
	var sg := 9
	var top := PackedVector2Array()
	var bot := PackedVector2Array()
	var off: Array[float] = []
	for i in sg + 1:
		var y := sin(i * 0.75 + s) * 11.0
		off.append(y)
		top.append(Vector2(lerpf(-x, x, i / float(sg)), y - 84))
		bot.append(Vector2(lerpf(-x, x, i / float(sg)), y + 84))
	bot.reverse()
	var p := top + bot
	_sh(p, 1.0)
	_poly(p, "1a0e0d")
	var hs := PackedVector2Array()
	var n := int(x / 15)
	for k in n * 2:
		var hx := lerpf(-x + 9, x - 9, k / (n * 2.0 - 1))
		var y := sin((hx + x) / (2 * x) * sg * 0.75 + s) * 11.0
		hs.append_array([Vector2(hx - 5, y - 68), Vector2(hx + 5, y - 68), Vector2(hx - 5, y + 68), Vector2(hx + 5, y + 68)])
	_many(hs, 15, "f0b48c")
	for k in 4:
		var fx := lerpf(-x + 10, x - 10, k / 4.0)
		var fw := (x * 2 - 20) / 4.0 - 10
		var y := sin((fx + fw * 0.5 + x) / (2 * x) * sg * 0.75 + s) * 11.0
		_box(fx + 5, y - 50, fw, 100, "c98a68", 4)
		match (k + s) % 3:
			0:
				_disc(fx + 5 + fw * 0.5, y - 8, 23, "2a1614")
				_box(fx + 5 + fw * 0.5 - 34, y + 20, 68, 30, "f6d6bc", 8)
			1:
				_poly(_v([fx + 5, y + 50, fx + 5, y + 10, fx + 5 + fw * 0.4, y - 26, fx + 5 + fw, y + 24, fx + 5 + fw, y + 50]), "f6d6bc")
				_disc(fx + 5 + fw * 0.76, y - 26, 10, "2a1614")
			_:
				_box(fx + 13, y + 2, fw - 16, 24, "f6d6bc", 8)
				_box(fx + 5 + fw * 0.25, y - 18, fw * 0.5, 26, "f6d6bc", 8)
				_disc(fx + 5 + fw * 0.25, y + 28, 10, "2a1614")
				_disc(fx + 5 + fw * 0.75, y + 28, 10, "2a1614")

static func _d_blower(h: float, _s: int) -> void:
	var x := h + 94.0
	var p := _smooth([-x, 0, -x * 0.84, -70, -x * 0.3, -90, x * 0.12, -56, x * 0.3, -20, x * 0.3, 20, x * 0.12, 56, -x * 0.3, 90, -x * 0.84, 70])
	_sh(p, 1.3)
	_shc(x * 0.3, 0, x * 0.94, 0, 12)
	_poly(_v([x * 0.24, -22, x, -8, x, 8, x * 0.24, 22]), "1c1110")
	_poly(_v([x * 0.24, -17, x * 0.97, -5, x * 0.97, 1, x * 0.24, 8]), "f6e2cc")
	_poly(p, "571a10")
	_poly(_scaled(p, 0.94, Vector2(-x * 0.4, 0), Vector2(-1, -4)), "b8432a")
	_oval(-x * 0.46, -34, x * 0.28, 22, "e88a68", 0.0)
	for k in 3:
		_path(_curve([-x * 0.1 + k * 20, -62 + k * 16, k * 20, 0, -x * 0.1 + k * 20, 60 - k * 16]), 6, "7a2817")
	_disc(-x + 6, 0, 13, "1c1110")

static func _d_thermometer(h: float, _s: int) -> void:
	var x := h + 92.0
	_shc(-x + 60, 0, x - 60, 0, 80)
	_cap(-x + 60, 0, x - 60, 0, 86, "b89484")
	_cap(-x + 60, -6, x - 60, -6, 72, "fdeadb")
	_seg(-x + 60, 0, x * 0.25, 0, 34, "b8301c")
	_disc(-x + 64, 0, 54, "8a2010")
	_disc(-x + 58, -10, 36, "e8553a")
	_seg(x * 0.25, 0, x - 70, 0, 26, "e0c4b4")
	var t := PackedVector2Array()
	for k in 15:
		var a := -x * 0.62 + k * x * 0.1
		t.append_array([Vector2(a, 26 if k % 5 else 14), Vector2(a, 66)])
	_many(t, 13, "4a2a22")
	_seg(-x * 0.7, -46, x * 0.7, -46, 14, "ffffff")

## The negative, projected: tones are upside down. Drawn into w x h around the current origin.
static func _projection(w: float, h: float) -> void:
	_box(-w, -h, w * 2, h * 2, "ffd9b4", 0)
	_box(-w, -h, w * 2, h * 1.24, "4a2a20", 0)   # bright sky turns dark
	_box(-w, -h, w * 2, h * 0.5, "33190f", 0)
	_disc(w * 0.52, -h * 0.52, h * 0.19, "120706")
	_poly(_v([-w, h * 0.24, -w, -h * 0.16, -w * 0.62, -h * 0.62, -w * 0.3, -h * 0.2, -w * 0.06, -h * 0.46, w * 0.42, h * 0.24]), "c98a64")
	_poly(_v([-w * 0.8, -h * 0.4, -w * 0.62, -h * 0.62, -w * 0.45, -h * 0.4, -w * 0.62, -h * 0.32]), "2a120c")
	_poly(_v([-w * 0.02, h * 0.24, w * 0.5, -h * 0.1, w, h * 0.1, w, h * 0.24]), "e8ae86")
	_poly(_v([-w * 0.24, h, -w * 0.02, h * 0.24, w * 0.06, h * 0.24, w * 0.34, h]), "8a4c34")
	for q: Array in [[-0.62, 0.62, 0.34], [0.68, 0.56, 0.3]]:   # firs glow white
		for k in 3:
			var y: float = (q[1] - k * 0.17) * h
			var ww: float = (q[2] - k * 0.07) * h
			_poly(_v([q[0] * w - ww, y + h * 0.1, q[0] * w, y - h * 0.26, q[0] * w + ww, y + h * 0.1]), "fff6ea")

static func _d_bigenlarger(h: float, _s: int) -> void:
	var x := h + 92.0
	_shb(-x, -96, x * 2, 192, 7, 1.0)
	_box(-x, -96, x * 2, 192, "140807", 7)
	_box(-x + 3, -95, x * 2 - 6, 186, "8a4c30", 6)
	_many(_v([-x + 8, -70, x - 30, -72, -x + 30, -36, x - 8, -35, -x + 8, 4, x - 50, 6, -x + 40, 44, x - 8, 42, -x + 8, 74, x - 20, 76]), 2.5, "74391f")
	# easel and the picture on it
	_disc(x * 0.3, 2, 104, "ffb48612")
	_disc(x * 0.3, 2, 92, "ffb48616")
	_shb(-x * 0.3, -82, x * 1.22, 166, 4, 0.5)
	_box(-x * 0.3, -82, x * 1.22, 166, "140a0a", 4)
	_box(-x * 0.3 + 3, -80, x * 1.22 - 6, 160, "54403c", 3)
	_box(-x * 0.3 + 12, -71, x * 1.22 - 24, 142, "ffe9d6", 1)
	_at(x * 0.31, 0)
	_projection(x * 0.61 - 21, 62)
	_at()
	_box(-x * 0.3, -82, 14, 166, "cdb8aa", 2)
	_box(-x * 0.3, -82, x * 1.22, 13, "cdb8aa", 2)
	var tk := PackedVector2Array()
	for k in 12:
		tk.append_array([Vector2(-x * 0.3 + 18 + k * 11, -80), Vector2(-x * 0.3 + 18 + k * 11, -74 if k % 2 else -71)])
	_many(tk, 1.6, "1c1110")
	# beam from the lens down to the paper
	_poly(_v([-x * 0.42, -20, x * 0.31 - (x * 0.61 - 21), -62, x * 0.31 - (x * 0.61 - 21), 62, -x * 0.42, 20]), "ffd0a030")
	# column, arm, lamp head
	_shb(-x + 6, -34, 40, 68, 5, 1.0)
	_slab(-x + 6, -34, 38, 68, "3a2c2b", 5, 4)
	_slab(-x + 14, -20, 22, 40, "cdb8aa", 4, 4)
	_shc(-x + 30, 0, -x * 0.46, 0, 34, 2.4)
	_box(-x + 26, -13, x * 0.36, 26, "1c1110", 5)
	_box(-x + 26, -11, x * 0.36, 19, "8f7a70", 5)
	_disc(-x * 0.5, 0, 38, "0e0707")
	_disc(-x * 0.5 - 1, -2, 35, "6a5450")
	_ring(-x * 0.5, 0, 26, 3.5, "2c1f1e")
	_ring(-x * 0.5, 0, 19, 3.5, "2c1f1e")
	_disc(-x * 0.5, 0, 12, "ff6a3c")
	_disc(-x * 0.5, 0, 7, "ffe2b8")
	_arc(-x * 0.5, 0, 31, 3.4, 4.7, 4, "f6d6c0a0")
	_disc(-x + 25, 52, 12, "1c1110")
	_disc(-x + 24, 51, 9, "b83a22")
	_path(_curve([-x + 26, -34, -x + 22, -60, -x + 34, -78, -x + 20, -95]), 5, "140807")

static func _d_trayrow(h: float, s: int) -> void:
	var x := h + 97.0
	var w := x * 2 / 3.0
	var names := ["DEV", "STOP", "FIX"]
	for k in 3:
		_at(-x + w * (k + 0.5), 0)
		var c := _col(["e9d2c0", "b8452e", "6a5652"][k])
		var hw := w * 0.5 - 4
		_shb(-hw, -94, hw * 2, 188, 14, 1.2)
		_box(-hw, -94, hw * 2, 188, c.darkened(0.5), 14)
		_box(-hw + 2, -93, hw * 2 - 4, 183, c, 13)
		_box(-hw + 11, -84, hw * 2 - 22, 148, c.darkened(0.45), 8)
		_box(-hw + 13, -80, hw * 2 - 26, 143, ["8f3f24", "a65a34", "7a3a30"][k], 7)
		_poly(_v([-12, -93, 12, -93, 7, -84, -7, -84]), c.darkened(0.3))
		_text(0, 76, names[k], 18, "2a1614" if k == 0 else "ffe9d6")
		# print under the liquid, fuller from tray to tray
		_at(-x + w * (k + 0.5), -8, [0.06, -0.1, 0.12][(k + s) % 3])
		var pw := hw - 23
		_box(-pw, -58, pw * 2, 116, "fbe6d4", 1)
		var ink := _col(["c9a48f", "7d564a", "2a1614"][k])
		var mid := _col(["ecd0bc", "c9a48f", "a88470"][k])
		_box(-pw + 6, -52, pw * 2 - 12, 104, mid, 0)
		if k == 0:   # an old saloon
			_box(-pw + 12, 4, pw * 2 - 24, 24, ink, 6)
			_box(-pw * 0.45, -16, pw * 0.9, 24, ink, 8)
			_disc(-pw * 0.45, 28, 8, ink)
			_disc(pw * 0.45, 28, 8, ink)
		elif k == 1:   # someone
			_disc(0, -14, 21, ink)
			_poly(_smooth([-34, 52, -26, 22, 0, 12, 26, 22, 34, 52]), ink)
		else:   # westie on a walk
			_poly(_smooth([-26, 6, -4, -2, 18, -8, 26, 6, 22, 24, -22, 24]), "fbe6d4")
			_disc(20, -14, 14, "fbe6d4")
			_poly(_v([12, -22, 14, -38, 22, -26]), "fbe6d4")
			_many(_v([-16, 20, -16, 38, -6, 20, -6, 38, 10, 20, 10, 38, 19, 20, 19, 38, -24, 6, -34, -10]), 6, "fbe6d4")
			_disc(24, -16, 3, ink)
			_disc(32, -11, 3.5, ink)
		_at(-x + w * (k + 0.5), 0)
		_box(-hw + 13, -80, hw * 2 - 26, 143, "c4502c38", 7)
		_arc(-hw + 34, -60, 14, 3.2, 4.8, 5, "ffe2d090")
		_path(_curve([0, 56, 14, 52, 28, 57, 42, 52]), 3.5, "ffe2d060")
	_at()
	for q: float in [-1.0, 1.0]:   # tongs resting over two trays
		_shc(-w * 0.62, 34 + q * 9, -w * 0.02, 12 + q * 4, 4, 1.0)
		_rod(-w * 0.66, 36 + q * 11, 0, 12 + q * 4, 5, "e0b088")
	_disc(-w * 0.68, 37, 13, "4a2f22")
	_disc(-w * 0.68, 36, 9, "e0b088")

static func _d_dryline(h: float, _s: int) -> void:
	var x := h + 90.0
	var ln := _curve([-x, -66, -x * 0.5, -48, 0, -42, x * 0.5, -48, x, -66], 10)
	for q: float in [-1.0, 1.0]:
		_shd(q * x, -66, 13, 1.6)
	for k in 5:
		var t := (k + 0.5) / 5.0
		var px := lerpf(-x + 6, x - 6, t)
		var py := -66.0 + 24.0 * sin(PI * t)
		var hw := x / 5.0 - 6
		_at(px, py, [-0.05, 0.04, -0.03, 0.06, -0.04][k])
		var ht := 132.0 if k % 2 == 0 else 118.0
		var cr := _v([-hw, 4, hw, 4, hw + 1, ht, hw * 0.3, ht + 7, -hw * 0.5, ht - 4, -hw - 1, ht + 3])   # curling as it dries
		_sh(cr, 1.2)
		_poly(cr, "fbe6d4")
		var iw := hw - 7
		_box(-iw, 14, iw * 2, ht - 27, ["8a6a5c", "3a2420", "c9a894", "4a302a", "a88470"][k], 0)
		match k:
			0:   # mountains
				_poly(_v([-iw, ht - 13, -iw, 74, -iw * 0.3, 42, iw * 0.2, 78, iw * 0.6, 58, iw, 84, iw, ht - 13]), "2a1614")
				_disc(iw * 0.45, 34, 8, "fff0e2")
			1:   # dancers under a lamp
				_poly(_v([0, 14, iw, ht - 13, -iw, ht - 13]), "8a6a5c")
				_disc(-7, 50, 6.5, "1c0e0c")
				_disc(8, 47, 6.5, "1c0e0c")
				_poly(_v([-14, 57, -2, 57, 0, 78, -5, 100, -18, 100, -13, 78]), "1c0e0c")
				_poly(_v([3, 54, 14, 54, 12, 74, 23, 98, 2, 98, 5, 74]), "f0d2be")
			2:   # tenement
				_box(-iw * 0.7, 34, iw * 1.4, ht - 47, "4a302a", 0)
				for j in 6:
					_box(-iw * 0.45 + (j % 2) * iw * 0.55, 42 + (j / 2) * 22, 10, 13, "ffe2c4", 0)
			3:   # round portrait
				_disc(0, 58, 23, "e8c8b4")
				_poly(_smooth([-24, 60, -26, 34, 0, 26, 26, 34, 24, 60, 14, 44, -10, 42]), "1c0e0c")
				_disc(-8, 58, 3, "1c0e0c")
				_disc(8, 58, 3, "1c0e0c")
				_arc(0, 64, 8, 0.4, 2.7, 3, "1c0e0c")
			_:   # lighthouse
				_box(-iw, ht * 0.68, iw * 2, ht * 0.32 - 13, "4a302a", 0)
				_poly(_v([-8, ht * 0.7, -5, 42, 5, 42, 8, ht * 0.7]), "fff0e2")
				_box(-7, 32, 14, 11, "2a1614", 2)
				_poly(_v([6, 34, iw, 24, iw, 46, 6, 40]), "fff0e280")
	_at()
	_path(ln, 5, "1c0e0c")
	_path(ln, 2.6, "e8d2c0")
	for k in 5:
		var t := (k + 0.5) / 5.0
		for e: float in [-0.5, 0.5]:
			var px := lerpf(-x + 6, x - 6, t) + e * (x / 5.0) * 0.9
			var py := -66.0 + 24.0 * sin(PI * t)
			_box(px - 5, py - 13, 10, 30, "5f3a22", 3)
			_box(px - 3.5, py - 12, 6, 26, "e0b088", 2)
			_seg(px - 5, py - 1, px + 5, py - 1, 3, "8a7a74")
	for q: float in [-1.0, 1.0]:
		_disc(q * x, -66, 12, "1c0e0c")
		_disc(q * x - 1, -67, 9, "cdb8aa")
		_disc(q * x - 1, -67, 3.5, "5c4a48")

static func _d_safelight(_h: float, _s: int) -> void:
	for k in 7:
		_disc(0, 0, 220 - k * 21, Color(1.0, 0.24, 0.1, 0.055))
	_path(_curve([0, -84, 8, -110, -14, -128, 0, -160]), 8, "140707")
	_shd(0, 0, 90, 1.6)
	_box(-22, -99, 44, 34, "140707", 7)
	_box(-19, -97, 37, 29, "5a4643", 6)
	_disc(0, 0, 90, "140707")
	_disc(-1, -2, 87, "6a5450")
	_ring(0, 0, 78, 5, "3a2a28")
	for k in 6:
		var d := Vector2.from_angle(k * TAU / 6 + 0.5) * 78
		_screw(d.x, d.y, 6, "cdb8aa")
	_disc(0, 0, 68, "5a0c06")
	_disc(0, 0, 65, "d8200f")
	_disc(0, 0, 54, "f53a1c")
	_disc(0, 0, 41, "ff6236")
	_disc(0, 0, 26, "ff9a62")
	_disc(0, 0, 13, "ffdcb0")
	_many(_v([-65, 0, 65, 0, 0, -65, 0, 65]), 5, "3a120c90")
	_ring(0, 0, 42, 4, "3a120c90")
	_arc(0, 0, 56, 3.4, 4.4, 6, "ffd8c0c0")

# ================================================================ kids
static func _studs(x: float, y: float, nx: int, ny: int, d: float, r: float, c: Color) -> void:
	for i in nx:
		for j in ny:
			_disc(x + i * d + r * 0.1, y + j * d + r * 0.16, r * 1.06, c.darkened(0.3))
			_disc(x + i * d, y + j * d, r, c.lightened(0.14))

static func _d_brick(h: float, s: int) -> void:
	var c := _pk(["ff8a3c", "a06ae0", "ff86b8", "35b8b0", "f4f0ea"], s)
	var x := h + 94.0
	_shb(-x, -86, x * 2, 172, 9, 1.2)
	_box(-x, -86, x * 2, 172, c.darkened(0.38), 9)
	_box(-x + 2, -85, x * 2 - 4, 160, c, 8)
	_box(-x + 6, -82, x * 2 - 12, 10, c.lightened(0.3), 4)
	var n := 3
	for i in n:
		for j in 2:
			var p := Vector2((i - 1) * x * 0.63, -42 + j * 76)
			_disc(p.x + 5, p.y + 8, 27, c.darkened(0.32))
			_disc(p.x, p.y, 25, c.lightened(0.1))
			_arc(p.x, p.y, 19, 3.3, 4.6, 6, c.lightened(0.5))

static func _d_ball(_h: float, s: int) -> void:
	var a := _pk(["ff7fb2", "ff9a3c", "9a6ae0"], s)
	_shd(0, 0, 97, 1.4)
	_disc(0, 0, 98, a.darkened(0.35))
	_disc(-1, -2, 95, "fffaf0")
	for k in 3:   # curved wedges
		var p := PackedVector2Array()
		for i in 9:
			p.append(Vector2.from_angle(k * TAU / 3 + i * 0.03 * 0 + (i / 8.0) * 0.45) * (i / 8.0) * 95 + Vector2(-1, -2))
		for i in 9:
			p.append(Vector2.from_angle(k * TAU / 3 + 0.45 + (i / 8.0) * TAU / 6) * 95 + Vector2(-1, -2))
		for i in range(7, 0, -1):
			p.append(Vector2.from_angle(k * TAU / 3 + TAU / 6 + (i / 8.0) * 0.45) * (i / 8.0) * 95 + Vector2(-1, -2))
		_poly(p, a if k != 1 else Color("38b6b0"))
	_disc(-1, -2, 17, "ffd23c")
	_arc(0, 0, 86, -0.3, 1.9, 18, "00000018")
	_oval(-42, -46, 24, 14, "ffffffd0", -0.75)

static func _d_spintop(_h: float, s: int) -> void:
	var cs: Array = [["ff8a3c", "fff2d0"], ["9a6ae0", "ffd6ec"], ["2fb0a8", "fff2a8"]][s % 3]
	_shd(0, 0, 97, 1.6)
	_disc(0, 0, 97, _col(cs[0]).darkened(0.4))
	_disc(-1, -2, 94, cs[0])
	for k in 8:
		_at(0, 0, k * TAU / 8)
		_poly(_smooth([30, 0, 58, 4, 90, 26, 90, 48, 54, 24], 4), cs[1])
	_at()
	_ring(0, 0, 86, 5, _col(cs[0]).darkened(0.25))
	_disc(0, 0, 40, _col(cs[0]).darkened(0.35))
	_disc(-1, -2, 37, "ff6fa8")
	_ring(0, 0, 26, 4, "ffffff")
	_shc(0, 0, 14, -12, 11, 0.9)
	_rod(0, 0, 16, -14, 11, "e0b078")
	_ball(16, -14, 14, Color("ffd23c"))
	_arc(0, 0, 72, 3.4, 4.5, 8, "ffffff90")

static func _d_letterblock(_h: float, s: int) -> void:
	var c := _pk(["f0703c", "8a5ad0", "2aa39a", "e8589a"], s)
	_shb(-78, -78, 156, 156, 12, 1.7)
	_box(-78, -78, 156, 156, "9a6c38", 13)
	_box(-76, -77, 151, 146, "f3d6a2", 12)
	_box(-60, -61, 120, 116, c, 9)
	_box(-50, -51, 100, 96, "fff6e2", 6)
	_text(0, -3, ["A", "B", "C", "5", "K", "7", "?"][(s / 3) % 7], 84, c)
	_many(_v([-70, -70, -30, -71, 40, 63, 68, 62]), 3, "d0a86a")

static func _d_crayon(h: float, s: int) -> void:
	var c := _pk(["ff8a3c", "a06ae0", "ff7fb2", "35b8b0", "8a5a34"], s)
	var x := h + 96.0
	_shc(-h - 20, 0, h, 0, 86)
	_poly(_v([h * 0.72, -82, x - 16, -28, x, 0, x - 16, 28, h * 0.72, 82]), c.darkened(0.35))
	_poly(_v([h * 0.72, -72, x - 20, -24, x - 8, -4, x - 20, 14, h * 0.72, 60]), c.lightened(0.1))
	_box(-x, -90, x + h * 0.74, 180, c.darkened(0.35), 14)
	_box(-x + 3, -86, x + h * 0.74 - 6, 160, c, 12)
	_box(-h * 0.9, -90, h * 1.45, 180, c.darkened(0.2), 0)
	_box(-h * 0.9, -86, h * 1.45, 158, c.lightened(0.5), 0)
	_many(_v([-h * 0.8, -84, -h * 0.8, 72, h * 0.45, -84, h * 0.45, 72]), 15, "4a3a4c")
	_path(_curve([-h * 0.5, 12, -h * 0.32, -28, -h * 0.14, 14, h * 0.04, -28, h * 0.2, 10]), 14, "4a3a4c")
	_seg(-x + 16, -58, h * 0.66, -58, 18, "ffffff70")

static func _d_puzzlepiece(_h: float, s: int) -> void:
	var c := _pk(["ff9a4a", "a883e8", "4cc0b4", "ff94bc"], s)
	var p := PackedVector2Array()
	for sd in 4:   # knob, hole, knob, hole
		var t := Transform2D(sd * PI / 2, Vector2.ZERO)
		var out := 1.0 if sd % 2 == 0 else -1.0
		p.append(t * Vector2(-62, -62))
		p.append(t * Vector2(-13, -62))
		for i in 11:
			var a := PI * 0.5 + 0.55 + (TAU - 1.1) * i / 10.0
			p.append(t * Vector2(cos(a) * 22, -62 - out * 19 + out * sin(a) * 22))
		p.append(t * Vector2(13, -62))
	_sh(p, 0.7)
	_poly(p, c.darkened(0.35))
	_poly(Transform2D(0, Vector2(-2, -5)) * p, c)
	_path(_curve([-50, 28, -20, 8, 14, 30, 50, 12]), 9, c.lightened(0.4))
	_disc(-24, -28, 13, c.lightened(0.5))

static func _d_domino(h: float, s: int) -> void:
	var x := h + 94.0
	_shb(-x, -88, x * 2, 176, 18, 1.2)
	_box(-x, -88, x * 2, 176, "a8906c", 18)
	_box(-x + 3, -87, x * 2 - 6, 160, "fff8ea", 16)
	_seg(0, -72, 0, 58, 8, "5a4a5c")
	for sd in 2:
		var n := (s / (1 + sd * 5)) % 6 + 1
		var pts: Array = [[[0, 0]], [[-1, -1], [1, 1]], [[-1, -1], [0, 0], [1, 1]], [[-1, -1], [1, 1], [-1, 1], [1, -1]], [[-1, -1], [1, 1], [-1, 1], [1, -1], [0, 0]], [[-1, -1], [0, -1], [1, -1], [-1, 1], [0, 1], [1, 1]]][n - 1]
		for q: Array in pts:
			_disc((sd * 2 - 1) * x * 0.5 + q[0] * x * 0.26, -8 + q[1] * 44, 17, _pk(["e8589a", "8a5ad0", "2aa39a", "f0703c", "5a4a5c", "c04a6a"], n))

static func _d_marble(_h: float, s: int) -> void:
	var c := _pk(["b48af0", "ff9fc8", "7fe0d4", "ffc27a", "f0f4ff"], s)
	_shd(0, 0, 97, 0.9)
	_disc(0, 0, 97, c.darkened(0.45))
	_disc(-1, -2, 91, c)
	_poly(_smooth([-62, 20, -20, -34, 28, -14, 66, -44, 40, 26, -6, 16, -36, 52]), c.darkened(0.35))
	_poly(_smooth([-46, 24, -14, -14, 30, 0, 50, -20, 30, 18, -8, 26]), "ffffffc0")
	_arc(0, 0, 76, 0.4, 1.7, 12, "ffffff80")
	_oval(-38, -46, 24, 16, "ffffff", -0.7)

static func _d_xylophone(h: float, _s: int) -> void:
	var x := h + 92.0
	for q: float in [-1.0, 1.0]:
		var fr := _v([-x, q * 62 - 11, x, q * 38 - 11, x, q * 38 + 11, -x, q * 62 + 11])
		_sh(fr, 1.0)
		_poly(fr, "8f5c2c")
		_poly(_v([-x + 3, q * 62 - 9, x - 3, q * 38 - 9, x - 3, q * 38 + 5, -x + 3, q * 62 + 5]), "e8b878")
	var cs := ["e8509a", "f0703c", "ffb03c", "ffe05a", "7ccf6a", "35b8b0", "5a9ae0", "9a6ae0"]
	for k in 8:
		var px := -x + 14 + k * (x * 2 - 28) / 8.0
		var w := (x * 2 - 28) / 8.0 - 6
		var hh := 96.0 - k * 4.5
		var c := Color(cs[k])
		_shb(px, -hh, w, hh * 2, 9, 0.7)
		_box(px, -hh, w, hh * 2, c.darkened(0.32), 9)
		_box(px + 1.5, -hh + 1, w - 3, hh * 2 - 7, c, 8)
		_box(px + 5, -hh + 8, 6, hh * 2 - 34, c.lightened(0.45), 3)
		var yy := lerpf(62, 38, (px + w * 0.5 + x) / (x * 2))
		_disc(px + w * 0.5, -yy, 5.5, "f4f6fa")
		_disc(px + w * 0.5, yy, 5.5, "f4f6fa")
	_shc(-x * 0.5, 44, x * 0.44, -14, 6, 2.0)
	_rod(-x * 0.5, 44, x * 0.44, -14, 6, "e0b078")
	_shd(x * 0.46, -15, 16, 1.6)
	_ball(x * 0.46, -15, 17, Color("e8406a"))

static func _d_toyrobot(h: float, _s: int) -> void:
	var x := h + 96.0   # lying on its back, head to the left
	var c := Color("8fa6c8")
	for q: float in [-1.0, 1.0]:
		_shb(x * 0.42, q * 32 - 21, x * 0.56, 42, 7)
		_slab(x * 0.4, q * 32 - 17, x * 0.4, 34, c.darkened(0.12), 5, 5)
		_slab(x * 0.74, q * 32 - 24, x * 0.26, 48, "f0703c", 8, 6)
		_shc(-x * 0.1, q * 78, x * 0.34, q * 82, 15)
		_rod(-x * 0.16, q * 74, x * 0.3, q * 82, 14, c.darkened(0.1))
		_arc(x * 0.4, q * 82, 13, 0.7, 5.6, 9, "f0703c")
	_shb(-x * 0.26, -62, x * 0.74, 124, 10, 1.4)
	_slab(-x * 0.26, -62, x * 0.74, 124, c, 10, 6)
	_box(-x * 0.16, -46, x * 0.36, 90, "2b2e4a", 8)
	_disc(x * 0.02, -20, 19, "fff6e0")
	_seg(x * 0.02, -20, x * 0.02 - 10, -30, 4, "e0403a")
	for k in 3:
		_disc(-x * 0.07 + k * x * 0.09, 22, 8, ["ff5a6a", "ffd23c", "7ae08a"][k])
	for k in 3:
		_box(x * 0.27, -36 + k * 26, x * 0.13, 14, "5c7296", 4)
	_box(-x * 0.36, -22, x * 0.14, 44, "5c6884", 3)
	_shb(-x * 0.84, -50, x * 0.52, 100, 14, 1.4)
	_slab(-x * 0.84, -50, x * 0.52, 100, c.lightened(0.15), 14, 6)
	for q: float in [-1.0, 1.0]:
		_disc(-x * 0.62, q * 23, 17, "2b2e4a")
		_disc(-x * 0.62, q * 23, 13, "ffe05a")
		_disc(-x * 0.62 - 3, q * 23 - 4, 4.5, "ffffff")
		_box(-x * 0.68, q * 56 - 8, 20, 16, "f0703c", 5)
	_box(-x * 0.47, -24, 14, 48, "2b2e4a", 3)
	_many(_v([-x * 0.47 + 7, -20, -x * 0.47 + 7, -14, -x * 0.47 + 7, -8, -x * 0.47 + 7, -2, -x * 0.47 + 7, 4, -x * 0.47 + 7, 10, -x * 0.47 + 7, 15, -x * 0.47 + 7, 21]), 9, "f4f6fa")
	_rod(-x * 0.84, 0, -x + 8, 0, 5, "c3cad4")
	_ball(-x + 8, 0, 11, Color("ff5a8a"))

static func _d_brickcastle(_h: float, _s: int) -> void:
	_shb(-90, -90, 180, 180, 8, 0.6)
	_box(-90, -90, 180, 180, "3f8f58", 8)
	_box(-88, -89, 176, 174, "6cc47c", 7)
	_studs(-34, -30, 5, 4, 17, 5, Color("6cc47c"))
	_poly(_v([-13, 90, 13, 90, 9, 24, -9, 24]), "e8d2a0")
	var w := Color("f0b46a")
	var walls := [[-66, -80, 132, 26], [-80, -66, 26, 132], [54, -66, 26, 132], [-66, 54, 46, 26], [20, 54, 46, 26]]
	for q: Array in walls:
		_shb(q[0], q[1], q[2], q[3], 3, 1.0)
		_box(q[0], q[1], q[2], q[3], w.darkened(0.38), 3)
		_box(q[0] + 1, q[1], q[2] - 2, q[3] - 3, w, 3)
		var hz: bool = q[2] > q[3]
		var n := int(maxf(q[2], q[3]) / 19)
		var st := maxf(q[2], q[3]) / n
		for k in n:   # crenels
			var p := Vector2(q[0] + (k + 0.5) * st, q[1] + 12) if hz else Vector2(q[0] + 13, q[1] + (k + 0.5) * st)
			if k % 2 == 0:
				_box(p.x - 8, p.y - 10, 16, 20, "ffd798", 3)
			_disc(p.x, p.y, 5.5, "ffe6ba" if k % 2 == 0 else "ffc784")
	# keep
	_shb(-28, -46, 56, 50, 4, 1.6)
	_slab(-28, -46, 56, 50, "b48ae0", 4, 5)
	_studs(-18, -36, 3, 2, 18, 6, Color("b48ae0"))
	_shb(-20, 50, 40, 34, 4, 1.2)
	_slab(-20, 48, 40, 34, "8a5a34", 4, 4)   # gatehouse
	_many(_v([-12, 52, -12, 76, -4, 52, -4, 76, 4, 52, 4, 76, 12, 52, 12, 76]), 3, "5e3a1f")
	for q: Array in [[-68, -68, "ff7fb2"], [68, -68, "35b8b0"], [-68, 68, "35b8b0"], [68, 68, "ff7fb2"]]:
		_shd(q[0], q[1], 29, 1.6)
		_disc(q[0], q[1], 30, w.darkened(0.38))
		_disc(q[0], q[1] - 1, 28, w)
		for k in 8:
			var d := Vector2.from_angle(k * TAU / 8 + 0.2) * 24
			_box(q[0] + d.x - 5, q[1] + d.y - 6, 10, 10, "ffe6ba", 3)
		var c := _col(q[2])
		_disc(q[0], q[1], 19, c.darkened(0.4))
		for k in 8:   # cone roof, lit from the upper left
			var a := k * TAU / 8
			var l := 0.5 - 0.5 * cos(a + PI / 8 - 0.79)
			var o := Vector2(q[0], q[1] - 1)
			_poly(PackedVector2Array([o, o + Vector2.from_angle(a) * 18, o + Vector2.from_angle(a + PI / 8) * 18, o + Vector2.from_angle(a + PI / 4) * 18]), c.darkened(0.25).lerp(c.lightened(0.3), l))
	for q: Array in [[-68, -68], [68, -68]]:
		_seg(q[0], q[1], q[0] + 10, q[1] - 28, 3, "5e3a1f")
		_poly(_v([q[0] + 10, q[1] - 28, q[0] + 34, q[1] - 24, q[0] + 24, q[1] - 17, q[0] + 32, q[1] - 10, q[0] + 5, q[1] - 13]), "ffd23c")
	# a knight on guard
	_shd(-38, 26, 10, 0.8)
	_cap(-46, 28, -30, 28, 8, "8a94a8")
	_disc(-38, 26, 9, "565e74")
	_disc(-39, 25, 7, "d3dae6")
	_seg(-28, 34, -22, 8, 3, "5e3a1f")

static func _d_teddy(h: float, _s: int) -> void:
	var x := h + 94.0
	var c := Color("c98a50")
	var o := c.darkened(0.4)
	var pad := Color("f2d3a4")
	for q: float in [-1.0, 1.0]:   # legs, arms, ears
		_shc(x * 0.42, q * 42, x * 0.76, q * 60, 28)
		_cap(x * 0.4, q * 40, x * 0.76, q * 60, 29, o)
		_cap(x * 0.4, q * 40, x * 0.76, q * 60 - 1, 26, c)
		_disc(x * 0.8, q * 61, 22, o)
		_disc(x * 0.8, q * 61, 20, pad)
		_disc(x * 0.79, q * 61, 9, "e0a884")
		for k in 3:
			_disc(x * 0.79 + 13, q * 61 + (k - 1) * 9, 3.6, "e0a884")
		_shc(-x * 0.06, q * 50, x * 0.16, q * 80, 20)
		_cap(-x * 0.1, q * 46, x * 0.14, q * 78, 21, o)
		_cap(-x * 0.1, q * 46, x * 0.14, q * 78 - 1, 18, c.lightened(0.05))
		_oval(x * 0.17, q * 80, 11, 9, pad)
		_shd(-x * 0.8, q * 44, 21)
		_disc(-x * 0.8, q * 44, 22, o)
		_disc(-x * 0.8, q * 44 - 1, 19, c)
		_disc(-x * 0.78, q * 43, 11, "e8b08a")
	_sh(_ell(x * 0.2, 0, x * 0.42, 60), 1.2)
	_oval(x * 0.2, 0, x * 0.43, 62, o)
	_oval(x * 0.2, -1, x * 0.415, 59, c)
	_oval(x * 0.25, 0, x * 0.29, 42, c.lightened(0.28))
	_many(_v([x * 0.02, 0, x * 0.46, 0]), 3, c.darkened(0.15))
	var fur := PackedVector2Array()
	for k in 30:
		var d := Vector2.from_angle(k * TAU / 30)
		fur.append_array([Vector2(x * 0.2 + d.x * x * 0.39, d.y * 55), Vector2(x * 0.2 + d.x * x * 0.43 + 3, d.y * 61)])
	_many(fur, 3, c.lightened(0.2))
	_shd(-x * 0.5, 0, 56, 1.2)
	_disc(-x * 0.5, 0, 58, o)
	_disc(-x * 0.5, -1, 55, c)
	_disc(-x * 0.54, -10, 38, c.lightened(0.08))
	_oval(-x * 0.36, 0, 22, 27, pad)
	_oval(-x * 0.42, 0, 8, 12, "3a2418")
	_disc(-x * 0.43, -4, 3, "ffffff")
	_many(_v([-x * 0.38, 0, -x * 0.33, 0]), 3.5, "3a2418")
	_arc(-x * 0.34, -7, 7, -1.5, 1.5, 3.5, "3a2418")
	_arc(-x * 0.34, 7, 7, -1.5, 1.5, 3.5, "3a2418")
	for q: float in [-1.0, 1.0]:
		_disc(-x * 0.55, q * 23, 7.5, "1c1210")
		_disc(-x * 0.55 - 2, q * 23 - 3, 2.6, "ffffff")
		_disc(-x * 0.42, q * 35, 8, "f0a08a88")
	for q: float in [-1.0, 1.0]:   # bow tie
		var b := _smooth([-x * 0.13, 0, -x * 0.2, q * 34, -x * 0.12, q * 42, -x * 0.04, q * 34])
		_sh(b, 0.5)
		_poly(b, "7a3aa8")
		_poly(_scaled(b, 0.82, Vector2(-x * 0.12, q * 24)), "b070e0")
	_disc(-x * 0.12, 0, 12, "7a3aa8")
	_disc(-x * 0.125, -1, 9, "d0a0f4")
	_poly(Transform2D(0.3, Vector2(x * 0.38, 24)) * _rr(-13, -13, 26, 26, 3), "f0a0b8")   # patch
	_many(_v([x * 0.38 - 14, 15, x * 0.38 - 8, 17, x * 0.38 + 2, 11, x * 0.38 + 4, 17, x * 0.38 + 12, 30, x * 0.38 + 18, 32]), 2.5, "8a3a5a")

static func _d_woodtrain(h: float, _s: int) -> void:
	var x := h + 97.0
	# two pieces of grooved wooden rail
	_shb(-x, -52, x * 2, 104, 5, 0.5)
	for k in 2:
		_box(-x + k * x, -52, x - 2, 104, "a8743c", 5)
		_box(-x + k * x + 2, -51, x - 6, 99, "f0cc94", 4)
	_disc(4, 0, 15, "a8743c")
	_disc(3, -1, 12, "e0b272")
	for y: float in [-31.0, 31.0]:
		_seg(-x + 2, y, x - 3, y, 13, "b98a50")
		_seg(-x + 2, y - 4, x - 3, y - 4, 4, "96683a")
	for q: Array in [[-0.66, 0], [0.0, 1], [0.62, 2]]:
		var cx: float = q[0] * x
		var hw := x * 0.27
		_seg(cx, 0, minf(cx + x * 0.36, x * 0.7), 0, 9, "4a3a4c")   # coupling
		_disc(cx + hw + 7, 0, 8, "565e6a")
		_disc(cx + hw + 6, -1, 5.5, "d3dae2")
		for sx: float in [-0.6, 0.6]:
			for sy: float in [-1.0, 1.0]:
				_box(cx + sx * hw - 15, sy * 43 - 9, 30, 18, "3a2c3c", 7)
				_box(cx + sx * hw - 11, sy * 43 - 6, 22, 10, "ffb03c", 4)
		_shb(cx - hw, -40, hw * 2, 80, 10, 1.5)
		if q[1] == 0:   # wagon with logs
			_slab(cx - hw, -40, hw * 2, 80, "2fa8a0", 10, 5)
			for k in 4:
				_rod(cx - hw + 14, -26 + k * 17, cx + hw - 14, -26 + k * 17, 9, "a8693a" if k % 2 == 0 else "bd7c48")
				_disc(cx + hw - 12, -26 + k * 17, 8, "f0cc94")
				_disc(cx + hw - 12, -26 + k * 17, 3.5, "bd7c48")
		elif q[1] == 1:   # wagon with bricks
			_slab(cx - hw, -40, hw * 2, 80, "ff86b8", 10, 5)
			_box(cx - hw + 9, -31, hw * 2 - 18, 59, "a03a6a", 6)
			for k in 6:
				_at(cx - hw + 26 + (k % 3) * (hw - 24), -15 + (k / 3) * 28, sin(k * 2.0) * 0.25)
				_slab(-14, -12, 28, 25, ["ffd23c", "8a5ad0", "fff6e2", "35b8b0", "ff8a3c", "a9d85a"][k], 4, 4)
			_at()
		else:   # engine, nose to the right
			_slab(cx - hw, -40, hw * 2, 80, "7a4ac0", 10, 5)
			_shb(cx - hw * 0.3, -27, hw * 1.5, 54, 24, 1.0)
			_box(cx - hw * 0.3, -27, hw * 1.55, 54, "4a2a80", 24)
			_box(cx - hw * 0.3, -26, hw * 1.52, 48, "a57ae8", 23)
			_box(cx - hw * 0.1, -19, hw * 1.1, 9, "cbaef8", 4)
			_box(cx + hw * 0.02, -27, 7, 53, "ffd23c", 2)
			_shb(cx - hw - 3, -45, hw * 0.86, 90, 8, 1.6)
			_slab(cx - hw - 3, -45, hw * 0.86, 90, "ff8a3c", 8, 6)
			_box(cx - hw + 7, -32, hw * 0.86 - 22, 60, "ffb478", 6)
			_shd(cx + hw * 0.76, 0, 16, 1.5)
			_disc(cx + hw * 0.76, 0, 17, "3a2c3c")
			_disc(cx + hw * 0.76, -1, 14, "ffd23c")
			_disc(cx + hw * 0.76, 0, 8, "3a2c3c")
			_ball(cx + hw * 0.32, 0, 9, Color("ffd23c"))

static func _d_dinosaur(h: float, _s: int) -> void:
	var x := h + 97.0   # wooden stegosaurus on its side
	var c := Color("58b89a")
	var o := c.darkened(0.42)
	for q: Array in [[-0.28, -44, 26, -2.0], [-0.1, -66, 34, -1.75], [0.12, -70, 36, -1.5], [0.32, -52, 30, -1.25], [0.5, -26, 22, -1.0], [-0.44, -22, 18, -2.2], [0.66, -4, 15, -0.9]]:   # plates
		_at(q[0] * x, q[1] + 10, q[3])
		var p := _smooth([-6, -q[2] * 0.6, q[2] * 0.6, -q[2] * 0.72, q[2] * 1.12, 0, q[2] * 0.6, q[2] * 0.72, -6, q[2] * 0.6])
		_sh(p, 0.8)
		_poly(p, "b8481c")
		_poly(_scaled(p, 0.84, Vector2(q[2] * 0.4, 0), Vector2(0, 0)), "ff9a4a")
	_at()
	for q: Array in [[-0.2, 74, 21], [0.34, 74, 21]]:   # far legs
		_cap(q[0] * x, 40, q[0] * x + 4, q[1], q[2], o)
		_cap(q[0] * x, 40, q[0] * x + 4, q[1] - 1, q[2] - 3, c.darkened(0.2))
	var b := _smooth([-x, 22, -x * 0.94, 2, -x * 0.78, -8, -x * 0.6, 4, -x * 0.42, -18, -x * 0.14, -50, x * 0.14, -56, x * 0.4, -36, x * 0.64, 2, x * 0.98, 32, x * 0.96, 40, x * 0.6, 36, x * 0.36, 52, 0, 60, -x * 0.34, 46, -x * 0.56, 38, -x * 0.8, 44, -x * 0.96, 38])
	_sh(b, 1.3)
	for q: Array in [[0.72, 10, -1.0], [0.83, 18, -0.75]]:
		_poly(_leafp(q[0] * x, q[1] + 6, 30, 7, q[2]), "fff2d6")
	_poly(b, o)
	_poly(_scaled(b, 0.965, Vector2(0, 0), Vector2(0, 0)), c)
	_poly(_smooth([-x * 0.4, 28, -x * 0.1, 40, x * 0.3, 34, x * 0.5, 26, x * 0.3, 46, 0, 54, -x * 0.32, 42]), c.lightened(0.35))
	for q: Array in [[-0.32, 0.0], [0.2, 0.0]]:   # near legs
		_shc(q[0] * x, 40, q[0] * x, 78, 22, 0.5)
		_cap(q[0] * x, 30, q[0] * x, 76, 23, o)
		_cap(q[0] * x, 26, q[0] * x, 75, 20, c.lightened(0.06))
		for k in 3:
			_disc(q[0] * x - 11 + k * 11, 91, 4.5, "fff2d6")
	for q: Array in [[-0.08, -26, 10], [0.12, -30, 13], [0.32, -12, 9], [0.06, 2, 8], [-0.24, -8, 8], [0.52, 10, 7]]:
		_disc(q[0] * x, q[1], q[2], c.lightened(0.28))
	_disc(-x * 0.8, 10, 9, "ffffff")
	_disc(-x * 0.81, 11, 5, "1c2a26")
	_arc(-x * 0.86, 20, 15, 0.5, 2.2, 3.5, o)
	_disc(-x * 0.72, 24, 6, "f0a08a99")
	_disc(-x * 0.95, 14, 2.5, o)

# ================================================================ bath
static func _bubbles(x: float, y: float, r: float, n: int, seed: float) -> void:   # a little heap of foam
	for k in n:
		var d := Vector2.from_angle(seed + k * 2.4) * r * sqrt(k / float(n))
		var q := r * (0.42 - 0.24 * k / n)
		_disc(x + d.x, y + d.y, q, "ffffffe8")
		_arc(x + d.x, y + d.y, q * 0.86, 0.2, 2.0, q * 0.16, "9fd3e8b0")
		_disc(x + d.x - q * 0.3, y + d.y - q * 0.35, q * 0.2, "ffffff")

static func _d_soap(h: float, s: int) -> void:
	var c := _pk(["ff9fbd", "a5dc8c", "c3a8f2", "ffc27d"], s)
	var x := h + 92.0
	_shb(-x, -80, x * 2, 160, 62, 1.3)
	_box(-x, -80, x * 2, 160, c.darkened(0.3), 62)
	_box(-x + 3, -79, x * 2 - 6, 146, c, 58)
	_box(-x + 22, -60, x * 2 - 44, 104, c.darkened(0.1), 44)
	_box(-x + 25, -55, x * 2 - 47, 100, c.lightened(0.14), 42)
	_text(2, -3, "SOAP", 58, c.lightened(0.55))
	_text(0, -6, "SOAP", 58, c.darkened(0.28))
	_seg(-x + 48, -68, x * 0.3, -68, 9, "ffffffb0")
	_bubbles(x - 30, 42, 34, 7, s)

static func _d_toothbrush(h: float, s: int) -> void:
	var c := _pk(["f0587c", "20a8a0", "8a62d8", "ff8a3c"], s)
	var x := h + 94.0
	_shc(-x + 62, 0, x * 0.34, 0, 58, 1.2)
	_shb(x * 0.62, -72, x * 0.38, 144, 50, 1.2)
	_cap(x * 0.2, 0, x * 0.72, 0, 33, c.darkened(0.35))
	_cap(x * 0.2, -4, x * 0.72, -4, 25, c)
	_cap(-x + 62, 0, x * 0.22, 0, 60, c.darkened(0.35))
	_cap(-x + 62, -5, x * 0.22, -5, 50, c)
	_cap(-x * 0.62, -4, x * 0.06, -4, 30, "ffffff")   # rubber grip
	var m := PackedVector2Array()
	for k in 7:
		var gx := lerpf(-x * 0.6, x * 0.04, k / 6.0)
		m.append_array([Vector2(gx, -28), Vector2(gx, 20)])
	_many(m, 13, c.lightened(0.35))
	_seg(-x + 60, -40, x * 0.2, -40, 10, "ffffff80")
	_box(x * 0.62, -72, x * 0.38, 144, c.darkened(0.35), 50)
	_box(x * 0.625, -69, x * 0.37, 130, c.lightened(0.2), 46)
	for i in 5:   # bristles
		for j in 3:
			var p := Vector2(x * (0.68 + i * 0.062), -42 + j * 40)
			_disc(p.x + 3, p.y + 5, 20, "00000028")
			_disc(p.x, p.y, 19, "ffffff" if (i + j) % 2 else "7fd4f0")

static func _d_toothpaste(h: float, s: int) -> void:
	var c := _pk(["e8405c", "1f9fb0", "7a5ad0"], s)
	var x := h + 94.0
	var tube := _v([-x, -92, -x + 34, -92, x - 104, -66, x - 74, -36, x - 74, 36, x - 104, 66, -x + 34, 92, -x, 92])
	_sh(tube, 1.3)
	_poly(tube, "9fb6c4")
	_poly(_v([-x + 4, -87, -x + 34, -87, x - 106, -61, x - 78, -33, x - 78, 28, x - 106, 54, -x + 34, 80, -x + 4, 80]), "fbfeff")
	_poly(_v([-x + 60, -84, -x + 116, -80, x - 128, 52, x - 176, 56]), c)
	_poly(_v([-x + 130, -79, -x + 152, -77, x - 98, 48, x - 116, 51]), c.lightened(0.45))
	_box(-x, -92, 30, 184, "c3d3dc", 5)   # crimped end
	var m := PackedVector2Array()
	for k in 11:
		m.append_array([Vector2(-x + 5, -80 + k * 16), Vector2(-x + 25, -80 + k * 16)])
	_many(m, 4, "8fa6b4")
	_text(8, -8, "MINT", 74, "ffffff")
	_text(4, -12, "MINT", 74, "17586a")
	_slab(x - 78, -42, 78, 84, c, 10, 8)
	for k in 4:
		_seg(x - 64 + k * 16, -34, x - 64 + k * 16, 26, 5, c.darkened(0.2))
	_seg(-x + 50, -72, x - 120, -50, 7, "ffffff")

static func _d_shampoo(h: float, s: int) -> void:
	var c := _pk(["39b89a", "ff8f5a", "a478e6", "f27aa6"], s)
	var x := h + 94.0
	_shb(-x, -88, x * 1.62, 176, 40, 1.5)
	_shb(x * 0.6, -40, x * 0.4, 80, 12, 1.5)
	_slab(x * 0.62, -42, x * 0.38, 84, "fff6e4", 12, 8)
	for k in 4:
		_seg(x * 0.7 + k * x * 0.075, -34, x * 0.7 + k * x * 0.075, 26, 5, "d8c8aa")
	_box(x * 0.44, -56, x * 0.24, 112, c.darkened(0.4), 20)
	_box(-x, -88, x * 1.62, 176, c.darkened(0.38), 42)
	_box(-x + 4, -86, x * 1.62 - 8, 160, c, 38)
	_box(-x + 14, -78, x * 1.62 - 34, 20, c.lightened(0.45), 10)
	_box(-x * 0.8, -48, x * 1.2, 102, "fffaf0", 18)
	_text(-x * 0.2, -14, "SHAMPOO", 39, c.darkened(0.35))
	for k in 3:
		_disc(-x * 0.42 + k * 46, 32, 13 - k * 2, c.lightened(0.2))
		_disc(-x * 0.42 + k * 46 - 4, 28, 4, "ffffff")

static func _d_sponge(h: float, s: int) -> void:
	var x := h + 94.0
	var c := _pk(["ffd447", "ff9fb4", "8fd8e8"], s)
	_shb(-x, -86, x * 2, 172, 26, 1.5)
	_box(-x, -86, x * 2, 172, c.darkened(0.35), 26)
	_box(-x + 3, -85, x * 2 - 6, 154, c, 24)
	_box(-x + 10, -79, x * 2 - 20, 16, c.lightened(0.4), 8)
	for k in 26:   # pores
		var p := Vector2(-x + 22 + fmod(k * 0.61803 + s % 7 * 0.1, 1.0) * (x * 2 - 44), -58 + fmod(k * k * 0.317 + k * 0.41, 1.0) * 108)
		var r := 4.0 + fmod(k * 2.7, 8.0)
		_disc(p.x, p.y, r, c.darkened(0.3))
		_disc(p.x + r * 0.2, p.y + r * 0.25, r * 0.7, c.darkened(0.16))
	_bubbles(-x + 40, 48, 40, 8, s)

static func _d_razor(h: float, s: int) -> void:
	var c := _pk(["ff8a3c", "2aa9b8", "b06ae0"], s)
	var x := h + 94.0
	_shc(-x + 34, 0, x - 90, 0, 32, 1.3)
	_shb(x - 88, -94, 84, 188, 14, 1.3)
	_rod(-x + 34, 0, x - 80, 0, 33, c)
	var m := PackedVector2Array()
	for k in 9:
		m.append_array([Vector2(-x + 60 + k * 26, -22), Vector2(-x + 60 + k * 26, 20)])
	_many(m, 9, c.darkened(0.3))
	_disc(-x + 32, 0, 11, c.darkened(0.45))
	_poly(_v([x - 120, -20, x - 84, -60, x - 84, 60, x - 120, 20]), c.darkened(0.2))
	_slab(x - 88, -94, 86, 188, "f4f8fb", 14, 7)
	_box(x - 76, -82, 14, 158, c, 6)
	for k in 3:
		_box(x - 54 + k * 15, -80, 9, 154, "7f8f9e", 2)
		_seg(x - 52 + k * 15, -78, x - 52 + k * 15, 70, 3, "ffffff")

static func _d_toiletroll(_h: float, s: int) -> void:
	_shd(-6, -6, 88, 1.8)
	_shb(4, 14, 88, 78, 4, 0.6)
	_box(4, 10, 90, 84, "d3dde4", 4)   # loose end
	_box(6, 10, 86, 80, "ffffff", 4)
	_many(_v([10, 78, 90, 78]), 3, "c3d0d8")
	for k in 4:
		_poly(_leafp(48 + cos(k * PI / 2) * 3, 48 + sin(k * PI / 2) * 3, 17, 6, k * PI / 2 + 0.4), "ffb9cc")
	_disc(-6, -6, 88, "cbd7df")
	_disc(-8, -9, 84, "ffffff")
	for k in 4:
		_arc(-8, -9, 74 - k * 11, 0.4 + k * 1.3 + s % 5, 4.6 + k * 1.3 + s % 5, 3, "d3dee5")
	_disc(-8, -9, 32, "a87848")
	_disc(-8, -9, 26, "d2a26c")
	_disc(-5, -5, 23, "5f4530")
	_arc(-8, -9, 29, 3.4, 4.8, 4, "f0cf9c")

## Rubber duck from the side, 200 units wide, beak to the left.
static func _duck(c: Color) -> void:
	var o := c.darkened(0.32)
	var body := _smooth([-76, 24, -56, -4, -14, -8, 24, 0, 56, -8, 78, -30, 95, -38, 94, 8, 78, 50, 36, 78, -28, 80, -66, 62])
	_sh(body, 1.3)
	_shd(-34, -36, 46, 1.3)
	_poly(body, o)
	_poly(_scaled(body, 0.945, Vector2(5, 34), Vector2(-1, -2)), c)
	_poly(_smooth([-56, 58, -20, 66, 34, 62, 70, 36, 56, 62, 26, 74, -28, 74]), c.darkened(0.12))
	_poly(_smooth([-14, 30, 22, 18, 62, 10, 54, 42, 22, 56, -8, 50]), o)
	_poly(_smooth([-10, 30, 22, 20, 57, 13, 50, 39, 21, 51, -5, 47]), c.lightened(0.22))
	_many(_v([14, 46, 22, 38, 30, 44, 38, 34]), 4, c.darkened(0.15))
	_disc(-34, -36, 48, o)
	_disc(-35, -38, 45, c)
	_disc(-44, -52, 25, c.lightened(0.24))
	_poly(_smooth([-70, -40, -94, -36, -99, -26, -86, -20, -92, -12, -78, -8, -64, -18]), "b34a10")
	_poly(_smooth([-70, -38, -92, -34, -95, -27, -80, -23, -66, -24]), "ff9a2e")
	_poly(_smooth([-68, -21, -84, -18, -86, -13, -76, -11, -65, -18]), "f27a18")
	_disc(-52, -46, 11, "ffffff")
	_disc(-54, -45, 7.5, "1d1b26")
	_disc(-57, -48, 3, "ffffff")
	_disc(-30, -26, 9, "ff9a6a70")
	_oval(-30, -70, 15, 6, "ffffffc0", -0.1)
	_path(_curve([-32, -82, -26, -97, -14, -92], 6), 6, o)

static func _d_duckling(_h: float, s: int) -> void:
	_duck(_pk(["ffd21f", "ffa6c4", "8edcc4"], s))

static func _d_cottonbud(h: float, s: int) -> void:
	var x := h + 90.0
	_shc(-x + 60, 0, x - 60, 0, 46, 0.9)
	_rod(-x + 90, 0, x - 90, 0, 30, _pk(["ff9fc0", "7fcfe8", "b9a0f0"], s))
	for q: float in [-1.0, 1.0]:
		_cap(q * (x - 150), 0, q * (x - 72), 0, 80, "b9c8d2")
		_cap(q * (x - 150), -7, q * (x - 72), -7, 70, "ffffff")

static func _d_bathpearl(_h: float, s: int) -> void:
	var c := _pk(["ff8fb8", "b494f4", "6fd0c8", "ffb870"], s)
	_shd(0, 0, 95, 1.0)
	_ball(0, 0, 96, c)
	_arc(0, 0, 74, 0.5, 1.8, 11, c.lightened(0.5))

static func _d_plugchain(_h: float, _s: int) -> void:
	var chain := _curve([24, 22, 70, 38, 82, -8, 52, -52, 2, -84, -48, -76, -86, -44, -80, 0], 9)
	_shl(chain, 11, 0.7)
	for k in chain.size():
		_disc(chain[k].x, chain[k].y, 6.4, "5f6c7a")
		_disc(chain[k].x - 1, chain[k].y - 1.5, 4.8, "e8eef4")
	_ring(-80, 8, 12, 6, "6a7886")
	_ring(-80, 7, 12, 3, "dfe7ee")
	_shd(4, 30, 62, 1.5)
	_disc(4, 30, 64, "15181e")
	_disc(3, 28, 61, "3a404b")
	_ring(3, 28, 50, 5, "20242b")
	_disc(3, 28, 38, "4b525f")
	_arc(3, 28, 56, 3.3, 4.6, 5, "8f9aa8")
	_ring(10, 25, 17, 9, "5f6c7a")
	_ring(9, 23, 17, 5, "e8eef4")
	_disc(3, 28, 7, "a9b6c2")

static func _d_bigduck(_h: float, _s: int) -> void:
	for k in 3:   # ripples and foam round its belly
		_path(_ell(0, 46, 92 - k * 5, 46 - k * 4), 3, ["ffffff70", "ffffff40", "ffffff28"][k])
	_duck(Color("ffcf1a"))
	_shb(2, -8, 30, 12, 4, 0.4)
	for k in 5:
		_bubbles(-64 + k * 33, 78 + (k % 2) * 6, 15, 5, k * 1.7)
	# sailor's cap
	_oval(-28, -80, 30, 13, "c3d2de", 0.12)
	_oval(-28, -83, 28, 11, "ffffff", 0.12)
	_poly(_smooth([-46, -86, -40, -98, -16, -96, -10, -84, -28, -80]), "ffffff")
	_path(_curve([-47, -84, -28, -80, -10, -81], 6), 5, "2f62b8")

static func _d_towel(h: float, _s: int) -> void:
	var x := h + 94.0
	var c := Color("ef6f8e")
	_shb(-x, -90, x * 2, 180, 14, 1.7)
	for q: float in [-1.0, 1.0]:   # fringe
		var m := PackedVector2Array()
		for k in 24:
			m.append_array([Vector2(q * (x - 14), -80 + k * 7), Vector2(q * x, -81 + k * 7.1)])
		_many(m, 4, "fff0f2")
	_slab(-x + 12, -90, x * 2 - 24, 180, c, 12, 6)
	for q: float in [-1.0, 1.0]:   # woven borders
		_box(q * (x - 40) - 9, -86, 18, 170, "ffffff", 2)
		_box(q * (x - 40) - 3, -86, 6, 170, "2fa8b4", 0)
		_box(q * (x - 60) - 3, -86, 6, 170, "ffffffb0", 0)
	var fluff := PackedVector2Array()
	for k in 130:
		var p := Vector2(-x + 84 + fmod(k * 61.803, x * 2 - 168), -78 + fmod(k * 38.19, 150.0))
		fluff.append_array([p, p + Vector2(4, 3)])
	_many(fluff, 2.5, c.lightened(0.3))
	_seg(-x + 16, 40, x - 16, 40, 3, c.darkened(0.28))
	_seg(-x + 16, 43, x - 16, 43, 2, c.lightened(0.3))
	# smaller towel rolled up on top, with a ribbon
	_shc(-x * 0.42, -14, x * 0.42, -14, 38, 1.6)
	_box(-x * 0.62, -52, x * 1.24, 76, "2a7f90", 30)
	_box(-x * 0.61, -51, x * 1.22, 70, "53c0cc", 28)
	_box(-x * 0.56, -46, x * 1.12, 12, "a5e6ec", 6)
	var rib := PackedVector2Array()
	for k in 20:
		var px := lerpf(-x * 0.54, x * 0.54, k / 19.0)
		rib.append_array([Vector2(px, -30), Vector2(px, 12)])
	_many(rib, 2, "2f97a6")
	_oval(-x * 0.56, -14, 12, 36, "2a7f90")
	_oval(-x * 0.57, -15, 9, 32, "8adde4")
	for k in 3:
		_path(_ell(-x * 0.57, -15, 7 - k * 2.4, 26 - k * 8), 2, "2a7f90")
	_box(-10, -53, 20, 78, "ffe39a", 2)
	_box(-10, -53, 5, 78, "fff6d8", 2)
	for q: float in [-1.0, 1.0]:
		_poly(_leafp(0, -14, 34, 13, 0.35 if q > 0 else PI - 0.35), "d9a53c")
		_poly(_leafp(0, -16, 31, 10, 0.35 if q > 0 else PI - 0.35), "ffe39a")
	_disc(0, -15, 8, "e8b850")

static func _d_showerhead(h: float, _s: int) -> void:
	var x := h + 94.0
	var hose := _curve([x - 34, 0, x - 4, 30, x - 40, 70, x - 110, 76, x - 150, 50, x - 210, 62, x - 250, 84], 9)
	_shl(hose, 17, 0.8)
	_path(hose, 17, "5f6d7b")
	_path(hose, 12, "c9d5df")
	var rib := PackedVector2Array()
	for k in range(0, hose.size() - 1):
		for q: float in [0.0, 0.5]:
			var p := hose[k].lerp(hose[k + 1], q)
			var n := (hose[k + 1] - hose[k]).normalized().orthogonal() * 6
			rib.append_array([p + n, p - n])
	_many(rib, 2.4, "7f8fa0")
	_shc(-x + 150, 0, x - 40, 0, 20, 1.6)
	_rod(-x + 150, 0, x - 40, 0, 21, "dbe5ec")
	_box(x * 0.2, -15, x * 0.42, 27, "2fa8b4", 10)
	_seg(x * 0.24, -9, x * 0.58, -9, 4, "a5e6ec")
	_slab(x - 52, -22, 26, 44, "a9b8c5", 5, 4)
	var cx := -x + 92.0
	_shd(cx, 0, 88, 1.9)
	_disc(cx, 0, 90, "5f6d7b")
	_disc(cx - 1, -2, 87, "e4edf3")
	_arc(cx - 1, -2, 80, 2.7, 4.9, 9, "ffffff")
	_disc(cx, 0, 70, "8fa1b0")
	_disc(cx, 1, 67, "f6fafc")
	for r: Array in [[56, 18, 0.0], [39, 12, 0.2], [22, 7, 0.0]]:
		for k in int(r[1]):
			var p := Vector2.from_angle(k * TAU / r[1] + r[2]) * float(r[0])
			_disc(cx + p.x, p.y + 1, 5, "2fa8b4")
			_disc(cx + p.x - 1, p.y, 2, "0f5a66")
	_disc(cx, 1, 8, "2fa8b4")
	for k in 7:   # drops
		var d := Vector2.from_angle(1.5 + k * 0.5) * (99 + (k % 3) * 5)
		if absf(d.y) < 90.0 and cx + d.x > -x:
			_disc(cx + d.x, d.y, 6 - k % 3, "5cc0ea")

static func _d_bathscale(_h: float, _s: int) -> void:
	_shb(-86, -84, 172, 168, 22, 1.5)
	_box(-86, -84, 172, 168, "2b7f8c", 24)
	_box(-84, -83, 168, 160, "5fc6cf", 22)
	_box(-78, -78, 156, 8, "b5ecef", 4)
	for q: float in [-1.0, 1.0]:   # ribbed rubber for the feet
		_box(q * 43 - 31, -18, 62, 88, "2b7f8c", 16)
		_box(q * 43 - 29, -17, 58, 83, "f4fbfb", 14)
		var m := PackedVector2Array()
		for k in 8:
			m.append_array([Vector2(q * 43 - 22, -6 + k * 9), Vector2(q * 43 + 22, -6 + k * 9)])
		_many(m, 3, "a9cfd4")
		_oval(q * 41, 38, 12, 20, "2b7f8c50", q * 0.12)
		_oval(q * 43, 4, 15, 15, "2b7f8c50")
		for k in 5:
			_disc(q * 43 - q * 14 + q * k * 7, -12 + absf(k - 1.0) * 1.5, 5.0 - k * 0.6, "2b7f8c50")
	# dial
	_disc(0, -40, 41, "1f5f6a")
	_disc(0, -41, 38, "ffffff")
	var t := PackedVector2Array()
	for k in 25:
		var d := Vector2.from_angle(PI * 0.86 + k * PI * 1.28 / 24)
		t.append_array([Vector2(0, -38) + d * (24 if k % 4 == 0 else 28), Vector2(0, -38) + d * 33])
	_many(t, 1.8, "34404c")
	_arc(0, -38, 30, PI * 1.86, PI * 2.14, 7, "ff6a5a")
	_text(-22, -21, "0", 9, "34404c")
	_text(0, -16, "OUCH!", 11, "e0403a")
	_seg(0, -38, 27, -40, 4, "e0403a")
	_disc(0, -38, 6, "34404c")
	_arc(0, -41, 34, 3.5, 4.5, 4, "bfe8ee")
	_bubbles(-72, 72, 15, 6, 1.0)

# ================================================================ pool
const BALLS = ["ffc91f", "2456c8", "e02f2f", "6a3aa8", "ff7f1f", "12854a", "8c1f34", "1c1c24"]
## Numbered ball, 1-15; from 9 on with a white band.
static func _pball(x: float, y: float, r: float, n: int, rot: float) -> void:
	var c := Color(String(BALLS[(n - 1) % 8]))
	var u := Vector2.from_angle(rot)
	if n > 8:
		_disc(x, y, r, "b9ad93")
		_disc(x - r * 0.03, y - r * 0.05, r * 0.95, "fffaf0")
		var p := PackedVector2Array()
		for q: float in [0.0, PI]:
			for i in 9:
				p.append(Vector2(x, y) + Vector2.from_angle(rot + q - 0.62 + 1.24 * i / 8.0) * r * 0.97)
		_poly(p, c)
	else:
		_disc(x, y, r, c.darkened(0.4))
		_disc(x - r * 0.04, y - r * 0.06, r * 0.93, c)
		_disc(x - r * 0.18, y - r * 0.2, r * 0.6, c.lightened(0.12))
	_arc(x, y, r * 0.88, 0.1, 1.7, r * 0.16, "00000030")
	var o := Vector2(x, y) + u.orthogonal() * r * 0.08
	_disc(o.x, o.y, r * 0.46, "fffaf0")
	_text(o.x, o.y - r * 0.01, str(n), r * (0.62 if n < 10 else 0.5), "1c1c24")
	_oval(x - r * 0.46, y - r * 0.52, r * 0.24, r * 0.13, "ffffffe0", -0.75)

static func _d_poolball(_h: float, s: int) -> void:
	_shd(0, 0, 96, 1.6)
	_pball(0, 0, 98, s % 15 + 1, fmod(s * 0.7, 1.0) - 0.5)
	_arc(0, 0, 84, 0.5, 1.3, 7, "4fd08a50")   # the cloth shines back

static func _d_chalk(_h: float, s: int) -> void:
	var c := _pk(["2f86d8", "2f86d8", "d24a78", "27a08a"], s)
	_poly(_blob(6, 10, 98, 0.05, 6, s), Color(c, 0.22))
	_shb(-74, -74, 148, 148, 8, 1.8)
	_box(-74, -74, 148, 148, c.darkened(0.5), 9)
	_box(-73, -74, 146, 138, c.darkened(0.22), 9)
	_box(-62, -63, 124, 116, c.lightened(0.06), 7)
	_many(_v([-73, -30, -62, -30, -73, 20, -62, 20, 62, -30, 73, -30, 62, 20, 73, 20]), 5, "fff3d0")
	_poly(_blob(0, -5, 47, 0.05, 4, s), c.darkened(0.2))
	_poly(_blob(3, 0, 40, 0.05, 4, s), c.lightened(0.25))
	_arc(0, -4, 34, 3.4, 4.6, 7, c.darkened(0.1))
	for k in 7:
		_disc(cos(k * 2.4 + s) * 84, sin(k * 2.4 + s) * 82, 3 + k % 3 * 2, c.lightened(0.15))

static func _cue(x0: float, x1: float, w0: float, w1: float, wrap: Color) -> void:   # butt at x0, tip at x1
	var l := x1 - x0
	var y := func(k: float) -> float: return lerpf(w0, w1, k)
	var part := func(a: float, b: float, c: Color) -> void:
		var ya: float = y.call(a)
		var yb: float = y.call(b)
		_poly(_v([x0 + l * a, -ya, x0 + l * b, -yb, x0 + l * b, yb, x0 + l * a, ya]), c.darkened(0.35))
		_poly(_v([x0 + l * a, -ya * 0.86, x0 + l * b, -yb * 0.86, x0 + l * b, yb * 0.5, x0 + l * a, ya * 0.5]), c)
	_sh(_v([x0, -w0, x1, -w1, x1, w1, x0, w0]), 1.1)
	part.call(0.0, 0.025, Color("2a2630"))
	part.call(0.025, 0.12, Color("7a2f1c"))
	part.call(0.12, 0.29, wrap)
	part.call(0.29, 0.46, Color("7a2f1c"))
	part.call(0.46, 0.475, Color("f2ead8"))
	part.call(0.475, 0.965, Color("ecc68c"))
	part.call(0.965, 0.985, Color("fbf6ea"))
	part.call(0.985, 1.0, Color("2f86d8"))
	for k in 4:   # inlaid points
		var yk: float = y.call(0.3) * (-0.55 + k * 0.36)
		_poly(_v([x0 + l * 0.295, yk - w0 * 0.14, x0 + l * (0.41 if k % 2 else 0.37), yk, x0 + l * 0.295, yk + w0 * 0.14]), "f0d9a0" if k % 2 == 0 else "1f1a22")
	var m := PackedVector2Array()
	for k in 16:
		var a := 0.125 + k * 0.0108
		var ya: float = y.call(a)
		m.append_array([Vector2(x0 + l * a, -ya * 0.8), Vector2(x0 + l * (a + 0.004), ya * 0.8)])
	_many(m, l * 0.0028, wrap.lightened(0.3))
	_seg(x0 + l * 0.03, -float(y.call(0.0)) * 0.6, x0 + l * 0.96, -float(y.call(0.96)) * 0.55, w1 * 0.3, "ffffff90")

static func _d_cuestick(h: float, s: int) -> void:
	_cue(-h - 90, h + 96, 84, 42, _pk(["2b3f78", "3a3440", "27614a"], s))

static func _pnut(x: float, y: float, r: float, rot: float) -> void:
	var u := Vector2.from_angle(rot) * r * 0.44
	for q: Array in [[0.56, "8a5a26"], [0.49, "d9a558"]]:
		_disc(x - u.x, y - u.y, r * float(q[0]) * 1.03, q[1])
		_disc(x + u.x, y + u.y, r * float(q[0]) * 0.93, q[1])
	_disc(x, y, r * 0.38, "d9a558")
	_disc(x - u.x - r * 0.1, y - u.y - r * 0.14, r * 0.2, "f2cf92")
	_disc(x + u.x - r * 0.1, y + u.y - r * 0.12, r * 0.17, "f2cf92")

static func _d_peanut(_h: float, _s: int) -> void:
	_shc(-42, 0, 42, 0, 50, 1.0)
	_pnut(0, 0, 97, 0)
	_many(_v([-70, -20, -56, 26, -40, -34, -28, 30, 26, -30, 36, 26, 52, -26, 64, 16]), 5, "a8702e")

static func _d_peanutbowl(_h: float, _s: int) -> void:
	_shd(0, 0, 96, 1.7)
	_disc(0, 0, 98, "5e3014")
	_disc(-1, -2, 95, "b5713a")
	_arc(-1, -2, 89, 2.9, 5.0, 6, "eab77c")
	_disc(0, 0, 80, "5e3014")
	_disc(1, 3, 77, "7d4622")
	for k in 38:
		var d := Vector2.from_angle(k * 2.4) * 66 * sqrt((37 - k) / 37.0)
		_disc(d.x + 3, d.y + 5, 13, "00000028")
		_pnut(d.x, d.y, 17, k * 1.3)

static func _d_baizebrush(h: float, _s: int) -> void:
	var x := h + 94.0
	_shb(-x, -88, x * 2, 176, 30, 1.6)
	var m := PackedVector2Array()
	for k in 60:   # bristles stick out all round
		var u := lerpf(-x + 20, x - 20, k / 59.0)
		m.append_array([Vector2(u, -70), Vector2(u - 4 + k % 3 * 4, -96 + k % 2 * 5), Vector2(u, 70), Vector2(u - 4 + k % 3 * 4, 97 - k % 2 * 5)])
	_many(m, 6, "2c2830")
	_box(-x + 4, -80, x * 2 - 8, 162, "5e2a12", 34)
	_box(-x + 7, -79, x * 2 - 14, 146, "a8562a", 30)
	_box(-x + 26, -58, x * 2 - 52, 100, "8a4220", 24)
	_box(-x + 28, -54, x * 2 - 56, 94, "c2733c", 22)
	_seg(-x + 40, -68, x - 60, -68, 8, "ffffff70")
	for q: float in [-1.0, 1.0]:
		_screw(q * (x - 48), -6, 11, "e6bf5a")
	_text(0, -6, "BRUSH", 46, "6e3014")

static func _d_cueglove(h: float, s: int) -> void:
	var x := h + 94.0
	var c := _pk(["2d2f3c", "3a3f8c"], s)
	var fingers := [[-46, -0.22, 0.96], [-8, 0.0, 1.0], [30, 0.16, 0.9]]
	for f: Array in fingers:
		var d := Vector2.from_angle(f[1]) * (x * float(f[2]) - 18)
		_shc(x * 0.1, f[0], d.x, f[0] * 0.8 + d.y * 0.5, 19)
	_shb(-x, -74, x * 1.3, 148, 34, 1.2)
	for f: Array in fingers:
		var d := Vector2.from_angle(f[1]) * (x * float(f[2]) - 18)
		var ty: float = f[0] * 0.8 + d.y * 0.5
		_cap(x * 0.05, f[0], d.x, ty, 21, c.darkened(0.4))
		_cap(x * 0.05, f[0] - 2, d.x - 2, ty - 2, 17, c.lightened(0.08))
		_disc(d.x, ty, 13, "f0c8a0")
		_disc(d.x + 2, ty, 9, c.darkened(0.55))
	_box(-x, -74, x * 1.3, 148, c.darkened(0.4), 36)
	_box(-x + 3, -73, x * 1.3 - 8, 136, c.lightened(0.08), 32)
	_slab(-x, -62, 44, 124, "e8485a", 12, 6)
	_oval(-x * 0.2, 0, 32, 36, c.darkened(0.3))
	_poly(_starp(-x * 0.2, 0, 24, 11, 5, -0.3), "ffd23c")
	_many(_v([-x + 70, -62, x * 0.1, -58, -x + 70, 52, x * 0.1, 50]), 4, c.lightened(0.35))

static func _d_coin(_h: float, s: int) -> void:
	var gold := s % 3 != 0
	var c := Color("e8b43c") if gold else Color("c6ced8")
	_shd(0, 0, 96, 0.7)
	_disc(0, 0, 97, c.darkened(0.45))
	_disc(-1, -3, 93, c)
	_ring(-1, -3, 78, 7, c.darkened(0.25))
	_disc(-1, -3, 66, c.lightened(0.2))
	_text(0, -4, ["1", "2", "5"][s % 3], 92, c.darkened(0.5))
	_arc(-1, -3, 86, 3.3, 4.7, 8, c.lightened(0.7))

static func _d_coaster(_h: float, s: int) -> void:
	var c := _pk(["e0523c", "e8a02c", "2f6fb8"], s)
	_shd(0, 0, 96, 0.7)
	_disc(0, 0, 97, "a88458")
	_disc(-1, -3, 95, "f7ecd2")
	_disc(-1, -3, 84, c)
	_disc(-1, -3, 62, "f7ecd2")
	for k in 12:
		var d := Vector2.from_angle(k * TAU / 12) * 73
		_disc(d.x - 1, d.y - 3, 5, "f7ecd2")
	_pball(-1, -3, 40, 8, 0.0)
	_arc(14, 12, 70, 0.0, 4.9, 6, "7a502038")

static func _d_crisps(h: float, _s: int) -> void:
	var x := h + 92.0
	var top := PackedVector2Array()
	for k in 17:
		top.append(Vector2(-x + 34 + (0 if k % 2 else 8), -88 + k * 11))
	var bag := PackedVector2Array([Vector2(x - 6, 90), Vector2(x - 14, 40), Vector2(x - 6, -6), Vector2(x - 14, -50), Vector2(x - 6, -90)])
	bag.append_array(top)
	_sh(bag, 1.7)
	_poly(bag, "8c1f34")
	_poly(_scaled(bag, 0.955, Vector2(8, 0), Vector2(0, -2)), "e8433c")
	_poly(_smooth([-x + 60, -76, x * 0.4, -68, x - 34, -80, x - 40, -52, 0, -44, -x + 56, -56]), "ff7a62")
	_box(x - 32, -86, 24, 172, "c22c34", 2)
	var m := PackedVector2Array()
	for k in 4:
		m.append_array([Vector2(x - 28 + k * 6, -82), Vector2(x - 28 + k * 6, 80)])
	_many(m, 2, "ff9a80")
	_oval(6, 0, x * 0.56, 46, "ffd23c")
	_oval(6, -2, x * 0.53, 41, "fff0b0")
	_text(6, -4, "CRISPS", 38, "c22c34")
	_many(_v([-x * 0.3, 66, -x * 0.1, 58, x * 0.2, 72, x * 0.42, 62, -x * 0.45, -60, -x * 0.3, -52]), 4, "ffffff70")
	for q: Array in [[-x + 30, -46, 24, 0.3], [-x + 26, 6, 27, 1.4], [-x + 32, 56, 24, 2.5]]:   # falling out
		_oval(q[0] + 3, q[1] + 6, q[2], q[2] * 0.78, "00000030", q[3])
		_oval(q[0], q[1], q[2], q[2] * 0.78, "c98a22", q[3])
		_oval(q[0] - 1, q[1] - 2, q[2] * 0.88, q[2] * 0.66, "ffd564", q[3])
		_arc(q[0], q[1], q[2] * 0.42, q[3], q[3] + 2.2, 3, "e0a432")
		_disc(q[0] + 6, q[1] - 5, 2.4, "c98a22")

static func _tri(r: float, q: float) -> PackedVector2Array:   # rounded triangle pointing up
	var p := PackedVector2Array()
	for k in 3:
		var a := -PI / 2 + k * TAU / 3
		for i in 9:
			p.append(Vector2.from_angle(a) * r + Vector2.from_angle(a - PI / 3 + TAU / 3 * i / 8.0) * q)
	return p

static func _d_ballrack(_h: float, _s: int) -> void:
	_at(0, 16)
	var frame := _tri(70, 27)
	_sh(frame, 1.2)
	_poly(frame, "4a2210")
	_poly(Transform2D(0, Vector2(-0.6, -1.4)) * _tri(70, 25.6), "a8562a")
	_poly(Transform2D(0, Vector2(-0.6, -1.4)) * _tri(70, 23), "c9793f")
	_poly(_tri(70, 18.5), "4a2210")
	_poly(_tri(70, 17), "1f6a40")
	_poly(Transform2D(0, Vector2(2, 4)) * _tri(66, 14), "17512f")
	var order := [1, 11, 3, 6, 8, 14, 9, 4, 15, 2, 13, 10, 7, 12, 5]
	var n := 0
	var b := 15.1
	for i in 5:
		for j in i + 1:
			var p := Vector2((j - i * 0.5) * 2 * b, -70 + i * b * 1.732)
			_disc(p.x + 2, p.y + 4, b, "00000048")
			_pball(p.x, p.y, b * 0.99, order[n], sin(n * 2.7) * 0.7)
			n += 1
	for k in 3:   # brass corners
		var d := Vector2.from_angle(-PI / 2 + k * TAU / 3)
		_arc(d.x * 70 - 0.6, d.y * 70 - 1.4, 22, d.angle() - 0.7, d.angle() + 0.7, 5, "8a6418")
		_arc(d.x * 70 - 0.8, d.y * 70 - 1.8, 22, d.angle() - 0.66, d.angle() + 0.66, 3, "f0c95a")
	_at()

static func _d_bigdrink(_h: float, _s: int) -> void:
	_shd(0, 0, 97, 0.5)
	_disc(0, 0, 98, "8a6538")   # cork coaster
	_disc(-1, -2, 96, "d2a56a")
	for k in 46:
		var d := Vector2.from_angle(k * 2.4) * (77 + fmod(k * 7.7, 16.0))
		_disc(d.x, d.y, 1.8 + k % 3 * 0.7, "a87c44")
	_ring(-1, -2, 91, 2.5, "b5874c")
	_shd(0, -2, 68, 2.4)
	_disc(0, -2, 71, "8fb8c4")
	_disc(-1, -4, 68, "e6f6fa")
	_disc(0, -3, 61, "5a2412")   # cola
	_disc(-2, -6, 57, "8a3c1c")
	_arc(0, -3, 59, 0.2, 2.6, 3, "d98a4a")
	for q: Array in [[-24, -26, 0.4, 30], [18, 18, -0.3, 32], [-22, 22, 1.0, 26]]:   # ice
		_cur = _base * Transform2D(q[2], Vector2(q[0], q[1]))
		_ci.draw_set_transform_matrix(_cur)
		var w := float(q[3])
		_box(-w * 0.5, -w * 0.5, w, w, "bfe2ee90", 6)
		_box(-w * 0.5 + 2, -w * 0.5 + 2, w - 5, w - 5, "f2fcffb0", 5)
		_seg(-w * 0.3, -w * 0.28, w * 0.18, -w * 0.28, 3, "ffffff")
	_at()
	for k in 16:   # fizz
		var d := Vector2.from_angle(k * 2.4 + 0.5) * (12 + fmod(k * 9.1, 40.0))
		_ring(d.x, d.y - 4, 1.8 + k % 3, 1, "ffd9b0")
	# lemon on the rim
	_shd(44, -44, 26, 1.0)
	_disc(44, -46, 28, "d99a14")
	_disc(44, -46, 26, "ffd93c")
	_disc(44, -46, 22, "fff6c4")
	for k in 8:
		_at(44, -46, k * TAU / 8)
		_poly(_v([3, 0, 18, -6.2, 20, 0, 18, 6.2]), "ffe266")
	_at()
	# striped straw
	_shc(-8, -10, -62, -66, 6, 1.6)
	_cap(-8, -10, -62, -66, 7, "b8303a")
	_cap(-8, -10, -62, -66, 5.6, "ffffff")
	for k in 6:
		var p := Vector2(-14, -16).lerp(Vector2(-58, -62), k / 5.0)
		_seg(p.x - 4, p.y + 2, p.x + 2, p.y + 4.5, 4.4, "e8433c")
	_disc(-63, -67, 4, "6a1a22")
	_arc(-1, -4, 65, 3.3, 4.3, 5, "ffffff")
	_arc(-1, -4, 65, 0.6, 1.2, 4, "ffffffa0")

static func _d_scoreboard(h: float, _s: int) -> void:
	var x := h + 94.0
	_shb(-x, -92, x * 2, 184, 12, 1.6)
	_box(-x, -92, x * 2, 184, "4a2210", 14)
	_box(-x + 2, -91, x * 2 - 4, 176, "a8562a", 13)
	_box(-x + 6, -88, x * 2 - 12, 7, "dc9a60", 3)
	_box(-x + 15, -74, x * 2 - 30, 92, "4a2210", 6)
	_box(-x + 18, -70, x * 2 - 36, 86, "2a3a36", 5)
	_box(-x + 40, -60, 60, 40, "3a4d4830", 10)
	_text(-x * 0.48, -50, "PLAYER 1", 19, "f4f1e6")
	_text(x * 0.48, -50, "PLAYER 2", 19, "f4f1e6")
	_many(_v([0, -64, 0, 10]), 3, "f4f1e6b0")
	_many(_v([-x * 0.82, -36, -x * 0.14, -37, x * 0.14, -37, x * 0.82, -36]), 2.5, "f4f1e680")
	for q in 2:   # chalk tallies
		var m := PackedVector2Array()
		for k in [7, 4][q]:
			var g := int(k / 5.0)
			var px: float = [-x * 0.76, x * 0.24][q] + (k - g * 5) * 13 + g * 74
			if k % 5 == 4:
				m.append_array([Vector2(px - 60, 2), Vector2(px - 6, -24)])
			else:
				m.append_array([Vector2(px, -27), Vector2(px + 1.5, 4)])
		_many(m, 5, ["ffd98a", "9fe0f0"][q])
	for r in 2:   # number rails with brass pointers
		var y := 28.0 + r * 28
		_box(-x + 18, y, x * 2 - 36, 23, "4a2210", 4)
		_box(-x + 20, y + 1.5, x * 2 - 40, 19, "f7ecd2", 3)
		for k in 11:
			_text(lerpf(-x + 34, x - 34, k / 10.0), y + 11, str(k * (10 if r == 0 else 1)), 12.5, "5e2a12")
		var px := lerpf(-x + 34, x - 34, [0.4, 0.7][r])
		_shb(px - 11, y - 4, 22, 31, 4, 0.5)
		_ring(px, y + 11, 13, 7, "8a6418")
		_ring(px - 0.5, y + 10, 13, 4.5, "f7d060")
	for q: float in [-1.0, 1.0]:
		_screw(q * (x - 9), -80, 5, "f0c95a")
		_screw(q * (x - 9), 78, 5, "f0c95a")
	_shc(x * 0.52, 12, x * 0.68, 9, 4, 0.8)
	_rod(x * 0.52, 12, x * 0.68, 9, 4.5, "ffffff")

static func _d_cuecase(h: float, _s: int) -> void:
	var x := h + 94.0
	_shb(-x, -92, x * 2, 184, 16, 1.7)
	_box(-x, -92, x * 2, 184, "14141a", 18)
	_box(-x + 2, -91, x * 2 - 4, 176, "3a3644", 16)
	_seg(-x + 14, -84, x - 14, -84, 3, "7a7488")
	_seg(-x, -2, x, -2, 7, "14141a")   # hinge between lid and tray
	var stitch := PackedVector2Array()
	for k in int(x / 9.0):
		stitch.append_array([Vector2(-x + 12 + k * 18, -79), Vector2(-x + 20 + k * 18, -79), Vector2(-x + 12 + k * 18, 77), Vector2(-x + 20 + k * 18, 77)])
	_many(stitch, 2.5, "c9b48a")
	_box(-x + 12, -73, x * 2 - 24, 64, "6e1428", 8)   # quilted lid
	_box(-x + 14, -71, x * 2 - 28, 60, "9c2440", 7)
	var m := PackedVector2Array()
	for k in int((x * 2 - 80) / 28.0):
		var px := -x + 24 + k * 28
		m.append_array([Vector2(px, -68), Vector2(px + 26, -14), Vector2(px + 26, -68), Vector2(px, -14)])
	_many(m, 2, "6e1428")
	_box(-x + 12, 6, x * 2 - 24, 66, "5a0f20", 8)
	_box(-x + 14, 9, x * 2 - 28, 61, "b52c4c", 7)
	for q in 2:
		_cap(-x + 32, 24 + q * 30, x - 36, 24 + q * 30, 12, "7a1830")
	# the butt and the shaft
	_poly(_v([-x + 30, 15, x - 90, 18, x - 90, 30, -x + 30, 33]), "3e160c")
	_poly(_v([-x + 30, 16, x - 90, 19, x - 90, 27, -x + 30, 29]), "8c3a20")
	_poly(_v([-x + 90, 16.5, -x + 210, 17.5, -x + 210, 28.5, -x + 90, 30]), "2b4a8c")
	for k in 4:
		_poly(_v([-x + 214, 19 + k * 2.4, -x + 270 + k % 2 * 24, 22 + k, -x + 214, 21 + k * 2.4]), "f2d79a")
	_box(x - 92, 18, 12, 12, "e6bf5a", 2)
	_poly(_v([-x + 36, 46, x - 50, 49, x - 50, 58, -x + 36, 62]), "9a6a34")
	_poly(_v([-x + 36, 47, x - 50, 50, x - 50, 55, -x + 36, 58]), "f0cf98")
	_box(x - 52, 48.5, 11, 10, "ffffff", 2)
	_box(x - 42, 48.5, 6, 10, "2f86d8", 2)
	_box(-x + 28, 45, 12, 18, "e6bf5a", 2)
	for q: float in [-0.6, 0.6]:   # latches, handle
		_slab(q * x - 14, 76, 28, 15, "e6bf5a", 3, 3)
	_box(-28, 81, 56, 11, "14141a", 5)
	_box(-24, 82, 48, 6, "6a6478", 3)

# ================================================================ table dressing
static func _rnd(g: RandomNumberGenerator, t: Rect2, m := 60.0) -> Vector2:
	return Vector2(g.randf_range(t.position.x + m, t.end.x - m), g.randf_range(t.position.y + m, t.end.y - m))

static func _crumbs(g: RandomNumberGenerator, t: Rect2, groups: int, each: int, spread: float, w: float, cols: Array) -> void:
	for c in cols.size():
		var p := PackedVector2Array()
		for k in groups:
			var o := _rnd(g, t)
			for i in each:
				var q := o + Vector2.from_angle(g.randf() * TAU) * spread * g.randf() * g.randf()
				if t.grow(-10).has_point(q):
					p.append_array([q, q + Vector2.from_angle(g.randf() * TAU) * w * g.randf_range(0.7, 1.5)])
		_many(p, w, cols[c])

static func _cupring(p: Vector2, r: float, c: Color, g: RandomNumberGenerator) -> void:
	var a := g.randf() * TAU
	_arc(p.x, p.y, r, a, a + 5.4, 7, c)
	_arc(p.x + 2, p.y + 1, r - 6, a + 0.7, a + 4.0, 4, Color(c, c.a * 0.7))
	_disc(p.x + cos(a - 0.4) * (r + 22), p.y + sin(a - 0.4) * (r + 22), 7, c)

static func _doily(p: Vector2, r: float, c: Color) -> void:
	_cur = _base * Transform2D(0, p)
	_ci.draw_set_transform_matrix(_cur)
	var e0 := PackedVector2Array()
	for i in 192:
		e0.append(Vector2.from_angle(TAU * i / 192) * r * (0.95 + 0.05 * absf(sin(TAU * i / 16))))
	_poly(e0, Color(c, c.a * 0.55))
	_ring(0, 0, r * 0.86, 5, c)
	_ring(0, 0, r * 0.56, 5, c)
	_ring(0, 0, r * 0.22, 5, c)
	var m := PackedVector2Array()
	for k in 24:
		var d := Vector2.from_angle(k * TAU / 24)
		var e := Vector2.from_angle((k + 0.5) * TAU / 24)
		m.append_array([d * r * 0.56, e * r * 0.86, e * r * 0.86, d.rotated(TAU / 24) * r * 0.56])
		if k % 2 == 0:
			m.append_array([d * r * 0.22, d.rotated(TAU / 24) * r * 0.56, d.rotated(TAU / 24) * r * 0.56, d.rotated(TAU / 12) * r * 0.22])
	_many(m, 4, c)
	_at()

static func _wire(p: PackedVector2Array, w: float, c: Color) -> void:
	_path(Transform2D(0, Vector2(5, 8)) * p, w, Color(0, 0, 0, 0.1))
	_path(p, w, c)
	var d := (p[-1] - p[-2]).normalized()
	var e := p[-1]
	var q := e + d * w * 3.2
	_cap(e.x, e.y, q.x, q.y, w * 1.05, Color(c.darkened(0.15), 1.0) if c.a == 1.0 else c)
	var n := d.orthogonal() * w * 0.5
	_many(PackedVector2Array([q + n + d * w, q + n + d * w * 2.4, q - n + d * w, q - n + d * w * 2.4]), w * 0.35, Color(0.8, 0.8, 0.8, 0.6))

## Flat things only, drawn before the road.
static func decals(ci: CanvasItem, theme: String, table: Rect2, seed: int) -> void:
	_begin(ci, Transform2D())
	var g := RandomNumberGenerator.new()
	g.seed = seed * 7919 + theme.length()
	var t := table
	var s := t.size
	var o := t.position
	match theme:
		"breakfast":
			for q: Array in [[0.2, 0.42, 330], [0.74, 0.62, 360], [0.47, 0.2, 260]]:
				_doily(o + Vector2(q[0], q[1]) * s, q[2], Color(1, 1, 1, 0.55))
			for q: Array in [[0.46, 0.8, -0.05], [0.86, 0.3, 0.06], [0.12, 0.82, 0.04]]:   # woven place mats
				_cur = Transform2D(q[2], o + Vector2(q[0], q[1]) * s)
				ci.draw_set_transform_matrix(_cur)
				_box(-330, -215, 660, 430, "e9a86a70", 22)
				_box(-300, -187, 600, 374, "ffe9c870", 14)
				var m := PackedVector2Array()
				for k in 13:
					m.append_array([Vector2(-288, -168 + k * 28), Vector2(288, -168 + k * 28)])
				_many(m, 5, "e9a86a48")
				_at()
			for k in 6:
				_cupring(_rnd(g, t, 150), g.randf_range(66, 84), Color("8a5a2c50"), g)
			_crumbs(g, t, 26, 16, 170, 7, ["b8783a90", "8a522890", "e0a85c"])
			for k in 5:   # drops of jam and milk
				var p := _rnd(g, t, 120)
				for i in 4:
					_disc(p.x + g.randf_range(-60, 60), p.y + g.randf_range(-60, 60), g.randf_range(6, 16), "c8325070" if k % 2 == 0 else "ffffffb0")
		"workshop":
			_crumbs(g, t, 22, 34, 240, 8, ["f0cf94a0", "e2b878a0", "a8703c80"])   # sawdust
			for k in 7:   # curly shavings
				var p := _rnd(g, t, 120)
				var a := g.randf() * TAU
				_arc(p.x, p.y, 22, a, a + 4.6, 9, "f0d29cb0")
				_arc(p.x + 24, p.y + 14, 15, a + 1, a + 5.4, 8, "dcb476b0")
			for k in 6:   # oil
				var p := _rnd(g, t, 160)
				var r := g.randf_range(50, 105)
				_poly(_blob(p.x, p.y, r, 0.1, 5, k), "2a180c2c")
				_poly(_blob(p.x + 6, p.y + 4, r * 0.68, 0.12, 4, k * 2.0), "2a180c30")
				_disc(p.x + r * 1.25, p.y + r * 0.4, r * 0.13, "2a180c38")
			for k in 2:   # someone rolled a wheel through the oil
				var p := o + Vector2([0.08, 0.6][k], [0.86, 0.06][k]) * s
				var d := Vector2.from_angle([-0.5, 0.42][k])
				var m := PackedVector2Array()
				for i in 60:
					var q := p + d * i * 24.0
					if not t.grow(-20).has_point(q):
						break
					var n := d.orthogonal()
					m.append_array([q - n * 30, q - n * 8 + d * 12, q + n * 30, q + n * 8 + d * 12])
				_many(m, 9, "1d1410" + ["2c", "24"][k])
			var sc := PackedVector2Array()
			for k in 46:
				var p := _rnd(g, t, 200)
				sc.append_array([p, p + Vector2.from_angle(g.randf_range(-0.7, 0.7)) * g.randf_range(40, 190)])
			_many(sc, 3.5, "6b421e60")
			_many(Transform2D(0, Vector2(2, 3)) * sc, 2, "f0c88c60")
			for q: Array in [[0.34, 0.6, "14.7 : 1"], [0.78, 0.8, "24 x 36"], [0.6, 0.12, "4G63"]]:   # carpenter's pencil
				var p: Vector2 = o + Vector2(q[0], q[1]) * s
				_text(p.x, p.y, q[2], 60, "4a4a5870", -0.08)
				_many(PackedVector2Array([p + Vector2(-130, 44), p + Vector2(130, 24), p + Vector2(-130, 30), p + Vector2(-130, 58), p + Vector2(130, 10), p + Vector2(130, 38)]), 4, "4a4a5870")
			for k in 4:
				var p := _rnd(g, t, 160)
				var c := _pk(["36b3a8", "f08a4a", "f4f1e6"], k)
				_poly(_blob(p.x, p.y, 26, 0.2, 7, k), Color(c, 0.5))
				for i in 5:
					_disc(p.x + g.randf_range(-70, 70), p.y + g.randf_range(-60, 60), g.randf_range(4, 9), Color(c, 0.5))
		"christmas":
			var mid := t.get_center()
			for q: Array in [[0.22, 0.55, 380], [0.56, 0.6, 430], [0.8, 0.3, 330]]:
				_doily(o + Vector2(q[0], q[1]) * s, q[2], Color(1, 1, 1, 0.3))
			for k in 9:   # embroidered stars
				var p := _rnd(g, t, 200)
				_poly(_starp(p.x, p.y, 62, 20, 8), "d9b24c55")
				_poly(_starp(p.x, p.y, 34, 13, 8, PI / 8), "8e1f2b88")
			for sx: float in [-1.0, 1.0]:   # embroidered corners
				for sy: float in [-1.0, 1.0]:
					var c := mid + Vector2(sx * (s.x * 0.5 - 190), sy * (s.y * 0.5 - 190))
					for k in 5:
						_poly(_leafp(c.x, c.y, 120, 24, atan2(sy, sx) + (k - 2) * 0.62), "2e8a5c90")
					_disc(c.x, c.y, 22, "c02c3ca0")
			for q in 3:   # needles
				var m := PackedVector2Array()
				for k in 16:
					var c := _rnd(g, t)
					for i in 7:
						var p := c + Vector2.from_angle(g.randf() * TAU) * g.randf() * 150
						m.append_array([p, p + Vector2.from_angle(g.randf() * TAU) * 26])
				_many(m, 4, ["4f9a5cb0", "2c6e42c0", "82b86ab0"][q])
			var sn := PackedVector2Array()
			for k in 90:
				var p := _rnd(g, t)
				sn.append_array([p, p + Vector2(8, 0)])
			_many(sn, 8, "ffffff50")
			for k in 14:   # confetti stars
				var p := _rnd(g, t)
				_poly(_starp(p.x, p.y, 15, 6, 5, k), "f0cf72b0")
			for k in 4:   # wax
				var p := _rnd(g, t, 150)
				_poly(_blob(p.x, p.y, 26, 0.14, 5, k), "f4e6cc60")
				_disc(p.x + 40, p.y + 12, 9, "f4e6cc60")
			for k in 3:
				_cupring(_rnd(g, t, 150), 72, Color("8e1f4a70"), g)
		"desk":
			var e := PackedVector2Array()
			for i in 40:
				var u := i / 39.0
				e.append(o + Vector2(s.x * u, s.y * 0.03 + sin(u * 9.0) * 26 + 22))
			_wire(e, 13, Color("3a3f4c"))
			_wire(_curve([o.x + s.x * 0.27, o.y - 4, o.x + s.x * 0.29, o.y + s.y * 0.22, o.x + s.x * 0.2, o.y + s.y * 0.34, o.x + s.x * 0.3, o.y + s.y * 0.46, o.x + s.x * 0.26, o.y + s.y * 0.6], 14), 11, Color("dfeeee90"))
			_wire(_curve([o.x + s.x + 4, o.y + s.y * 0.58, o.x + s.x * 0.86, o.y + s.y * 0.54, o.x + s.x * 0.8, o.y + s.y * 0.66, o.x + s.x * 0.66, o.y + s.y * 0.58, o.x + s.x * 0.56, o.y + s.y * 0.64], 14), 11, Color("e8a07890"))
			_wire(_curve([o.x + s.x * 0.62, o.y + s.y + 4, o.x + s.x * 0.6, o.y + s.y * 0.86, o.x + s.x * 0.44, o.y + s.y * 0.8, o.x + s.x * 0.4, o.y + s.y * 0.7], 14), 9, Color("a894d890"))
			for k in 6:
				_cupring(_rnd(g, t, 170), g.randf_range(66, 86), Color("3a241870"), g)
			_crumbs(g, t, 14, 18, 150, 7, ["f0c88890", "1f3e4490"])
			for k in 5:   # doodles on the mat
				var p := _rnd(g, t, 330)
				var c := "ffffff50"
				match k:
					0:
						_text(p.x, p.y, "while (true) { race(); }", 54, c, -0.05)
					1:
						_text(p.x, p.y, "TODO: sleep", 54, c, 0.06)
					2:   # flow chart
						ci.draw_rect(Rect2(p - Vector2(170, 40), Vector2(130, 80)), Color(c), false, 5)
						ci.draw_rect(Rect2(p + Vector2(50, -40), Vector2(130, 80)), Color(c), false, 5)
						_many(PackedVector2Array([p + Vector2(-40, 0), p + Vector2(48, 0), p + Vector2(30, -14), p + Vector2(48, 0), p + Vector2(30, 14), p + Vector2(48, 0)]), 5, c)
					3:
						_text(p.x, p.y, "0x5669 != 5669", 50, c, 0.04)
					_:
						for i in 3:
							_ring(p.x + i * 62, p.y, 26, 5, c)
			var sv := PackedVector2Array()   # worn patches and scratches
			for k in 30:
				var p := _rnd(g, t, 160)
				sv.append_array([p, p + Vector2.from_angle(g.randf() * TAU) * g.randf_range(30, 110)])
			_many(sv, 3, "ffffff30")
		"garden":
			for k in 9:   # clover and worn grass
				var p := _rnd(g, t, 200)
				var r := g.randf_range(110, 210)
				_poly(_blob(p.x, p.y, r, 0.08, 6, k), "4d843340" if k % 3 != 0 else "c8b06a48")
				for i in 9 if k % 3 != 0 else 0:
					var q := p + Vector2.from_angle(g.randf() * TAU) * r * 0.8 * g.randf()
					for l in 3:
						var d := Vector2.from_angle(l * TAU / 3 + i) * 10
						_disc(q.x + d.x, q.y + d.y, 9, "3f8a3aa0")
			for w in 3:   # tiny flat flowers
				var m := PackedVector2Array()
				for k in 60:
					var p := _rnd(g, t)
					m.append_array([p - Vector2(6, 0), p + Vector2(6, 0), p - Vector2(0, 6), p + Vector2(0, 6)])
				_many(m, 7, ["ffffffa0", "ffe06aa0", "c9a0f0a0"][w])
			for k in 14:   # clippings and petals
				var p := _rnd(g, t)
				for i in 4:
					_poly(_leafp(p.x + g.randf_range(-70, 70), p.y + g.randf_range(-70, 70), 26, 6, g.randf() * TAU), ["b8d878a0", "e8b04a90", "ffc2d8a0"][k % 3])
			for k in 3:   # line of ants
				var p := _rnd(g, t, 500)
				var d := Vector2.from_angle(g.randf() * TAU)
				var m := PackedVector2Array()
				for i in 14:
					var q := p + d * i * 34 + d.orthogonal() * sin(i * 0.8) * 26
					m.append_array([q, q + d * 13])
				_many(m, 8, "2a1a14b0")
			for k in 4:   # paw prints
				var p := _rnd(g, t, 400)
				var a := g.randf() * TAU
				for i in 5:
					_cur = Transform2D(a, p + Vector2.from_angle(a) * i * 92 + Vector2.from_angle(a + PI / 2) * (22 if i % 2 == 0 else -22))
					ci.draw_set_transform_matrix(_cur)
					_oval(0, 0, 13, 16, "3c6a2870")
					for j in 3:
						_disc(19, (j - 1) * 14, 6, "3c6a2870")
				_at()
			for k in 3:   # wet patches
				var p := _rnd(g, t, 200)
				_poly(_blob(p.x, p.y, g.randf_range(60, 90), 0.12, 5, k), "3f7a5a50")
		"darkroom":
			for k in 8:   # splashes that dried on the bench
				var p := _rnd(g, t, 150)
				var r := g.randf_range(44, 90)
				_poly(_blob(p.x, p.y, r, 0.12, 5, k), "ff9a7016")
				_path(_blob(p.x, p.y, r, 0.12, 5, k), 4, "ffb08c30")
				for i in 5:
					var d := Vector2.from_angle(g.randf() * TAU) * r * g.randf_range(1.2, 1.9)
					_disc(p.x + d.x, p.y + d.y, g.randf_range(5, 11), "ffb08c30")
			for k in 4:
				_cupring(_rnd(g, t, 170), g.randf_range(84, 110), Color("ffb08c34"), g)
			for q: Array in [[0.26, 0.5, 0.1], [0.62, 0.62, -0.12], [0.8, 0.36, 0.2]]:   # blotting paper
				_cur = Transform2D(q[2], o + Vector2(q[0], q[1]) * s)
				ci.draw_set_transform_matrix(_cur)
				_box(-270, -190, 540, 380, "f0b89020", 6)
				_poly(_blob(-60, 30, 96, 0.1, 5, q[0] * 9), "4a0f0a38")
				_poly(_blob(120, -60, 58, 0.1, 4, q[0] * 5), "4a0f0a38")
				_at()
			for k in 4:   # test-strip notes in grease pencil
				var p := _rnd(g, t, 260)
				_text(p.x, p.y, ["f/8  12s", "4  8  16  32", "D-76 1+1", "GR 2 1/2"][k], 56, "ffc8a850", g.randf_range(-0.15, 0.15))
				_seg(p.x - 110, p.y + 40, p.x + 110, p.y + 34, 5, "ffc8a840")
			var m := PackedVector2Array()
			for k in 60:   # dust and lint
				var p := _rnd(g, t)
				m.append_array([p, p + Vector2.from_angle(g.randf() * TAU) * g.randf_range(6, 20)])
			_many(m, 4, "ffc8a844")
			_wire(_curve([o.x - 4, o.y + s.y * 0.16, o.x + s.x * 0.12, o.y + s.y * 0.2, o.x + s.x * 0.18, o.y + s.y * 0.42, o.x + s.x * 0.34, o.y + s.y * 0.36, o.x + s.x * 0.42, o.y + s.y * 0.52], 14), 12, Color("330e0b"))
			_wire(_curve([o.x + s.x * 0.7, o.y + s.y + 4, o.x + s.x * 0.68, o.y + s.y * 0.8, o.x + s.x * 0.54, o.y + s.y * 0.7, o.x + s.x * 0.56, o.y + s.y * 0.52], 14), 12, Color("330e0b"))
		"kids":
			var inks := ["ff6a4a90", "8a5ad0a0", "2aa39aa0", "e8589aa0", "f0963ca0"]
			for k in 11:   # chalk and crayon drawings
				var p := _rnd(g, t, 300)
				_cur = Transform2D(g.randf_range(-0.3, 0.3), Vector2.ONE * 1.5, 0.0, p)
				ci.draw_set_transform_matrix(_cur)
				var c: String = inks[k % 5]
				match k % 6:
					0:   # sun
						_ring(0, 0, 42, 7, "f0963cb0")
						var m := PackedVector2Array()
						for i in 10:
							m.append_array([Vector2.from_angle(i * TAU / 10) * 56, Vector2.from_angle(i * TAU / 10 + 0.06) * 82])
						_many(m, 7, "f0963cb0")
						_arc(0, 2, 22, 0.4, 2.7, 5, "f0963cb0")
						_many(_v([-14, -16, -14, -8, 14, -16, 14, -8]), 6, "f0963cb0")
					1:   # house
						_path(_v([-50, 60, -52, -10, 50, -12, 52, 60, -50, 60]), 7, c)
						_path(_v([-64, -8, 0, -66, 64, -10]), 7, c)
						_path(_v([-12, 60, -11, 22, 14, 22, 14, 60]), 6, c)
						_path(_v([22, 2, 40, 2, 40, 20, 22, 20, 22, 2]), 5, c)
					2:   # family
						for i in 3:
							var y := [0, 8, 26][i] as int
							var px := -60 + i * 56
							_ring(px, y - 40, 15, 6, c)
							_many(PackedVector2Array([Vector2(px, y - 24), Vector2(px, 32), Vector2(px, 32), Vector2(px - 15, 64), Vector2(px, 32), Vector2(px + 15, 64), Vector2(px - 24, y - 4), Vector2(px + 24, y - 6)]), 6, c)
					3:   # flower
						for i in 6:
							var d := Vector2.from_angle(i * TAU / 6) * 28
							_ring(d.x, d.y - 30, 15, 6, c)
						_ring(0, -30, 11, 6, "f0963cb0")
						_path(_curve([0, 10, -5, 40, 4, 80]), 7, "3f9a5ab0")
					4:   # scribble
						var m := PackedVector2Array()
						for i in 54:
							m.append(Vector2(-90 + i * 3.4 + cos(i * 0.62) * 24, sin(i * 0.62) * 34))
						_path(m, 7, c)
					_:   # hopscotch / noughts and crosses
						_many(_v([-20, -62, -20, 62, 22, -62, 22, 62, -62, -20, 62, -20, -62, 22, 62, 22]), 7, c)
						_ring(0, 1, 13, 6, "e8589aa0")
						_many(_v([-54, -54, -30, -30, -30, -54, -54, -30, 32, 32, 56, 56, 56, 32, 32, 56]), 6, "8a5ad0a0")
				_at()
			_crumbs(g, t, 16, 14, 150, 9, ["c98a50a0", "ffffffa0", "e8589a80"])
			for k in 12:   # stickers: stars and hearts
				var p := _rnd(g, t, 100)
				_poly(_starp(p.x, p.y, 26, 12, 5, k), "ffffff90")
				_poly(_starp(p.x, p.y, 20, 9, 5, k), inks[k % 5])
		"bath":
			for k in 9:   # wet patches on the tiles
				var p := _rnd(g, t, 200)
				var r := g.randf_range(50, 105)
				_poly(_blob(p.x, p.y, r, 0.12, 5, k), "5fb4d260")
				_poly(_blob(p.x - 4, p.y - 5, r * 0.82, 0.12, 5, k), "a5dff060")
				_arc(p.x, p.y, r * 0.62, 3.4, 4.5, 7, "ffffffb0")
			for q: Array in [[0.33, 0.93, -0.5, 7], [0.96, 0.62, 2.0, 5]]:   # somebody got out with wet feet
				var a: float = q[2]
				for i in int(q[3]):
					var side := 34.0 if i % 2 == 0 else -34.0
					_cur = Transform2D(a, o + Vector2(q[0], q[1]) * s + Vector2.from_angle(a) * i * 150 + Vector2.from_angle(a + PI / 2) * side)
					ci.draw_set_transform_matrix(_cur)
					_oval(-34, 0, 24, 21, "3f9cc068")
					_oval(24, 0, 31, 28, "3f9cc068")
					for j in 5:
						_disc(66 - absf(j - 1.5) * 4, (j - 2) * 13 * signf(side), 9 - (j if side > 0 else 4 - j) * 0.9, "3f9cc068")
				_at()
			for k in 70:   # splashes
				var p := _rnd(g, t)
				var r := g.randf_range(5, 11)
				_disc(p.x, p.y, r, "4fa8c878")
				_disc(p.x - r * 0.25, p.y - r * 0.3, r * 0.35, "ffffffc0")
			for k in 9:   # lost foam
				var p := _rnd(g, t, 130)
				_bubbles(p.x, p.y, g.randf_range(24, 44), 7, k)
			for k in 12:   # soap bubbles
				var p := _rnd(g, t, 90)
				var r := g.randf_range(14, 34)
				_disc(p.x, p.y, r, "ffffff38")
				_ring(p.x, p.y, r, 3.5, ["ffb3d8c0", "a5e0ffc0", "d3c0ffc0"][k % 3])
				_disc(p.x - r * 0.35, p.y - r * 0.4, r * 0.17, "ffffffe0")
			for k in 3:   # toothpaste squeezed on the floor
				var p := _rnd(g, t, 300)
				var c := _curve([p.x - 90, p.y, p.x - 40, p.y - 36, p.x + 6, p.y + 22, p.x + 56, p.y - 22, p.x + 96, p.y + 10], 8)
				_path(Transform2D(0, Vector2(3, 5)) * c, 24, "2f7f9040")
				_path(c, 23, "f8ffff")
				_path(c, 7, "f0587c")
		"pool":
			var line := "eafff080"
			var bx := o.x + s.x * 0.25   # baulk line and the D
			_seg(bx, o.y + 44, bx, o.y + s.y - 44, 7, line)
			ci.draw_arc(Vector2(bx, o.y + s.y * 0.5), 440, PI * 0.5, PI * 1.5, 60, Color(line), 7)
			for q: Array in [[0.25, 0.5], [0.5, 0.5], [0.75, 0.5], [0.25, 0.343], [0.25, 0.657]]:
				_disc(o.x + s.x * q[0], o.y + s.y * q[1], 15, "10402680")
				_disc(o.x + s.x * q[0], o.y + s.y * q[1], 10, "f4fff8c0")
			for k in 9:   # chalk smudges
				var p := _rnd(g, t, 200)
				var c := _pk(["8fc4f060", "8fc4f060", "f0a0c050"], k)
				_poly(_blob(p.x, p.y, g.randf_range(30, 64), 0.16, 5, k), c)
				for i in 7:
					_disc(p.x + g.randf_range(-90, 90), p.y + g.randf_range(-70, 70), g.randf_range(4, 10), c)
			var tr := PackedVector2Array()   # how the last shots ran: off the cushions
			for k in 4:
				var p := _rnd(g, t, 400)
				var d := Vector2.from_angle(g.randf_range(0.3, 1.2) + k * PI / 2)
				for i in 90:
					var q := p + d * 26
					if q.x < o.x + 70 or q.x > o.x + s.x - 70: d.x = -d.x
					if q.y < o.y + 70 or q.y > o.y + s.y - 70: d.y = -d.y
					q = p + d * 26
					if i % 2 == 0: tr.append_array([p, q])
					p = q
			_many(tr, 6, "d8ffe838")
			for k in 7:   # where the cue ball jumped: little half moons
				var p := _rnd(g, t, 200)
				_arc(p.x, p.y, 20, k, k + 2.2, 6, "17553260")
			for k in 2:
				_cupring(_rnd(g, t, 260), 92, Color("17553290"), g)
			_crumbs(g, t, 9, 12, 120, 8, ["f2cf9290", "c98a4a90"])
			for q: Array in [[0.64, 0.955, "8 BALL: LEFT SIDE!", -0.02], [0.13, 0.9, "NO DANCING", 0.05]]:
				_text(o.x + s.x * q[0], o.y + s.y * q[1], q[2], 60, "ffffff48", q[3])
	ci.draw_set_transform(Vector2.ZERO)
	_ci = null

## Foam puzzle mat on a wooden floor.
static func kids_table(ci: CanvasItem, table: Rect2) -> void:
	_begin(ci, Transform2D())
	var s := table.size
	var o := table.position
	_box(o.x - 26, o.y - 26, s.x + 52, s.y + 52, "7d5631", 26)
	_box(o.x - 16, o.y - 16, s.x + 32, s.y + 32, "d9ab74", 18)
	var pl := PackedVector2Array()
	for y in range(0, int(s.y), 140):
		pl.append_array([o + Vector2(0, y), o + Vector2(s.x, y)])
		for x in range((y / 140 * 370) % 900, int(s.x), 900):
			pl.append_array([o + Vector2(x, y), o + Vector2(x, minf(y + 140, s.y))])
	_many(pl, 5, "b98a55")
	var m := 70.0
	var nx := roundi((s.x - m * 2) / 420.0)
	var ny := roundi((s.y - m * 2) / 420.0)
	var w := (s.x - m * 2) / nx
	var h := (s.y - m * 2) / ny
	var cols := [Color("a9dccb"), Color("fbe0a2"), Color("f8c1b0"), Color("c3cdf4")]
	_box(o.x + m + 4, o.y + m + 12, s.x - m * 2 + 8, s.y - m * 2 + 8, Color(0.2, 0.1, 0, 0.3), 20)
	for j in ny:
		for i in nx:
			var c: Color = cols[(i + j * 2) % 4]
			ci.draw_rect(Rect2(o.x + m + i * w, o.y + m + j * h, w, h), c)
	var seam := PackedVector2Array()
	for j in ny:
		for i in nx:
			var p := o + Vector2(m + i * w, m + j * h)
			var c: Color = cols[(i + j * 2) % 4]
			var out := 1.0 if (i + j) % 2 == 0 else -1.0
			for k in 2:   # interlocking knobs into the right and lower neighbour
				if i < nx - 1:
					var q := p + Vector2(w + out * 14, h * (0.3 + 0.4 * k))
					_disc(q.x, q.y, 37, Color(0.35, 0.25, 0.4, 0.2))
					_disc(q.x, q.y, 34, c if out > 0 else cols[(i + 1 + j * 2) % 4])
				if j < ny - 1:
					var q := p + Vector2(w * (0.3 + 0.4 * k), h + out * 14)
					_disc(q.x, q.y, 37, Color(0.35, 0.25, 0.4, 0.2))
					_disc(q.x, q.y, 34, c if out > 0 else cols[(i + (j + 1) * 2) % 4])
			if i < nx - 1:
				seam.append_array([p + Vector2(w, 0), p + Vector2(w, h * 0.3 - 32), p + Vector2(w, h * 0.3 + 32), p + Vector2(w, h * 0.7 - 32), p + Vector2(w, h * 0.7 + 32), p + Vector2(w, h)])
			if j < ny - 1:
				seam.append_array([p + Vector2(0, h), p + Vector2(w * 0.3 - 32, h), p + Vector2(w * 0.3 + 32, h), p + Vector2(w * 0.7 - 32, h), p + Vector2(w * 0.7 + 32, h), p + Vector2(w, h)])
			var ce := p + Vector2(w, h) * 0.5
			var sign := c.darkened(0.13)
			match (i * 3 + j * 4) % 5:
				0, 3:
					_text(ce.x, ce.y, "ABCDEFGHIJKLMNOPRSTUWZ"[(i + j * nx) % 22], 210, sign)
				1:
					_text(ce.x, ce.y, str((i + j * 4) % 10), 210, sign)
				2:
					_poly(_starp(ce.x, ce.y, 104, 50, 5, -PI / 2), sign)
				_:
					_poly(_smooth([ce.x, ce.y + 88, ce.x - 92, ce.y - 6, ce.x - 74, ce.y - 72, ce.x - 28, ce.y - 76, ce.x, ce.y - 40, ce.x + 28, ce.y - 76, ce.x + 74, ce.y - 72, ce.x + 92, ce.y - 6]), sign)
	_many(seam, 4, Color(0.35, 0.25, 0.4, 0.22))
	ci.draw_set_transform(Vector2.ZERO)
	_ci = null

const TUB = Rect2(2345, 70, 2030, 1420)
## Tiled floor with a bath mat (lower left) and the top of a full bath tub (upper right).
static func bath_table(ci: CanvasItem, table: Rect2) -> void:
	_begin(ci, Transform2D())
	var s := table.size
	var o := table.position
	_box(o.x - 26, o.y - 26, s.x + 52, s.y + 52, "6f9aa6", 26)
	_box(o.x - 14, o.y - 14, s.x + 28, s.y + 28, "eef7f8", 18)
	var nx := roundi(s.x / 200.0)
	var ny := roundi(s.y / 200.0)
	var w := s.x / nx
	var h := s.y / ny
	ci.draw_rect(table, Color("8fbac2"))
	var shine := PackedVector2Array()
	for j in ny:
		for i in nx:
			var p := o + Vector2(i * w, j * h)
			var c := Color("c4e4e6") if (i + j) % 2 == 0 else Color("b3dade")
			ci.draw_rect(Rect2(p + Vector2(5, 5), Vector2(w - 10, h - 10)), c.darkened(0.012 * ((i * 7 + j * 5) % 4)))
			shine.append_array([p + Vector2(12, 11), p + Vector2(w - 14, 11), p + Vector2(11, 12), p + Vector2(11, h - 14)])
			if (i + 2 * j) % 5 == 0:   # painted tile
				var m := p + Vector2(w, h) * 0.5
				for k in 4:
					_poly(_leafp(m.x, m.y, 70, 17, k * PI / 2 + PI / 4), "7fbfca")
					_poly(_leafp(m.x, m.y, 46, 9, k * PI / 2), "eaf7f7")
				_disc(m.x, m.y, 13, "ffd98a")
	_many(shine, 6, "ffffff80")
	# bath mat: thick, striped, with tassels
	var mat := Rect2(o + Vector2(90, 1490), Vector2(1500, 1210))
	var ts := PackedVector2Array()
	for k in 42:
		var y := mat.position.y + 24 + k * (mat.size.y - 48) / 41.0
		ts.append_array([Vector2(mat.position.x - 34, y), Vector2(mat.position.x + 6, y), Vector2(mat.end.x - 6, y), Vector2(mat.end.x + 34, y)])
	_many(Transform2D(0, Vector2(6, 9)) * ts, 13, Color(0, 0.1, 0.15, 0.18))
	_many(ts, 12, "fff2ea")
	_box(mat.position.x + 10, mat.position.y + 16, mat.size.x, mat.size.y, Color(0, 0.1, 0.15, 0.22), 40)
	_box(mat.position.x, mat.position.y, mat.size.x, mat.size.y, "d9738a", 40)
	_box(mat.position.x + 10, mat.position.y + 8, mat.size.x - 20, mat.size.y - 22, "f7a3b4", 34)
	for k in 5:
		_box(mat.position.x + 10, mat.position.y + 90 + k * 232, mat.size.x - 20, 96, "ffd3d8" if k % 2 == 0 else "fbeadd", 0)
	var g := RandomNumberGenerator.new()
	g.seed = 5
	for q in 2:
		var fl := PackedVector2Array()
		for k in 700:
			var p := mat.position + Vector2(g.randf_range(24, mat.size.x - 34), g.randf_range(20, mat.size.y - 30))
			fl.append_array([p, p + Vector2(g.randf_range(-7, 7), 12)])
		_many(fl, 5, "ffffff60" if q == 0 else "c8607840")
	# tub: wide enamel rim, water and foam
	var t := Rect2(o + TUB.position, TUB.size)
	for k in 3:
		_box(t.position.x + 6 + k * 8, t.position.y + 14 + k * 12, t.size.x, t.size.y, Color(0, 0.12, 0.18, 0.12), 400)
	_box(t.position.x, t.position.y, t.size.x, t.size.y, "a3bcc8", 400)
	_box(t.position.x + 6, t.position.y + 4, t.size.x - 12, t.size.y - 20, "f3f8fa", 392)
	ci.draw_arc(t.position + Vector2(400, 400), 372, PI * 1.02, PI * 1.48, 30, Color.WHITE, 16)
	var b := t.grow(-346)
	_box(b.position.x - 18, b.position.y - 18, b.size.x + 36, b.size.y + 36, "d5e2e8", 210)
	_box(b.position.x, b.position.y, b.size.x, b.size.y, "8fb4c4", 195)
	_box(b.position.x + 12, b.position.y + 22, b.size.x - 24, b.size.y - 34, "58b9de", 180)
	_box(b.position.x + 60, b.position.y + 76, b.size.x - 120, b.size.y - 140, "74cbea", 140)
	var hole := b.position + Vector2(b.size.x - 190, b.size.y * 0.5)
	_disc(hole.x, hole.y, 46, "4a9fc4")
	_disc(hole.x, hole.y, 34, "2f7fa6")
	var wave := PackedVector2Array()
	for k in 70:
		var p := b.position + Vector2(g.randf_range(120, b.size.x - 170), g.randf_range(70, b.size.y - 60))
		wave.append_array([p, p + Vector2(20, -9), p + Vector2(20, -9), p + Vector2(42, 0)])
	_many(wave, 6, "ffffff70")
	for k in 26:   # foam drifts along the edge
		var a := g.randf() * TAU
		var p := b.get_center() + Vector2(clampf(cos(a) * 1.5, -1, 1) * (b.size.x * 0.5 - 60), clampf(sin(a) * 1.5, -1, 1) * (b.size.y * 0.5 - 56))
		if absf(p.x - b.get_center().x) > b.size.x * 0.5 - 130 and absf(p.y - b.get_center().y) > b.size.y * 0.5 - 130:
			p = p.lerp(b.get_center(), 0.16)
		_bubbles(p.x, p.y, g.randf_range(40, 74), 9, a)
	ci.draw_set_transform(Vector2.ZERO)
	_ci = null

const POCKETS = [Vector2(20, 20), Vector2(2200, -8), Vector2(4380, 20), Vector2(20, 2780), Vector2(2200, 2808), Vector2(4380, 2780)]
const POCKET_R = 108.0
## Green cloth, rubber cushions, a wooden frame with inlaid diamonds and six pockets.
static func pool_table(ci: CanvasItem, table: Rect2) -> void:
	_begin(ci, Transform2D())
	var s := table.size
	var o := table.position
	_box(o.x - 150, o.y - 150, s.x + 300, s.y + 300, "35170a", 120)
	_box(o.x - 144, o.y - 146, s.x + 288, s.y + 284, "8a4722", 114)
	_box(o.x - 132, o.y - 134, s.x + 264, s.y + 262, "a5582c", 104)
	var g := RandomNumberGenerator.new()
	g.seed = 9
	var grain := PackedVector2Array()
	for k in 90:
		var a := g.randf_range(-60, s.x - 500)
		var b := g.randf_range(-60, s.y - 420)
		var d := g.randf_range(-124, -34)
		var e := g.randf_range(34, 120)
		grain.append_array([o + Vector2(a, d), o + Vector2(a + g.randf_range(160, 520), d + 3), o + Vector2(a, s.y + e), o + Vector2(a + g.randf_range(160, 520), s.y + e + 3)])
		grain.append_array([o + Vector2(d, b), o + Vector2(d + 3, b + g.randf_range(160, 420)), o + Vector2(s.x + e, b), o + Vector2(s.x + e + 3, b + g.randf_range(160, 420))])
	_many(grain, 5, "6e341650")
	for k in range(1, 8):   # diamonds
		if k != 4:
			for y: float in [-84.0, s.y + 84.0]:
				_poly(PackedVector2Array([o + Vector2(k * s.x / 8 - 24, y), o + Vector2(k * s.x / 8, y - 13), o + Vector2(k * s.x / 8 + 24, y), o + Vector2(k * s.x / 8, y + 13)]), "fff3d6")
		if k < 4:
			for x: float in [-84.0, s.x + 84.0]:
				_poly(PackedVector2Array([o + Vector2(x - 13, k * s.y / 4), o + Vector2(x, k * s.y / 4 - 24), o + Vector2(x + 13, k * s.y / 4), o + Vector2(x, k * s.y / 4 + 24)]), "fff3d6")
	_box(o.x - 34, o.y - 34, s.x + 68, s.y + 68, "3e1c0c", 10)
	ci.draw_rect(table.grow(26), Color("1f7a48"))   # cushion tops
	var c := 34.0
	ci.draw_rect(table.grow(-c), Color("2f9a5e"))
	for k in 6:   # the lamp above the middle
		_oval(o.x + s.x * 0.5, o.y + s.y * 0.5, s.x * (0.5 - k * 0.06), s.y * (0.5 - k * 0.06), "7fe0a010")
	var inner := table.grow(-c)
	ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 26)), Color(0, 0.1, 0.05, 0.32))
	ci.draw_rect(Rect2(inner.position + Vector2(0, 26), Vector2(18, inner.size.y - 26)), Color(0, 0.1, 0.05, 0.28))
	ci.draw_rect(inner, Color("5fc48a"), false, 5)
	var nap := PackedVector2Array()
	for k in 900:
		var p := inner.position + Vector2(g.randf() * (inner.size.x - 40), g.randf() * (inner.size.y - 10))
		nap.append_array([p, p + Vector2(g.randf_range(12, 36), 2)])
	_many(nap, 4, "1d6f4238")
	for q: Vector2 in POCKETS:
		var p := o + q
		var mid := q.x > 1000 and q.x < 3400
		if not mid:   # brass corner
			var d := (table.get_center() - p).normalized()
			_disc(p.x - d.x * 14, p.y - d.y * 14, POCKET_R + 36, "8a6418")
			_disc(p.x - d.x * 16, p.y - d.y * 17, POCKET_R + 31, "e6bf5a")
		_disc(p.x, p.y, POCKET_R + 17, "2a1208")
		_disc(p.x - 1, p.y - 2, POCKET_R + 13, "5e4030")
		var st := PackedVector2Array()
		for k in 30:
			var d := Vector2.from_angle(k * TAU / 30)
			st.append_array([p + d * (POCKET_R + 4), p + d * (POCKET_R + 10)])
		_many(st, 3, "d2a56a")
		_disc(p.x, p.y, POCKET_R, "0c0a0e")
		_disc(p.x + 8, p.y + 14, POCKET_R - 18, "1c181f")
		var net := PackedVector2Array()
		for k in 9:
			var h := -72.0 + k * 18
			var w := sqrt(maxf(0.0, 78.0 * 78.0 - h * h))
			net.append_array([p + Vector2(8 + h, 14 - w), p + Vector2(8 + h, 14 + w), p + Vector2(8 - w, 14 + h), p + Vector2(8 + w, 14 + h)])
		_many(net, 3, "3a333e")
	ci.draw_set_transform(Vector2.ZERO)
	_ci = null
