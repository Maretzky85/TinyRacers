extends RefCounted
## Toy souvenir landmarks for the real-road maps. All shapes are in units of r
## (x right, y down, base near y = 0.7) and queued, so that one bold outline can
## be laid under the whole model before the parts are painted on top.

const INK := Color("3a2723")
const GOLD := Color("f2b632")
const CREAM := Color("f6e6c4")
const SAND := Color("e6c88f")
const BRICK := Color("c65a41")
const TILE := Color("b8452f")
const COPPER := Color("6fae93")
const SLATE := Color("5f6b78")
const STONE := Color("cfc3ae")
const GLASS := Color("4b4a5c")
const GRASS := Color("93b866")
const FIR := Color("3f7a4b")
const WHITE := Color("fffaf0")
const RED := Color("d8372f")

static var _c: CanvasItem
static var _r := 100.0
static var _q: Array = []
static var _g := RandomNumberGenerator.new()

static func draw(ci: CanvasItem, kind: String, pos: Vector2, r: float, seed: int) -> void:
	_c = ci
	_r = r
	_q.clear()
	_g.seed = hash(kind) + seed * 7919
	ci.draw_set_transform(pos)
	match kind:
		"palace_culture": _palace_culture()
		"royal_castle": _royal_castle()
		"mermaid": _mermaid()
		"national_stadium": _national_stadium()
		"wawel": _wawel()
		"dragon": _dragon()
		"cloth_hall": _cloth_hall()
		"st_mary": _st_mary()
		"barbican": _barbican()
		"poznan_town_hall": _poznan_town_hall()
		"goats": _goats()
		"imperial_castle": _imperial_castle()
		"church": _church()
		"castle": _castle()
		"palace": _palace()
		"museum": _museum()
		"theatre": _theatre()
		"station": _station()
		"stadium": _stadium()
		"synagogue": _synagogue()
		"university": _university()
		"mall": _mall()
		"zoo": _zoo()
		"fountain": _fountain()
		"tower": _tower()
		"grandstand": _grandstand()
		"pit_building": _pit_building()
		"paddock": _paddock()
		"forest": _forest()
		"start_gantry": _start_gantry()
		"ferris_wheel": _ferris_wheel()
		_: _monument()
	_flush()
	ci.draw_set_transform(Vector2.ZERO)
	_c = null

# ---------------------------------------------------------------- queue
static func _flush() -> void:
	for o: Array in _q:
		if o[3]:
			# grown with round corners: a thick polyline would spike at sharp tips
			var src: PackedVector2Array = o[1].duplicate()
			if Geometry2D.is_polygon_clockwise(src):
				src.reverse()
			for ol: PackedVector2Array in Geometry2D.offset_polygon(src, _r * 0.042, Geometry2D.JOIN_ROUND):
				if Geometry2D.is_polygon_clockwise(ol):
					continue   # hole
				_fill(ol, INK)
				ol.append(ol[0])
				_c.draw_polyline(ol, INK, 1.5, true)
	for o: Array in _q:
		if o[0] == 0:
			_fill(o[1], o[2])
			if o[4] > 0.0:
				var ol: PackedVector2Array = o[1].duplicate()
				ol.append(ol[0])
				_c.draw_polyline(ol, INK, _r * o[4], true)
		elif o[0] == 1:
			_c.draw_polyline(o[1], o[2], _r * o[4], true)
		else:
			_c.draw_multiline(o[1], o[2], _r * o[4], true)
	_q.clear()

## At some sizes a fine outline is too degenerate to triangulate: thin it out then.
static func _fill(p: PackedVector2Array, c: Color) -> void:
	if Geometry2D.triangulate_polygon(p).is_empty():
		var q := PackedVector2Array()
		for v in p:
			if q.is_empty() or q[-1].distance_to(v) > _r * 0.02:
				q.append(v)
		if Geometry2D.triangulate_polygon(q).is_empty():
			return
		p = q
	_c.draw_colored_polygon(p, c)

static func _vec(a: Array) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in range(0, a.size(), 2):
		p.append(Vector2(a[i], a[i + 1]) * _r)
	return p

## Filled polygon; m = part of the silhouette, w = inner outline width (0 = none).
static func _p(a: Array, c: Color, m := true, w := 0.022) -> void:
	_q.append([0, _vec(a), c, m, w])

static func _l(a: Array, c: Color, w: float) -> void:
	_q.append([1, _vec(a), c, false, w])

static func _ml(a: Array, c: Color, w: float) -> void:
	_q.append([2, _vec(a), c, false, w])

static func _ell(x: float, y: float, rx: float, ry: float, c: Color, m := true, w := 0.022, n := 28) -> void:
	var a := []
	for i in n:
		a.append_array([x + cos(TAU * i / n) * rx, y + sin(TAU * i / n) * ry])
	_p(a, c, m, w)

static func _dot(x: float, y: float, r: float, c: Color, m := false, w := 0.018) -> void:
	_ell(x, y, r, r, c, m, w, 16)

static func _box(x0: float, y0: float, x1: float, y1: float, c: Color, m := true, w := 0.022) -> void:
	_p([x0, y0, x1, y0, x1, y1, x0, y1], c, m, w)

# ---------------------------------------------------------------- building parts
## Box seen from the front-left: front face, darker right side, lit top.
static func _block(x0: float, y0: float, x1: float, y1: float, d: float, c: Color) -> void:
	var u := d * 0.5
	_p([x1, y0, x1 + d, y0 - u, x1 + d, y1 - u, x1, y1], c.darkened(0.24))
	_p([x0, y0, x0 + d, y0 - u, x1 + d, y0 - u, x1, y0], c.lightened(0.3))
	_box(x0, y0, x1, y1, c)

static func _pyr(x0: float, x1: float, y: float, d: float, h: float, c: Color) -> void:
	var ax := (x0 + x1 + d) * 0.5
	var ay := y - d * 0.25 - h
	_p([x1, y, x1 + d, y - d * 0.5, ax, ay], c.darkened(0.25))
	_p([x0, y, x1, y, ax, ay], c)

static func _roof(x0: float, x1: float, y: float, d: float, h: float, c: Color, inset := 0.08) -> void:
	var ay := y - d * 0.25 - h
	_p([x1, y, x1 + d, y - d * 0.5, x1 + d * 0.5 - inset, ay], c.darkened(0.25))
	_p([x0, y, x1, y, x1 + d * 0.5 - inset, ay, x0 + d * 0.5 + inset, ay], c)

## Symmetric turned shape. prof = [half width, height, ...] fractions, bottom to top.
static func _prof(x: float, y: float, w: float, h: float, prof: Array, c: Color) -> void:
	var a := []
	var n := prof.size() / 2
	for i in n:
		a.append_array([x + prof[i * 2] * w, y - prof[i * 2 + 1] * h])
	for i in range(n - 1, -1, -1):
		if prof[i * 2] > 0.0:
			a.append_array([x - prof[i * 2] * w, y - prof[i * 2 + 1] * h])
	_p(a, c)

## Baroque helmet: bulb, lantern, spike and golden ball.
static func _helm(x: float, y: float, w: float, h: float, c: Color) -> void:
	_l([x, y - h * 0.8, x, y - h], INK, 0.03)
	_prof(x, y, w, h, [1.1, 0.0, 1.0, 0.07, 0.95, 0.2, 0.72, 0.33, 0.36, 0.42, 0.3, 0.55, 0.46, 0.6, 0.38, 0.7, 0.12, 0.78, 0.0, 0.92], c)
	_l([x - w * 0.55, y - h * 0.08, x - w * 0.5, y - h * 0.24, x - w * 0.24, y - h * 0.37], c.lightened(0.4), 0.025)
	_dot(x, y - h, 0.028, GOLD, true)

static func _arch(x: float, y: float, w: float, h: float, c: Color, o := 0.016) -> void:
	var a := [x - w * 0.5, y]
	for i in 7:
		var t := PI - PI * i / 6.0
		a.append_array([x + cos(t) * w * 0.5, y - h + w * 0.5 - sin(t) * w * 0.5])
	a.append_array([x + w * 0.5, y])
	_p(a, c, false, o)

static func _arches(x0: float, x1: float, y: float, w: float, h: float, n: int, c := GLASS) -> void:
	for i in n:
		_arch(lerpf(x0, x1, (i + 0.5) / n), y, w, h, c)

## Grid of plain windows in one call.
static func _wins(x0: float, y0: float, x1: float, y1: float, nx: int, ny: int, w: float, h: float, c := GLASS) -> void:
	var a := []
	for i in nx:
		for j in ny:
			var x := lerpf(x0, x1, (i + 0.5) / nx)
			var y := lerpf(y0, y1, (j + 0.5) / ny)
			a.append_array([x, y - h * 0.5, x, y + h * 0.5])
	_ml(a, c, w)

static func _clock(x: float, y: float, r: float) -> void:
	_dot(x, y, r, WHITE, false, 0.024)
	_l([x, y - r * 0.65, x, y, x + r * 0.5, y + r * 0.2], INK, 0.018)

static func _flag(x: float, y: float, h: float, s := 1.0) -> void:
	_l([x, y, x, y - h], INK, 0.028)
	_box(x, y - h, x + 0.2 * s, y - h + 0.06 * s, WHITE, false, 0.014)
	_box(x, y - h + 0.06 * s, x + 0.2 * s, y - h + 0.12 * s, RED, false, 0.014)

## Soft shadow plus the round souvenir base.
static func _base(c := GRASS, rx := 0.98, y := 0.68, ry := 0.27) -> void:
	for i in 4:
		var k := 1.12 - i * 0.05
		var a := PackedVector2Array()
		for j in 32:
			a.append(Vector2(0.09 + cos(TAU * j / 32) * rx * k, y + 0.13 + sin(TAU * j / 32) * ry * k) * _r)
		_c.draw_colored_polygon(a, Color(0.15, 0.08, 0.05, 0.1))
	_ell(0, y + 0.06, rx, ry, c.darkened(0.35))
	_ell(0, y, rx, ry, c)
	_ell(0, y, rx * 0.93, ry * 0.9, c.lightened(0.13), false, 0.0)

static func _tree(x: float, y: float, s: float) -> void:
	_l([x, y, x, y - s * 0.6], Color("6d4630"), s * 0.22)
	_dot(x, y - s, s * 0.55, Color("5d9450"), true)
	_dot(x - s * 0.14, y - s * 1.14, s * 0.2, Color("86b867"), false, 0.0)

static func _fir(x: float, y: float, s: float, c: Color) -> void:
	_box(x - s * 0.07, y - s * 0.15, x + s * 0.07, y, Color("5b3d2c"))
	_p([x, y - s * 1.25, x + s * 0.2, y - s * 0.82, x + s * 0.13, y - s * 0.82, x + s * 0.32, y - s * 0.46, x + s * 0.2, y - s * 0.46, x + s * 0.42, y - s * 0.1,
		x - s * 0.42, y - s * 0.1, x - s * 0.2, y - s * 0.46, x - s * 0.32, y - s * 0.46, x - s * 0.13, y - s * 0.82, x - s * 0.2, y - s * 0.82], c)
	_p([x, y - s * 1.2, x - s * 0.03, y - s * 0.14, x - s * 0.36, y - s * 0.14, x - s * 0.12, y - s * 0.5, x - s * 0.24, y - s * 0.5], c.lightened(0.14), false, 0.0)

## Smooth limb through [x, y, half width, ...] knots.
static func _limb(k: Array, c: Color, m := true, steps := 6) -> void:
	var pts: Array[Vector3] = []
	for i in range(0, k.size(), 3):
		pts.append(Vector3(k[i], k[i + 1], k[i + 2]))
	var s: Array[Vector3] = []
	for i in pts.size() - 1:
		var a := pts[maxi(i - 1, 0)]
		var b := pts[mini(i + 2, pts.size() - 1)]
		for j in steps:
			s.append(pts[i].cubic_interpolate(pts[i + 1], a, b, float(j) / steps))
	s.append(pts[-1])
	var l := []
	var rr := []
	for i in s.size():
		var d := s[mini(i + 1, s.size() - 1)] - s[maxi(i - 1, 0)]
		var nrm := Vector2(-d.y, d.x).normalized() * maxf(s[i].z, 0.004)
		l.append_array([s[i].x + nrm.x, s[i].y + nrm.y])
		rr = [s[i].x - nrm.x, s[i].y - nrm.y] + rr
	# a tight bend can fold the outline over itself: keep the cleaned outer loop
	var best := _vec(l + rr)
	var area := 0.0
	for q: PackedVector2Array in Geometry2D.merge_polygons(best, PackedVector2Array()):
		var b := Rect2(q[0], Vector2.ZERO)
		for v in q:
			b = b.expand(v)
		if b.get_area() > area and not Geometry2D.is_polygon_clockwise(q):
			area = b.get_area()
			best = q
	_q.append([0, best, c, m, 0.022])

static func _vary(cols: Array) -> Color:
	var c := Color(cols[_g.randi() % cols.size()])
	c.h = fposmod(c.h + _g.randf_range(-0.015, 0.015), 1.0)
	return c

# ---------------------------------------------------------------- Warszawa
static func _palace_culture() -> void:
	_base(STONE)
	var c := Color("ecd3a0")
	var tip := func(x: float, y: float, s: float) -> void:
		_prof(x, y, 0.045 * s, 0.17 * s, [1.0, 0, 1.0, 0.35, 0.5, 0.45, 0.0, 1.0], c.lightened(0.1))
	# wings, then the stepped tower
	_block(-0.8, 0.3, -0.42, 0.68, 0.14, c)
	_block(0.4, 0.3, 0.78, 0.68, 0.14, c)
	_wins(-0.8, 0.34, -0.42, 0.66, 5, 2, 0.035, 0.1)
	_wins(0.4, 0.34, 0.78, 0.66, 5, 2, 0.035, 0.1)
	for x: float in [-0.76, -0.46, 0.46, 0.74]:
		tip.call(x, 0.3, 1.0)
	_block(-0.42, 0.02, 0.36, 0.72, 0.16, c)
	_wins(-0.41, 0.06, 0.35, 0.36, 11, 2, 0.03, 0.1)
	for x: float in [-0.37, 0.31, 0.47]:
		tip.call(x, 0.02 - (0.06 if x > 0.4 else 0.0), 1.2)
	_block(-0.25, -0.62, 0.19, 0.03, 0.12, c)
	_ml([-0.19, -0.57, -0.19, 0.0, -0.11, -0.57, -0.11, 0.0, -0.03, -0.57, -0.03, 0.0, 0.05, -0.57, 0.05, 0.0, 0.13, -0.57, 0.13, 0.0], GLASS, 0.035)
	_ml([0.23, -0.58, 0.23, -0.02, 0.275, -0.6, 0.275, -0.04], GLASS.darkened(0.2), 0.022)
	for i in 5:
		_l([-0.25, -0.5 + i * 0.12, 0.19, -0.5 + i * 0.12], c, 0.022)
	for x: float in [-0.22, 0.16, 0.28]:
		tip.call(x, -0.62 - (0.045 if x > 0.2 else 0.0), 1.1)
	_block(-0.17, -0.88, 0.11, -0.62, 0.1, c)
	_clock(-0.03, -0.75, 0.095)
	for x: float in [-0.15, 0.09]:
		tip.call(x, -0.88, 0.8)
	_block(-0.095, -1.04, 0.045, -0.88, 0.07, c)
	_wins(-0.09, -1.03, 0.04, -0.89, 3, 1, 0.022, 0.09)
	_prof(0.005, -1.05, 0.06, 0.5, [1.0, 0, 0.75, 0.16, 0.3, 0.22, 0.22, 0.6, 0.0, 1.0], GOLD.lerp(c, 0.35))
	# portico
	_box(-0.24, 0.42, 0.18, 0.74, c.lightened(0.2))
	_wins(-0.23, 0.47, 0.17, 0.74, 5, 1, 0.045, 0.25)
	_box(-0.28, 0.38, 0.22, 0.45, c.lightened(0.35))
	_box(-0.3, 0.73, 0.24, 0.79, c.lightened(0.35))

static func _royal_castle() -> void:
	_base(STONE)
	var c := Color("d0604a")
	var side := func(x: float) -> void:
		_block(x - 0.12, -0.1, x + 0.1, 0.68, 0.09, c)
		_wins(x - 0.12, 0.0, x + 0.1, 0.66, 2, 3, 0.055, 0.11, CREAM)
		_wins(x - 0.12, 0.0, x + 0.1, 0.66, 2, 3, 0.03, 0.08)
		_l([x - 0.12, -0.08, x + 0.1, -0.08], CREAM, 0.035)
		_helm(x + 0.03, -0.12, 0.15, 0.46, COPPER)
	_block(-0.74, 0.12, 0.72, 0.68, 0.12, c)
	_roof(-0.77, 0.75, 0.12, 0.12, 0.17, TILE)
	for x: float in [-0.55, -0.35, 0.3, 0.5]:
		_p([x - 0.05, 0.08, x + 0.05, 0.08, x, -0.02], CREAM, false)
	_wins(-0.7, 0.17, 0.7, 0.62, 11, 2, 0.065, 0.14, CREAM)
	_wins(-0.7, 0.17, 0.7, 0.62, 11, 2, 0.036, 0.1)
	side.call(-0.78)
	side.call(0.74)
	# Sigismund's clock tower
	_block(-0.2, -0.55, 0.14, 0.72, 0.11, c)
	_l([-0.2, 0.1, 0.14, 0.1], CREAM, 0.035)
	_l([-0.2, -0.18, 0.14, -0.18], CREAM, 0.035)
	_wins(-0.18, -0.14, 0.12, 0.06, 2, 1, 0.07, 0.13, CREAM)
	_wins(-0.18, -0.14, 0.12, 0.06, 2, 1, 0.04, 0.09)
	_dot(-0.03, -0.36, 0.145, GOLD)
	_clock(-0.03, -0.36, 0.11)
	_box(-0.23, -0.6, 0.17, -0.54, CREAM)
	for x: float in [-0.18, 0.13, 0.22]:
		_prof(x, -0.6, 0.04, 0.17, [1.0, 0, 0.9, 0.4, 0, 1.0], COPPER)
	_helm(0.0, -0.6, 0.19, 0.85, COPPER)
	_arch(-0.03, 0.73, 0.26, 0.42, CREAM)
	_arch(-0.03, 0.73, 0.17, 0.35, INK)

static func _mermaid() -> void:
	_base(Color("7fb9cf"))
	for y: float in [0.62, 0.8]:
		var a := []
		for i in 25:
			a.append_array([lerpf(-0.75, 0.75, i / 24.0), y + sin(i * 1.05) * 0.025])
		_l(a, WHITE, 0.025)
	_p([-0.42, 0.74, -0.34, 0.42, 0.34, 0.42, 0.42, 0.74], STONE)
	_p([0.18, 0.44, 0.34, 0.42, 0.42, 0.74, 0.24, 0.74], STONE.darkened(0.18), false, 0.0)
	_box(-0.4, 0.36, 0.4, 0.45, STONE.lightened(0.3))
	var skin := Color("f3c79c")
	var tail := Color("2f9d8f")
	var hair := Color("e79a32")
	# sword, raised high on the left
	_p([-0.6, -0.66, -0.67, -1.28, -0.62, -1.42, -0.55, -1.29, -0.52, -0.66], Color("dfe8ee"))
	_l([-0.6, -1.3, -0.565, -0.7], Color("9fb1bf"), 0.018)
	# tail: hips, sweep to the right, up and round to the fluke
	_p([0.7, -0.12, 0.6, -0.3, 0.52, -0.52, 0.72, -0.4, 0.8, -0.32, 0.92, -0.46, 1.06, -0.5, 0.98, -0.24, 0.82, -0.08], tail.lightened(0.18))
	_limb([-0.02, -0.14, 0.18, -0.06, 0.06, 0.22, 0.1, 0.22, 0.19, 0.36, 0.26, 0.14, 0.6, 0.18, 0.1, 0.75, 0.0, 0.07, 0.77, -0.18, 0.045], tail)
	for q: Array in [[-0.14, 0.04], [0.0, 0.04], [-0.14, 0.16], [0.0, 0.17], [0.13, 0.17], [0.1, 0.29], [0.24, 0.27], [0.38, 0.27], [0.52, 0.22]]:
		_l([q[0] - 0.05, q[1] - 0.03, q[0], q[1] + 0.03, q[0] + 0.05, q[1] - 0.03], tail.lightened(0.4), 0.022)
	# hair behind, body, arms, head
	_limb([0.02, -0.92, 0.17, 0.13, -0.7, 0.17, 0.17, -0.45, 0.12, 0.26, -0.24, 0.02], hair)
	_limb([-0.12, -0.52, 0.075, -0.36, -0.56, 0.065, -0.54, -0.72, 0.055], skin)
	_limb([-0.02, -0.6, 0.13, -0.03, -0.45, 0.18, -0.02, -0.28, 0.13, -0.02, -0.1, 0.185], skin)
	_dot(-0.11, -0.43, 0.075, tail.lightened(0.18))
	_dot(0.05, -0.43, 0.075, tail.lightened(0.18))
	_l([-0.2, -0.1, -0.02, -0.05, 0.17, -0.1], GOLD, 0.05)
	_box(-0.67, -0.7, -0.45, -0.645, GOLD)
	_dot(-0.55, -0.73, 0.065, skin, true)
	_dot(-0.02, -0.84, 0.165, skin, true)
	_p([-0.2, -0.82, -0.19, -0.96, -0.08, -1.05, 0.06, -1.04, 0.16, -0.94, 0.17, -0.78, 0.08, -0.9, -0.06, -0.93], hair)
	_dot(-0.09, -0.83, 0.02, INK)
	_dot(0.04, -0.83, 0.02, INK)
	_l([-0.07, -0.76, -0.03, -0.74, 0.02, -0.76], RED, 0.02)
	# shield
	_ell(0.36, -0.36, 0.25, 0.28, GOLD)
	_ell(0.36, -0.36, 0.17, 0.2, RED)
	_dot(0.36, -0.36, 0.06, GOLD)

static func _national_stadium() -> void:
	_base(STONE, 0.98, 0.62, 0.3)
	var n := 26
	var at := func(t: float, k: float) -> Vector2:   # k 0 = foot, 1 = rim
		return Vector2(cos(t) * lerpf(0.76, 0.98, k), lerpf(0.5, 0.0, k) + sin(t) * lerpf(0.25, 0.36, k))
	_ell(0, 0.0, 0.98, 0.36, Color("b9b2a8"))
	# basket: front half, leaning red and white panels in two staggered rows
	var foot := []
	for i in n + 1:
		var f: Vector2 = at.call(PI * i / n, 0.0)
		foot.append_array([f.x, f.y])
	_p(foot + [-0.98, 0.0, 0.98, 0.0], WHITE)
	var seams := []
	for row in 2:
		for i in n:
			var t0 := PI * i / n
			var t1 := PI * (i + 1) / n
			var a: Vector2 = at.call(t0, row * 0.5)
			var b: Vector2 = at.call(t1, row * 0.5)
			var d: Vector2 = at.call(t1, row * 0.5 + 0.5)
			var e: Vector2 = at.call(t0, row * 0.5 + 0.5)
			seams.append_array([a.x, a.y, e.x, e.y, a.x, a.y, b.x, b.y])
			if (i + row) % 2 == 0:
				_p([a.x, a.y, b.x, b.y, d.x, d.y, e.x, e.y], RED.darkened(0.14 if i < 5 else 0.0), false, 0.0)
	_ml(seams, INK, 0.014)
	# bowl: rim, stands, pitch
	_ell(0, 0.0, 0.98, 0.36, WHITE)
	_ell(0, 0.0, 0.88, 0.31, Color("c9ced3"), false)
	_ell(0, 0.03, 0.6, 0.2, RED.darkened(0.15), false)
	_ell(0, 0.05, 0.44, 0.13, Color("6db04f"), false)
	_l([0, -0.08, 0, 0.18], WHITE, 0.014)
	_ell(0, 0.05, 0.1, 0.035, Color("6db04f").lightened(0.2), false, 0.01)
	# cables to the spire, masts on the rim
	var cables := []
	var masts := []
	for i in 18:
		var t := TAU * (i + 0.5) / 18
		var p := Vector2(cos(t) * 0.93, sin(t) * 0.335)
		cables.append_array([p.x, p.y, 0, -0.42])
		masts.append_array([p.x, p.y, p.x * 1.07, p.y - 0.17])
	_ml(cables, Color(1, 1, 1, 0.85), 0.013)
	_ml(masts, INK, 0.045)
	_ml(masts, WHITE, 0.024)
	_p([0, -1.15, 0.045, -0.42, 0, 0.0, -0.045, -0.42], WHITE)
	_p([0, -1.12, 0.04, -0.42, 0, -0.03], Color("b9c2ca"), false, 0.0)
	_ell(0, -0.42, 0.1, 0.035, RED)

# ---------------------------------------------------------------- Krakow
static func _wawel() -> void:
	_base(Color("7fb9cf"), 1.0, 0.72, 0.26)
	var c := Color("ead2a6")
	# hill with limestone and the ring wall
	_p([-0.95, 0.74, -0.88, 0.5, -0.72, 0.3, 0.75, 0.26, 0.9, 0.48, 0.96, 0.74, 0.6, 0.86, 0, 0.9, -0.6, 0.86], GRASS)
	for q: Array in [[-0.55, 0.66, 0.12], [-0.18, 0.74, 0.14], [0.3, 0.72, 0.13], [0.68, 0.64, 0.11]]:
		_p([q[0] - q[2], q[1] + 0.09, q[0] - q[2] * 0.6, q[1] - 0.07, q[0] + q[2] * 0.2, q[1] - 0.12, q[0] + q[2], q[1] + 0.07], WHITE.darkened(0.08), false)
	_arch(-0.18, 0.84, 0.13, 0.15, INK)
	# castle wing with arcades
	_block(0.28, -0.12, 0.8, 0.42, 0.12, c)
	_roof(0.25, 0.83, -0.12, 0.12, 0.2, TILE)
	_arches(0.3, 0.79, 0.08, 0.075, 0.15, 5)
	_arches(0.3, 0.79, 0.28, 0.075, 0.15, 5)
	# Sigismund bell tower (far left)
	_block(-0.86, -0.22, -0.6, 0.42, 0.09, BRICK)
	_wins(-0.85, -0.16, -0.61, 0.2, 2, 2, 0.045, 0.12)
	_pyr(-0.89, -0.57, -0.22, 0.09, 0.3, SLATE)
	# cathedral nave
	_block(-0.42, -0.08, 0.2, 0.42, 0.12, c)
	_roof(-0.45, 0.23, -0.08, 0.12, 0.24, TILE)
	# clock tower: the tall one with the baroque helmet
	_block(-0.5, -0.55, -0.24, 0.42, 0.09, BRICK)
	_box(-0.53, -0.6, -0.21, -0.53, CREAM)
	_clock(-0.37, -0.38, 0.09)
	_wins(-0.48, -0.22, -0.26, 0.12, 2, 2, 0.04, 0.11)
	_helm(-0.33, -0.6, 0.18, 0.8, COPPER)
	# silver bells tower
	_block(0.1, -0.32, 0.28, 0.42, 0.07, c)
	_wins(0.1, -0.26, 0.28, 0.1, 1, 2, 0.05, 0.12)
	_helm(0.22, -0.34, 0.13, 0.5, SLATE)
	# front gable with the rose window
	_p([-0.18, 0.44, -0.18, -0.02, -0.05, -0.24, 0.08, -0.02, 0.08, 0.44], c.lightened(0.15))
	_dot(-0.05, 0.0, 0.065, GLASS)
	_arch(-0.05, 0.44, 0.11, 0.24, GLASS)
	# golden chapel dome, front and centre
	_box(-0.56, 0.2, -0.2, 0.46, CREAM)
	_arches(-0.54, -0.22, 0.42, 0.07, 0.15, 3)
	_prof(-0.38, 0.2, 0.17, 0.34, [1.0, 0, 1.0, 0.2, 0.85, 0.48, 0.5, 0.68, 0.18, 0.74, 0.18, 0.88, 0.0, 1.1], GOLD)
	_l([-0.48, 0.14, -0.45, 0.06, -0.41, 0.01], WHITE, 0.03)
	# wall along the crest
	_p([-0.92, 0.42, 0.9, 0.42, 0.93, 0.56, -0.95, 0.56], BRICK)
	_ml(_crenel(-0.9, 0.9, 0.41, 15), BRICK.lightened(0.12), 0.06)

static func _crenel(x0: float, x1: float, y: float, n: int, h := 0.06) -> Array:
	var a := []
	for i in n:
		var x := lerpf(x0, x1, (i + 0.5) / n)
		a.append_array([x, y + h * 0.5, x, y - h * 0.5])
	return a

static func _dragon() -> void:
	_base(STONE)
	var c := Color("57a544")
	var dk := c.darkened(0.22)
	var belly := Color("f3dc8c")
	_p([-0.5, 0.78, -0.42, 0.58, -0.1, 0.5, 0.4, 0.52, 0.6, 0.64, 0.62, 0.8, 0.1, 0.9], WHITE.darkened(0.12))
	# far wing, tail, near wing
	_p([0.02, -0.3, -0.12, -0.86, 0.06, -0.72, 0.18, -0.84, 0.22, -0.6, 0.3, -0.3], Color("d9822e").darkened(0.15))
	_limb([0.2, 0.42, 0.2, 0.55, 0.52, 0.14, 0.84, 0.36, 0.1, 0.86, 0.06, 0.06, 0.7, -0.1, 0.03], c)
	_p([0.7, -0.02, 0.56, -0.12, 0.66, -0.34, 0.86, -0.2, 0.8, -0.06], RED)
	_p([0.16, -0.22, 0.42, -0.98, 0.56, -0.74, 0.78, -0.82, 0.78, -0.56, 0.98, -0.5, 0.82, -0.28, 0.84, -0.08, 0.56, -0.12, 0.34, 0.06], Color("ee9a3a"))
	_ml([0.2, -0.2, 0.42, -0.9, 0.24, -0.16, 0.74, -0.74, 0.28, -0.1, 0.9, -0.48], Color("b9611f"), 0.028)
	# spikes down the back
	for q: Array in [[0.02, -1.0, 0.16, -1.12], [0.12, -0.82, 0.29, -0.88], [0.15, -0.6, 0.33, -0.62], [0.2, -0.36, 0.38, -0.36]]:
		_p([q[0] - 0.02, q[1] - 0.08, q[2], q[3], q[0] + 0.03, q[1] + 0.1], RED)
	# body and neck, one sweep
	_limb([-0.12, -0.98, 0.13, 0.0, -0.78, 0.14, 0.02, -0.5, 0.16, 0.05, -0.15, 0.25, 0.06, 0.2, 0.34, 0.06, 0.5, 0.33, 0.06, 0.62, 0.2], c)
	_limb([-0.08, -0.68, 0.05, -0.08, -0.45, 0.09, -0.08, -0.12, 0.15, -0.09, 0.2, 0.18, -0.08, 0.5, 0.16, -0.06, 0.6, 0.08], belly, false)
	_ml([-0.17, -0.42, 0.0, -0.42, -0.22, -0.2, 0.05, -0.2, -0.26, 0.02, 0.08, 0.02, -0.27, 0.24, 0.09, 0.24, -0.25, 0.44, 0.07, 0.44], Color("d3ae58"), 0.024)
	# legs, arms
	_limb([0.3, 0.3, 0.13, 0.32, 0.5, 0.17, 0.2, 0.66, 0.1, 0.02, 0.7, 0.08], c)
	_ml([0.02, 0.66, -0.06, 0.74, 0.06, 0.7, 0.0, 0.79], WHITE, 0.04)
	_limb([-0.24, 0.5, 0.12, -0.3, 0.64, 0.1, -0.46, 0.7, 0.07], dk)
	_ml([-0.48, 0.67, -0.56, 0.74, -0.42, 0.72, -0.48, 0.8], WHITE, 0.04)
	_limb([0.1, -0.2, 0.08, -0.06, -0.04, 0.08, -0.28, -0.1, 0.06], c)
	_ml([-0.29, -0.12, -0.38, -0.12, -0.28, -0.07, -0.36, -0.03], WHITE, 0.035)
	# fire
	_p([-0.42, -0.92, -0.62, -1.1, -0.68, -1.0, -0.9, -1.12, -0.86, -0.96, -1.08, -0.92, -0.9, -0.8, -1.04, -0.62, -0.8, -0.66, -0.74, -0.5, -0.6, -0.68], Color("f0602c"))
	_p([-0.42, -0.9, -0.62, -0.98, -0.82, -0.98, -0.78, -0.88, -0.92, -0.82, -0.74, -0.74, -0.6, -0.76], Color("ffd34a"), false, 0.0)
	# head: horns, jaws, eye
	_p([-0.02, -1.14, 0.18, -1.38, 0.1, -1.08], belly)
	_p([-0.16, -1.18, -0.08, -1.44, -0.02, -1.14], belly)
	_p([-0.02, -0.8, -0.2, -0.72, -0.42, -0.74, -0.48, -0.82, -0.2, -0.9], dk)
	_p([0.04, -0.86, 0.06, -1.04, -0.02, -1.18, -0.18, -1.22, -0.3, -1.12, -0.48, -1.08, -0.56, -1.0, -0.54, -0.9, -0.3, -0.88, -0.16, -0.84], c)
	_p([-0.5, -0.9, -0.46, -0.82, -0.42, -0.87, -0.38, -0.82, -0.34, -0.89], WHITE, false, 0.012)
	_dot(-0.17, -1.07, 0.07, WHITE)
	_dot(-0.19, -1.06, 0.032, INK, false, 0.0)
	_l([-0.27, -1.14, -0.1, -1.17], INK, 0.035)
	_dot(-0.48, -1.01, 0.022, INK, false, 0.0)

static func _cloth_hall() -> void:
	_base(STONE)
	var c := Color("efcf8f")
	_block(-0.92, 0.02, 0.8, 0.68, 0.14, c)
	_roof(-0.86, 0.76, -0.02, 0.14, 0.13, TILE, 0.05)
	# attic parapet: blind arcade with a scalloped crest
	for i in 12:
		var x := lerpf(-0.87, 0.75, i / 11.0)
		if absf(x + 0.06) > 0.22:
			_prof(x, -0.02, 0.055, 0.17, [1.1, 0, 0.55, 0.25, 0.9, 0.5, 0.3, 0.7, 0.0, 1.0], CREAM)
	_box(-0.95, -0.04, 0.83, 0.14, CREAM)
	_arches(-0.94, 0.82, 0.12, 0.06, 0.12, 20, Color("c98f58"))
	_l([-0.94, 0.16, 0.82, 0.16], TILE, 0.03)
	_wins(-0.9, 0.2, 0.78, 0.32, 12, 1, 0.045, 0.09)
	# arcades
	_box(-0.95, 0.34, 0.83, 0.7, c.lightened(0.2))
	for i in 5:
		_arch(-0.86 + i * 0.135, 0.7, 0.105, 0.29, INK, 0.02)
		_arch(0.2 + i * 0.135, 0.7, 0.105, 0.29, INK, 0.02)
	# middle pavilion
	_block(-0.27, -0.18, 0.13, 0.72, 0.1, c)
	_box(-0.3, -0.24, 0.16, -0.16, CREAM)
	_p([-0.27, -0.24, -0.27, -0.34, -0.2, -0.36, -0.19, -0.48, -0.12, -0.5, -0.07, -0.62, -0.02, -0.5, 0.05, -0.48, 0.06, -0.36, 0.13, -0.34, 0.13, -0.24], CREAM)
	_dot(-0.07, -0.38, 0.055, TILE)
	for x: float in [-0.27, 0.13]:
		_prof(x, -0.34, 0.035, 0.15, [1.0, 0, 0.4, 0.3, 0.9, 0.55, 0, 1.0], CREAM)
	_arches(-0.25, 0.11, 0.12, 0.085, 0.22, 3)
	_l([-0.27, 0.18, 0.13, 0.18], TILE, 0.03)
	_arch(-0.07, 0.73, 0.28, 0.48, CREAM, 0.022)
	_arch(-0.07, 0.73, 0.2, 0.41, INK)
	_flag(-0.07, -0.6, 0.26)
	# pigeons
	for q: Array in [[-0.5, 0.82], [-0.38, 0.86], [0.42, 0.83]]:
		_ell(q[0], q[1], 0.035, 0.02, Color("7d8794"), false, 0.012, 10)

static func _st_mary() -> void:
	_base(STONE)
	var c := Color("c8583f")
	var cl := Color("dd7a5a")
	# nave
	_block(-0.24, -0.1, 0.24, 0.66, 0.14, c)
	_p([-0.26, -0.08, 0.0, -0.62, 0.26, -0.08], TILE)
	_p([-0.18, -0.1, 0.0, -0.5, 0.18, -0.1], cl, false)
	_arch(0.0, 0.42, 0.24, 0.62, CREAM, 0.022)
	_arch(0.0, 0.42, 0.18, 0.57, Color("4f6f94"))
	_ml([-0.03, -0.1, -0.03, 0.42, 0.03, -0.1, 0.03, 0.42], CREAM, 0.014)
	# lower right tower, renaissance dome
	_block(0.24, -0.42, 0.56, 0.7, 0.12, c)
	for y: float in [0.38, 0.1, -0.16]:
		_l([0.24, y, 0.56, y], CREAM, 0.03)
	_wins(0.25, -0.4, 0.55, 0.36, 2, 3, 0.06, 0.16)
	_box(0.21, -0.47, 0.59, -0.41, CREAM)
	for x: float in [0.26, 0.54, 0.64]:
		_prof(x, -0.47, 0.045, 0.15, [1, 0, 1, 0.4, 0, 1], SLATE)
	_prof(0.42, -0.47, 0.18, 0.42, [1.0, 0, 1.0, 0.2, 0.8, 0.45, 0.35, 0.6, 0.3, 0.76, 0.0, 1.05], COPPER)
	_dot(0.42, -0.92, 0.028, GOLD, true)
	# tall left tower, gothic spire with the golden crown
	_block(-0.64, -0.72, -0.28, 0.7, 0.12, c)
	for y: float in [0.38, 0.1, -0.18, -0.46]:
		_l([-0.64, y, -0.28, y], CREAM, 0.03)
	_wins(-0.63, -0.72, -0.29, 0.36, 2, 4, 0.065, 0.17)
	_box(-0.67, -0.77, -0.25, -0.71, CREAM)
	_l([-0.4, -1.4, -0.4, -1.58], INK, 0.03)
	for x: float in [-0.52, -0.28]:
		_prof(x, -0.84, 0.045, 0.34, [1, 0, 1, 0.35, 0, 1], SLATE)
	_prof(-0.4, -0.77, 0.13, 0.72, [1.2, 0, 1.2, 0.12, 0.62, 0.25, 0.0, 1.0], SLATE)
	for x: float in [-0.62, -0.4, -0.2]:
		_prof(x, -0.77, 0.05, 0.32, [1, 0, 1, 0.4, 0, 1], SLATE.lightened(0.12))
	_p([-0.49, -1.14, -0.51, -1.26, -0.45, -1.2, -0.4, -1.28, -0.35, -1.2, -0.29, -1.26, -0.31, -1.14], GOLD)
	_dot(-0.4, -1.56, 0.03, GOLD, true)
	# baroque porch
	_box(-0.15, 0.46, 0.15, 0.76, CREAM)
	_arch(0, 0.76, 0.14, 0.23, INK)
	_p([-0.18, 0.46, -0.1, 0.34, 0, 0.29, 0.1, 0.34, 0.18, 0.46], COPPER)

static func _barbican() -> void:
	_base(GRASS)
	var c := Color("cc6448")
	var cone := func(x: float, y: float, s: float) -> void:
		_box(x - 0.06 * s, y - 0.2 * s, x + 0.06 * s, y + 0.1 * s, c.lightened(0.1))
		_l([x, y - 0.13 * s, x, y - 0.03 * s], INK, 0.03)
		_p([x - 0.095 * s, y - 0.18 * s, x, y - 0.62 * s, x + 0.095 * s, y - 0.18 * s], TILE)
		_p([x - 0.07 * s, y - 0.2 * s, x, y - 0.6 * s, x - 0.01 * s, y - 0.2 * s], TILE.lightened(0.2), false, 0.0)
		_dot(x, y - 0.63 * s, 0.022, GOLD, true)
	# back of the ring
	_ell(0, -0.12, 0.84, 0.3, c.darkened(0.3))
	for t: float in [-0.5, 0.0, 0.5]:
		cone.call(sin(t) * 0.8, -0.12 - cos(t) * 0.28, 0.95)
	# courtyard and drum
	var a := []
	for i in 21:
		a.append_array([cos(PI * i / 20) * 0.76, 0.46 + sin(PI * i / 20) * 0.27])
	_p(a + [-0.76, -0.05, 0.76, -0.05], c)
	# overhanging gallery
	a = []
	for i in 21:
		a.append_array([cos(PI * i / 20) * 0.88, 0.1 + sin(PI * i / 20) * 0.3])
	for i in range(20, -1, -1):
		a.append_array([cos(PI * i / 20) * 0.88, -0.12 + sin(PI * i / 20) * 0.3])
	_ell(0, -0.12, 0.88, 0.3, TILE)
	_ell(0, -0.12, 0.66, 0.2, Color("d9c39a"), false)
	_p(a, c.lightened(0.12))
	for i in 17:
		var t := PI * (i + 0.5) / 17
		var x := cos(t) * 0.85
		_arch(x, 0.12 + sin(t) * 0.3, 0.075 * maxf(sin(t), 0.45), 0.1, INK, 0.0)
	for i in 11:
		var t := PI * (i + 0.5) / 11
		_l([cos(t) * 0.87, -0.03 + sin(t) * 0.3, cos(t) * 0.87, 0.02 + sin(t) * 0.3], INK, 0.035)
	# loopholes in three staggered rows
	var w := []
	for row in 2:
		for i in 9:
			var t := PI * (i + 0.5 + row * 0.5) / 9.5
			var y := 0.27 + row * 0.15 + sin(t) * 0.27
			w.append_array([cos(t) * 0.75, y, cos(t) * 0.75, y + 0.055])
	_ml(w, INK, 0.045)
	_arch(0.0, 0.74, 0.3, 0.34, CREAM, 0.022)
	_arch(0.0, 0.74, 0.21, 0.27, INK)
	for t: float in [-1.45, 1.45, -0.85, 0.85]:
		cone.call(sin(t) * 0.86, -0.1 + cos(t) * 0.3, 1.1)
	cone.call(0.0, 0.2, 1.2)

# ---------------------------------------------------------------- Poznan
static func _goat(s: float, x: float, y: float, k: float, c: Color) -> void:
	# s = 1 faces right; drawn around the shoulder
	var q := func(a: Array) -> Array:
		var o := []
		for i in range(0, a.size(), 2):
			o.append_array([x + a[i] * k * s, y + a[i + 1] * k])
		return o
	var lm := func(a: Array) -> Array:
		var o := []
		for i in range(0, a.size(), 3):
			o.append_array([x + a[i] * k * s, y + a[i + 1] * k, a[i + 2] * k])
		return o
	var dk := c.darkened(0.2)
	var horn := Color("a8743c")
	_limb(lm.call([-0.5, 0.3, 0.1, -0.58, 0.6, 0.06, -0.46, 0.93, 0.045]), dk)
	_limb(lm.call([0.02, 0.1, 0.08, 0.26, 0.2, 0.06, 0.24, 0.42, 0.04]), dk)
	_limb(lm.call([-0.62, 0.05, 0.05, -0.76, -0.08, 0.06, -0.8, -0.22, 0.015]), c)
	_limb(lm.call([-0.62, 0.22, 0.16, -0.4, 0.14, 0.24, -0.05, -0.05, 0.23, 0.12, -0.24, 0.17, 0.26, -0.42, 0.13]), c)
	_limb(lm.call([-0.46, 0.3, 0.14, -0.34, 0.6, 0.07, -0.28, 0.95, 0.05]), c)
	_limb(lm.call([-0.02, 0.08, 0.1, 0.14, 0.28, 0.065, 0.06, 0.48, 0.045]), c)
	for h: Array in [[-0.46, 0.94], [-0.28, 0.96], [0.24, 0.44], [0.06, 0.5]]:
		_p(q.call([h[0] - 0.06, h[1] - 0.04, h[0] + 0.06, h[1] - 0.04, h[0] + 0.07, h[1] + 0.05, h[0] - 0.06, h[1] + 0.05]), INK)
	# beard, head (chin tucked), horns swept back
	_p(q.call([0.3, -0.2, 0.42, -0.2, 0.3, 0.06]), WHITE)
	_limb(lm.call([0.26, -0.5, 0.13, 0.36, -0.38, 0.12, 0.42, -0.22, 0.075]), c)
	_limb(lm.call([0.33, -0.56, 0.06, 0.32, -0.78, 0.05, 0.14, -0.92, 0.035, -0.02, -0.86, 0.008]), horn)
	_limb(lm.call([0.18, -0.5, 0.05, 0.06, -0.48, 0.05, -0.04, -0.4, 0.01]), dk)
	_dot(x + 0.34 * k * s, y - 0.44 * k, 0.03, INK, false, 0.0)
	_dot(x + 0.44 * k * s, y - 0.21 * k, 0.018, INK, false, 0.0)

static func _goats() -> void:
	_base(GRASS, 0.98, 0.72, 0.25)
	var st := []
	for i in 16:
		var rr := 0.42 if i % 2 == 0 else 0.22
		st.append_array([cos(TAU * i / 16) * rr, -0.72 + sin(TAU * i / 16) * rr])
	_p(st, GOLD)
	_goat(1.0, -0.42, -0.1, 0.9, WHITE)
	_goat(-1.0, 0.42, -0.1, 0.9, Color("d9b48a"))

static func _poznan_town_hall() -> void:
	_base(STONE)
	var c := Color("f0dcae")
	var teal := Color("5f9c95")
	# tower behind
	_block(-0.17, -0.8, 0.13, 0.0, 0.11, c)
	_wins(-0.15, -0.76, 0.11, -0.42, 1, 1, 0.1, 0.2)
	_l([-0.17, -0.44, 0.13, -0.44], TILE, 0.03)
	_box(-0.2, -0.85, 0.16, -0.79, CREAM)
	for x: float in [-0.17, 0.13, 0.22]:
		_prof(x, -0.85, 0.035, 0.15, [1, 0, 0.8, 0.4, 0, 1], COPPER)
	_prof(0.02, -0.85, 0.11, 0.18, [1, 0, 1, 1], CREAM)
	_wins(-0.08, -0.99, 0.12, -0.87, 3, 1, 0.035, 0.11)
	_prof(0.02, -1.03, 0.14, 0.44, [1.0, 0, 0.85, 0.15, 0.35, 0.35, 0.12, 0.6, 0, 1.0], COPPER)
	_p([0.02, -1.35, -0.05, -1.43, -0.12, -1.43, -0.22, -1.36, -0.24, -1.5, -0.16, -1.58, -0.04, -1.55, -0.03, -1.64, 0.03, -1.69, 0.1, -1.63, 0.07, -1.6, 0.08, -1.55, 0.2, -1.58, 0.28, -1.5, 0.26, -1.36, 0.16, -1.43, 0.09, -1.43], WHITE)
	# main body
	_block(-0.62, -0.16, 0.54, 0.7, 0.16, c)
	# attic with three turrets
	_box(-0.66, -0.3, 0.58, -0.1, teal)
	for i in 9:
		_box(-0.6 + i * 0.13, -0.27, -0.52 + i * 0.13, -0.13, [GOLD, TILE, CREAM][i % 3], false, 0.012)
	for i in 10:
		_prof(-0.6 + i * 0.125, -0.3, 0.04, 0.11, [1.2, 0, 0.5, 0.4, 0.9, 0.65, 0, 1], CREAM)
	for x: float in [-0.56, 0.48]:
		_box(x - 0.09, -0.44, x + 0.09, -0.1, c)
		_wins(x - 0.08, -0.4, x + 0.08, -0.2, 1, 1, 0.06, 0.13)
		_prof(x, -0.44, 0.11, 0.3, [1, 0, 0.8, 0.2, 0.3, 0.42, 0.25, 0.6, 0, 1], COPPER)
	_box(-0.17, -0.5, 0.09, -0.1, c.lightened(0.2))
	_clock(-0.04, -0.23, 0.1)
	_prof(-0.04, -0.5, 0.15, 0.24, [1, 0, 0.8, 0.25, 0.25, 0.5, 0, 1], COPPER)
	# the goats above the clock
	for s: float in [-1.0, 1.0]:
		_p([-0.04 + s * 0.11, -0.36, -0.04 + s * 0.11, -0.45, -0.04 + s * 0.05, -0.47, -0.04 + s * 0.01, -0.44, -0.04 + s * 0.05, -0.41, -0.04 + s * 0.05, -0.36], WHITE, false, 0.014)
	# three storeys of loggias
	var ys := [0.13, 0.39, 0.7]
	for j in 3:
		var y: float = ys[j]
		var n: int = [10, 5, 5][j]
		var h: float = [0.17, 0.2, 0.26][j]
		_box(-0.65, y - h - 0.055, 0.57, y, c.lightened(0.18))
		for i in n:
			_arch(lerpf(-0.63, 0.55, (i + 0.5) / n), y, [0.08, 0.17, 0.17][j], h, GLASS.darkened(0.25), 0.02)
		_l([-0.64, y - h - 0.03, 0.56, y - h - 0.03], [GOLD, TILE, teal][j], 0.03)
	_p([-0.2, 0.8, -0.14, 0.68, 0.06, 0.68, 0.12, 0.8], CREAM)
	_l([-0.17, 0.74, 0.09, 0.74], INK, 0.014)

static func _imperial_castle() -> void:
	_base(GRASS)
	var c := Color("c2b59b")
	var rf := Color("5d7468")
	# right wing and round bastion
	_block(-0.2, 0.05, 0.62, 0.68, 0.16, c)
	_roof(-0.24, 0.66, 0.05, 0.16, 0.32, rf, 0.12)
	for x: float in [0.0, 0.26, 0.5]:
		_box(x - 0.045, -0.12, x + 0.045, 0.0, c, false)
		_p([x - 0.065, -0.11, x, -0.21, x + 0.065, -0.11], rf.darkened(0.2), false)
	_arches(-0.14, 0.6, 0.3, 0.08, 0.17, 6)
	_arches(-0.14, 0.6, 0.62, 0.1, 0.22, 5)
	_l([-0.2, 0.36, 0.62, 0.36], c.lightened(0.4), 0.03)
	_block(0.08, -0.08, 0.36, 0.72, 0.08, c.lightened(0.1))
	_p([0.06, -0.08, 0.22, -0.4, 0.38, -0.08], c.lightened(0.22))
	_dot(0.22, -0.16, 0.055, GLASS)
	_arches(0.1, 0.34, 0.26, 0.065, 0.2, 3)
	_arch(0.22, 0.72, 0.19, 0.36, c.lightened(0.45), 0.022)
	_arch(0.22, 0.72, 0.13, 0.3, INK)
	_box(0.68, 0.0, 0.92, 0.66, c.lightened(0.08))
	_box(0.83, 0.02, 0.91, 0.65, c.darkened(0.18), false, 0.0)
	_wins(0.69, 0.08, 0.84, 0.58, 1, 2, 0.05, 0.14)
	_p([0.64, 0.02, 0.8, -0.42, 0.96, 0.02], rf)
	# the great square tower
	_block(-0.78, -0.82, -0.26, 0.72, 0.18, c)
	var s := []
	for i in 11:
		var y := -0.72 + i * 0.135
		s.append_array([-0.77, y, -0.69, y, -0.35, y + 0.05, -0.27, y + 0.05])
	_ml(s, c.darkened(0.2), 0.022)
	_arches(-0.72, -0.32, -0.42, 0.095, 0.27, 3)
	_l([-0.78, -0.36, -0.26, -0.36], c.lightened(0.4), 0.035)
	_clock(-0.52, -0.16, 0.13)
	_arches(-0.68, -0.36, 0.24, 0.08, 0.18, 2)
	_arches(-0.68, -0.36, 0.58, 0.08, 0.2, 2)
	_box(-0.82, -0.88, -0.22, -0.8, c.lightened(0.3))
	_roof(-0.8, -0.24, -0.88, 0.18, 0.3, rf, 0.17)
	for x: float in [-0.77, -0.27, -0.1]:
		var y := -0.86 - (0.09 if x > -0.2 else 0.0)
		_box(x - 0.055, y - 0.1, x + 0.055, y + 0.08, c.lightened(0.12))
		_p([x - 0.075, y - 0.1, x, y - 0.32, x + 0.075, y - 0.1], rf)
	_flag(-0.43, -1.2, 0.3)

# ---------------------------------------------------------------- generic city
static func _church() -> void:
	_base()
	var c := _vary([CREAM, SAND, BRICK, Color("f0d9d0")])
	var rf := _vary([TILE, COPPER, SLATE])
	_block(-0.1, 0.05, 0.62, 0.68, 0.18, c)
	_roof(-0.13, 0.65, 0.05, 0.18, 0.34, rf, 0.02)
	_arches(0.0, 0.6, 0.54, 0.11, 0.34, 4)
	_block(-0.48, -0.42, -0.1, 0.7, 0.14, c)
	_l([-0.48, -0.02, -0.1, -0.02], WHITE, 0.035)
	_clock(-0.29, -0.2, 0.1)
	_arch(-0.29, 0.28, 0.13, 0.24, GLASS)
	_arch(-0.29, 0.7, 0.19, 0.32, Color("7a4a30"), 0.022)
	if _g.randf() < 0.5:
		_helm(-0.22, -0.45, 0.24, 0.72, rf)
	else:
		_pyr(-0.51, -0.07, -0.42, 0.14, 0.62, rf)
	_ml([-0.22, -1.28, -0.22, -1.05, -0.29, -1.2, -0.15, -1.2], INK, 0.035)
	_tree(0.76, 0.74, 0.17)

static func _castle() -> void:
	_base()
	var c := _vary([BRICK, STONE, SAND])
	_block(-0.55, 0.1, 0.5, 0.68, 0.16, c)
	_ml(_crenel(-0.55, 0.5, 0.08, 8, 0.09), c.lightened(0.15), 0.08)
	_block(-0.2, -0.4, 0.14, 0.4, 0.12, c)
	_wins(-0.18, -0.3, 0.12, 0.05, 2, 1, 0.055, 0.16)
	_pyr(-0.24, 0.18, -0.4, 0.12, 0.42, TILE)
	_flag(0.03, -0.83, 0.25)
	for x: float in [-0.64, 0.6]:
		_box(x - 0.17, -0.14, x + 0.17, 0.72, c.lightened(0.08))
		_box(x + 0.05, -0.13, x + 0.16, 0.71, c.darkened(0.15), false, 0.0)
		_wins(x - 0.14, -0.02, x + 0.05, 0.6, 1, 2, 0.05, 0.13)
		_p([x - 0.22, -0.14, x, -0.62, x + 0.22, -0.14], TILE)
	_arch(-0.02, 0.7, 0.32, 0.42, c.lightened(0.4), 0.022)
	_arch(-0.02, 0.7, 0.22, 0.35, INK)

static func _palace() -> void:
	_base()
	var c := _vary([Color("f6dc9a"), Color("f3cdb4"), CREAM, Color("d9e2c4")])
	var rf := _vary([TILE, COPPER, SLATE])
	_block(-0.82, 0.08, 0.74, 0.66, 0.14, c)
	_roof(-0.85, 0.77, 0.08, 0.14, 0.22, rf)
	_wins(-0.8, 0.14, 0.72, 0.6, 11, 2, 0.07, 0.15, WHITE)
	_wins(-0.8, 0.14, 0.72, 0.6, 11, 2, 0.04, 0.11)
	_box(-0.27, -0.06, 0.21, 0.7, c.lightened(0.2))
	_wins(-0.24, 0.02, 0.18, 0.66, 4, 1, 0.055, 0.6, WHITE)
	_arch(-0.03, 0.7, 0.12, 0.25, INK)
	_p([-0.33, -0.05, -0.03, -0.3, 0.27, -0.05], WHITE)
	_dot(-0.03, -0.13, 0.05, GOLD)
	_flag(-0.03, -0.29, 0.34)
	_tree(-0.74, 0.84, 0.15)
	_tree(0.68, 0.84, 0.15)

static func _temple(c: Color, n: int) -> void:
	_box(-0.8, 0.66, 0.72, 0.76, c.lightened(0.3))
	_box(-0.74, 0.58, 0.66, 0.67, c.lightened(0.2))
	_block(-0.68, 0.02, 0.6, 0.6, 0.14, c.darkened(0.25))
	var a := []
	for i in n:
		var x := lerpf(-0.68, 0.6, (i + 0.5) / n)
		a.append_array([x, 0.04, x, 0.59])
	_ml(a, INK, 0.13)
	_ml(a, c.lightened(0.35), 0.09)
	_box(-0.74, -0.08, 0.66, 0.05, c.lightened(0.15))

static func _museum() -> void:
	_base(STONE)
	var c := _vary([SAND, STONE, CREAM])
	_temple(c, 6)
	_p([-0.76, -0.08, -0.04, -0.46, 0.68, -0.08], c.lightened(0.25))
	_p([-0.5, -0.12, -0.04, -0.36, 0.42, -0.12], _vary([TILE, COPPER, SLATE]), false)
	_dot(-0.04, -0.2, 0.06, GOLD)
	_box(-0.46, 0.12, -0.3, 0.52, RED, false)
	_box(0.22, 0.12, 0.38, 0.52, Color("3f7fa8"), false)

static func _theatre() -> void:
	_base(STONE)
	var c := _vary([Color("f3d9a4"), CREAM, Color("eec9b0")])
	var rf := _vary([COPPER, TILE, SLATE])
	_prof(0.02, 0.0, 0.42, 0.62, [1, 0, 1, 0.3, 0.8, 0.62, 0.45, 0.8, 0.14, 0.86, 0.12, 1.0, 0, 1.12], rf)
	_temple(c, 5)
	_box(-0.68, -0.2, 0.6, -0.06, c.lightened(0.2))
	# comedy and tragedy
	for s: float in [-1.0, 1.0]:
		var x := -0.04 + s * 0.17
		_p([x - 0.14, -0.32, x + 0.14, -0.32, x + 0.12, -0.12, x, -0.02, x - 0.12, -0.12], GOLD if s < 0 else WHITE)
		_ml([x - 0.08, -0.23, x - 0.03, -0.23, x + 0.03, -0.23, x + 0.08, -0.23], INK, 0.03)
		_l([x - 0.06, -0.12, x, -0.12 - s * 0.03, x + 0.06, -0.12], INK, 0.025)

static func _station() -> void:
	_base(STONE)
	var c := _vary([SAND, BRICK, CREAM])
	_block(-0.85, 0.16, 0.74, 0.62, 0.14, c)
	_roof(-0.88, 0.77, 0.16, 0.14, 0.13, SLATE)
	_arches(-0.84, 0.73, 0.54, 0.12, 0.27, 9)
	_p([-0.4, 0.64, -0.4, 0.0, -0.33, -0.18, -0.2, -0.3, -0.04, -0.34, 0.12, -0.3, 0.25, -0.18, 0.32, 0.0, 0.32, 0.64], c.lightened(0.15))
	_arch(-0.04, 0.6, 0.54, 0.78, Color("8fc3d6"), 0.022)
	_ml([-0.22, -0.08, -0.22, 0.6, -0.04, -0.17, -0.04, 0.6, 0.14, -0.08, 0.14, 0.6, -0.3, 0.2, 0.22, 0.2], INK, 0.018)
	_box(-0.18, -0.5, 0.1, -0.24, c)
	_clock(-0.04, -0.37, 0.1)
	# little train in front
	_box(-0.62, 0.62, 0.34, 0.84, RED)
	_p([0.34, 0.62, 0.52, 0.68, 0.6, 0.84, 0.34, 0.84], RED.lightened(0.1))
	_wins(-0.6, 0.66, 0.34, 0.74, 7, 1, 0.085, 0.075, Color("bfe3ee"))
	_l([-0.62, 0.79, 0.57, 0.79], GOLD, 0.03)

static func _stadium() -> void:
	_base(STONE, 0.98, 0.62, 0.3)
	var col := _vary([Color("3f7fb8"), RED, Color("e29a2f"), Color("4b9b62")])
	var a := []
	for i in 21:
		a.append_array([cos(PI * i / 20) * 0.92, 0.5 + sin(PI * i / 20) * 0.32])
	_p(a + [-0.92, 0.1, 0.92, 0.1], WHITE.darkened(0.08))
	for i in 15:
		var t := PI * (i + 0.5) / 15
		_l([cos(t) * 0.92, 0.12 + sin(t) * 0.32, cos(t) * 0.92, 0.47 + sin(t) * 0.32], col, 0.05)
	_ell(0, 0.1, 0.94, 0.36, col)
	_ell(0, 0.1, 0.84, 0.3, WHITE, false)
	_ell(0, 0.13, 0.66, 0.22, col.lightened(0.35), false)
	_ell(0, 0.15, 0.5, 0.15, Color("6db04f"), false)
	_l([0, 0.0, 0, 0.3], WHITE, 0.014)
	for x: float in [-0.7, 0.7]:
		_l([x, -0.1, x, -0.62], INK, 0.045)
		_box(x - 0.13, -0.74, x + 0.13, -0.58, Color("fff3b8"))

static func _monument() -> void:
	_base(STONE)
	var b := _vary([Color("6f9c86"), Color("a87846"), Color("8a8f98")])
	_p([-0.5, 0.78, -0.42, 0.66, 0.42, 0.66, 0.5, 0.78], STONE.lightened(0.25))
	_block(-0.28, 0.02, 0.2, 0.68, 0.12, STONE)
	_box(-0.18, 0.2, 0.1, 0.42, GOLD, false)
	_box(-0.33, -0.05, 0.26, 0.05, STONE.lightened(0.3))
	# figure in a cloak, arm raised
	_limb([0.02, -0.56, 0.08, 0.2, -0.76, 0.06, 0.3, -0.96, 0.045], b)
	_p([-0.2, -0.04, -0.15, -0.5, -0.1, -0.66, 0.08, -0.66, 0.14, -0.5, 0.2, -0.04], b)
	_l([-0.02, -0.6, -0.05, -0.08], b.darkened(0.3), 0.025)
	_dot(-0.01, -0.78, 0.13, b.lightened(0.12), true)
	for x: float in [-0.62, 0.62]:
		_dot(x, 0.68, 0.09, RED, true)
		_dot(x + 0.09, 0.73, 0.07, GOLD, true)

static func _synagogue() -> void:
	_base()
	var c := _vary([Color("f0d5a2"), CREAM, Color("e9bf95")])
	_block(-0.62, 0.0, 0.52, 0.68, 0.16, c)
	_prof(0.02, -0.06, 0.32, 0.55, [1, 0, 1, 0.22, 0.85, 0.55, 0.5, 0.8, 0.0, 1.0], COPPER)
	_dot(0.02, -0.65, 0.04, GOLD, true)
	_p([-0.62, 0.02, -0.62, -0.1, -0.4, -0.12, -0.28, -0.3, -0.05, -0.36, 0.18, -0.3, 0.3, -0.12, 0.52, -0.1, 0.52, 0.02], c.lightened(0.2))
	_arches(-0.58, -0.24, 0.52, 0.12, 0.42, 2)
	_arches(0.14, 0.48, 0.52, 0.12, 0.42, 2)
	_dot(-0.05, 0.08, 0.17, Color("6fa3c4"))
	for s: float in [1.0, -1.0]:
		_l([-0.05, 0.08 - s * 0.14, 0.07, 0.08 + s * 0.07, -0.17, 0.08 + s * 0.07, -0.05, 0.08 - s * 0.14], WHITE, 0.028)
	_arch(-0.05, 0.7, 0.2, 0.34, Color("7a4a30"), 0.022)

static func _university() -> void:
	_base()
	var c := _vary([BRICK, SAND, CREAM])
	_block(-0.84, 0.1, 0.74, 0.66, 0.14, c)
	_roof(-0.87, 0.77, 0.1, 0.14, 0.18, SLATE)
	_arches(-0.82, -0.26, 0.34, 0.08, 0.17, 4)
	_arches(0.18, 0.72, 0.34, 0.08, 0.17, 4)
	_arches(-0.82, -0.26, 0.62, 0.08, 0.19, 4)
	_arches(0.18, 0.72, 0.62, 0.08, 0.19, 4)
	_block(-0.24, -0.4, 0.16, 0.7, 0.12, c)
	_clock(-0.04, -0.2, 0.11)
	_arches(-0.2, 0.12, 0.26, 0.09, 0.28, 2)
	_arch(-0.04, 0.7, 0.18, 0.34, INK)
	_helm(0.02, -0.43, 0.24, 0.6, COPPER)
	# open book in front
	_p([0.36, 0.76, 0.5, 0.7, 0.64, 0.76, 0.64, 0.92, 0.5, 0.86, 0.36, 0.92], WHITE)
	_l([0.5, 0.71, 0.5, 0.86], INK, 0.02)

static func _mall() -> void:
	_base(STONE)
	var c := _vary([Color("ef8d5a"), Color("5aa7b8"), Color("e7b13e"), Color("c96a86")])
	_block(-0.8, -0.05, 0.68, 0.68, 0.18, WHITE.darkened(0.05))
	_box(-0.8, -0.05, 0.68, 0.14, c)
	_box(-0.72, 0.4, 0.6, 0.68, Color("9fd3e0"))
	_ml([-0.5, 0.4, -0.5, 0.68, -0.28, 0.4, -0.28, 0.68, 0.16, 0.4, 0.16, 0.68, 0.38, 0.4, 0.38, 0.68], INK, 0.018)
	for i in 10:
		var x := -0.76 + i * 0.14
		_p([x, 0.24, x + 0.14, 0.24, x + 0.14, 0.38, x + 0.07, 0.42, x, 0.38], c if i % 2 == 0 else WHITE, false, 0.014)
	# giant shopping bag on the roof
	_l([-0.17, -0.4, -0.15, -0.62, -0.04, -0.68, 0.07, -0.62, 0.09, -0.4], INK, 0.045)
	_p([-0.28, -0.44, 0.2, -0.44, 0.26, 0.06, -0.34, 0.06], GOLD)
	_p([-0.04, -0.06, -0.16, -0.2, -0.11, -0.28, -0.04, -0.23, 0.03, -0.28, 0.08, -0.2], RED, false)

static func _zoo() -> void:
	_base()
	_tree(0.7, 0.5, 0.26)
	_tree(-0.8, 0.52, 0.22)
	# elephant and giraffe
	var e := _vary([Color("9aa6b5"), Color("a9a2b0")])
	var g := Color("f0bf55")
	_limb([-0.42, 0.5, 0.05, -0.42, 0.2, 0.06], g.darkened(0.15))
	_limb([-0.62, 0.5, 0.05, -0.6, 0.2, 0.06], g.darkened(0.15))
	_limb([-0.68, 0.1, 0.12, -0.5, 0.08, 0.15, -0.36, 0.0, 0.12, -0.3, -0.4, 0.075, -0.28, -0.8, 0.065], g)
	_limb([-0.32, -0.86, 0.09, -0.2, -0.82, 0.08, -0.06, -0.76, 0.055], g)
	_ml([-0.34, -0.92, -0.36, -1.06, -0.27, -0.93, -0.26, -1.07], INK, 0.03)
	for q: Array in [[-0.6, 0.06], [-0.46, 0.12], [-0.36, -0.08], [-0.32, -0.3], [-0.3, -0.52], [-0.5, 0.0]]:
		_dot(q[0], q[1], 0.038, Color("b4692c"), false, 0.0)
	_dot(-0.22, -0.86, 0.02, INK, false, 0.0)
	for x: float in [0.02, 0.2, 0.42]:
		_box(x, 0.3, x + 0.14, 0.7, e.darkened(0.12))
	_ell(0.28, 0.18, 0.38, 0.29, e)
	_limb([-0.18, 0.1, 0.1, -0.26, 0.32, 0.075, -0.24, 0.52, 0.055, -0.36, 0.58, 0.04], e)
	_dot(-0.04, 0.02, 0.22, e, true)
	_ell(0.12, 0.02, 0.13, 0.2, e.lightened(0.15))
	_dot(-0.12, -0.03, 0.025, INK, false, 0.0)
	_box(-0.86, 0.62, 0.86, 0.69, Color("b98450"))
	_wins(-0.86, 0.56, 0.86, 0.84, 9, 1, 0.06, 0.26, Color("8b5a35"))

static func _fountain() -> void:
	_base(STONE)
	var w := Color("8fd0e6")
	var b := STONE.lightened(0.15)
	_ell(0, 0.62, 0.78, 0.24, b.darkened(0.25))
	_ell(0, 0.52, 0.78, 0.24, b)
	_ell(0, 0.52, 0.68, 0.18, w, false)
	_prof(0, 0.54, 0.12, 0.6, [1.2, 0, 0.6, 0.2, 0.5, 0.8, 1.0, 1.0], b)
	_prof(0, 0.12, 0.42, 0.16, [0.25, 0, 0.8, 0.4, 1.0, 1.0], b)
	_ell(0, -0.04, 0.42, 0.11, w)
	_prof(0, -0.04, 0.08, 0.36, [1.2, 0, 0.5, 0.4, 0.9, 1.0], b)
	_ell(0, -0.4, 0.2, 0.06, w)
	for s: float in [-1.0, 1.0]:
		for k: Array in [[0.0, -0.44, 0.15, -0.42, 0.42], [0.0, -0.44, 0.33, -0.06, 0.34], [0.28, -0.08, 0.58, 0.48, 0.2]]:
			var a := []   # x0, y0, x1, y1, hop
			for i in 11:
				var t := i / 10.0
				a.append_array([lerpf(k[0], k[2], t) * s, lerpf(k[1], k[3], t * t) - k[4] * 4.0 * t * (1.0 - t)])
			_l(a, Color("4f9dbd"), 0.065)
			_l(a, WHITE, 0.035)

static func _tower() -> void:
	_base()
	var c := _vary([Color("9fb7c6"), SAND, Color("d8a27c"), Color("a9c2b4")])
	_block(-0.55, 0.42, 0.42, 0.7, 0.16, STONE)
	_block(-0.32, -0.75, 0.16, 0.46, 0.18, c)
	_wins(-0.31, -0.7, 0.15, 0.4, 5, 9, 0.06, 0.08, Color("4d6a80"))
	_wins(-0.31, -0.7, 0.15, 0.4, 5, 9, 0.02, 0.08, Color("d8eef5"))
	_block(-0.2, -0.92, 0.06, -0.76, 0.1, c)
	_l([-0.02, -0.96, -0.02, -1.4], INK, 0.035)
	_dot(-0.02, -1.4, 0.035, RED, true)
	_box(-0.18, 0.5, 0.04, 0.7, GLASS, false)
	_tree(-0.68, 0.74, 0.16)
	_tree(0.68, 0.72, 0.18)

# ---------------------------------------------------------------- circuit
static func _grandstand() -> void:
	_base(STONE)
	var roof := _vary([RED, Color("3f7fb8"), Color("e29a2f")])
	_p([0.76, -0.3, 0.94, -0.36, 0.94, 0.56, 0.86, 0.66], STONE.darkened(0.35))
	_p([-0.76, -0.3, 0.76, -0.3, 0.86, 0.66, -0.86, 0.66], STONE.darkened(0.1))
	var cols := [RED, GOLD, Color("3f7fb8"), WHITE, Color("5aa05a"), Color("ef8d5a")]
	for row in 5:
		var y := -0.14 + row * 0.165
		var hw := 0.74 + row * 0.024
		_l([-hw - 0.02, y + 0.06, hw + 0.02, y + 0.06], STONE.darkened(0.4), 0.03)
		var body := {}
		var heads := []
		for i in 13:
			var x := lerpf(-hw, hw, (i + 0.5) / 13) + _g.randf_range(-0.012, 0.012)
			var up := _g.randf_range(0.0, 0.03)
			var k := _g.randi() % cols.size()
			if not body.has(k):
				body[k] = []
			body[k].append_array([x, y + 0.05, x, y - 0.045 - up])
			heads.append_array([x, y - 0.045 - up, x, y - 0.115 - up])
		for k: int in body:
			_ml(body[k], cols[k], 0.09)
		_ml(heads, Color("f0bf94"), 0.06)
	_ml([-0.72, -0.62, -0.76, 0.0, 0.72, -0.62, 0.76, 0.0], INK, 0.04)
	_p([-0.9, -0.46, -0.76, -0.72, 0.82, -0.72, 0.94, -0.46], roof)
	for i in 5:
		var x := -0.9 + i * 0.368
		_p([x, -0.46, lerpf(-0.76, 0.82, i / 5.0), -0.72, lerpf(-0.76, 0.82, (i + 0.5) / 5.0), -0.72, x + 0.184, -0.46], WHITE, false, 0.0)
	_box(-0.92, -0.48, 0.96, -0.4, roof.darkened(0.15))
	_box(-0.9, 0.62, 0.9, 0.78, WHITE)
	for i in 6:
		_box(-0.9 + i * 0.3, 0.62, -0.75 + i * 0.3, 0.78, RED, false, 0.0)
	for x: float in [-0.7, 0.05, 0.74]:
		_flag(x, -0.7, 0.28)

static func _pit_building() -> void:
	_base(STONE)
	var c := _vary([Color("3f7fb8"), RED, Color("e29a2f")])
	_block(-0.86, 0.04, 0.72, 0.68, 0.16, WHITE.darkened(0.04))
	_box(-0.86, 0.04, 0.72, 0.24, Color("8fc3d6"))
	_wins(-0.86, 0.04, 0.72, 0.24, 9, 1, 0.018, 0.2, INK)
	_l([-0.86, 0.28, 0.72, 0.28], c, 0.06)
	for i in 5:
		var x := -0.8 + i * 0.3
		_box(x, 0.38, x + 0.24, 0.69, INK if i % 2 == 0 else Color("6b7078"), false)
		_box(x, 0.34, x + 0.24, 0.41, [RED, GOLD, COPPER, Color("ef8d5a"), Color("3f7fb8")][i], false, 0.014)
	# control tower
	_block(0.3, -0.42, 0.62, 0.04, 0.14, WHITE)
	_box(0.25, -0.5, 0.67, -0.28, Color("8fc3d6"))
	_ml([0.39, -0.5, 0.39, -0.28, 0.53, -0.5, 0.53, -0.28], INK, 0.018)
	_block(0.21, -0.58, 0.71, -0.49, 0.14, c)
	_l([0.55, -0.62, 0.55, -0.9], INK, 0.03)
	for i in 3:
		_flag(-0.76 + i * 0.32, 0.02, 0.32)
	# car in front, tyres
	_p([-0.5, 0.86, -0.48, 0.78, -0.3, 0.76, -0.22, 0.68, -0.08, 0.68, -0.02, 0.77, 0.14, 0.8, 0.16, 0.86], RED)
	_dot(-0.35, 0.86, 0.065, INK, true)
	_dot(0.02, 0.86, 0.065, INK, true)
	for q: Array in [[0.5, 0.82], [0.64, 0.8], [0.57, 0.72]]:
		_dot(q[0], q[1], 0.07, Color("3b3b42"), true)
		_dot(q[0], q[1], 0.028, GOLD, false, 0.0)

static func _paddock() -> void:
	_base(STONE)
	var cols := [RED, Color("3f7fb8"), GOLD, COPPER]
	var o := _g.randi() % 4
	for i in 2:
		# motorhome trucks
		var x := -0.82 + i * 0.82
		var c: Color = cols[(o + i) % 4]
		_block(x, -0.28, x + 0.6, 0.12, 0.14, c)
		_l([x, -0.02, x + 0.6, -0.02], WHITE, 0.07)
		_dot(x + 0.14, 0.13, 0.07, INK, true)
		_dot(x + 0.46, 0.13, 0.07, INK, true)
	for i in 3:
		# team tents
		var x := -0.6 + i * 0.58
		var c: Color = cols[(o + i + 2) % 4]
		_box(x - 0.2, 0.36, x + 0.2, 0.7, c.darkened(0.45))
		_ml([x - 0.19, 0.36, x - 0.19, 0.72, x + 0.19, 0.36, x + 0.19, 0.72], WHITE, 0.04)
		_p([x - 0.27, 0.4, x, 0.06, x + 0.27, 0.4], c)
		_p([x - 0.1, 0.4, x, 0.06, x + 0.1, 0.4], WHITE, false, 0.014)
		_dot(x, 0.05, 0.03, GOLD, true)

static func _forest() -> void:
	_base(Color("7da35a"), 0.98, 0.62, 0.32)
	var spots := []
	for row in 5:
		var n: int = [3, 4, 5, 4, 3][row]
		for i in n:
			spots.append([lerpf(-0.8, 0.8, (i + 0.5) / n) * [0.8, 0.95, 1.0, 0.95, 0.8][row] + _g.randf_range(-0.06, 0.06), 0.26 + row * 0.14 + _g.randf_range(-0.03, 0.03)])
	for q: Array in spots:
		var c := FIR.lerp(Color("2c5c46"), _g.randf())
		_fir(q[0], q[1], _g.randf_range(0.52, 0.74), c)

static func _start_gantry() -> void:
	_base(STONE)
	_p([-0.62, 0.86, -0.5, 0.52, 0.5, 0.52, 0.62, 0.86], Color("4a4e57"))
	for j in 2:
		for i in 10:
			_box(-0.54 + i * 0.108, 0.64 + j * 0.055, -0.432 + i * 0.108, 0.695 + j * 0.055, WHITE if (i + j) % 2 == 0 else INK, false, 0.0)
	for x: float in [-0.76, 0.64]:
		_block(x, -0.36, x + 0.1, 0.72, 0.05, RED)
		for i in 4:
			_box(x, -0.2 + i * 0.24, x + 0.1, -0.08 + i * 0.24, WHITE, false, 0.0)
	_block(-0.82, -0.7, 0.78, -0.3, 0.08, INK.lightened(0.1))
	for j in 3:
		for i in 16:
			if (i + j) % 2 == 0:
				_box(-0.8 + i * 0.0975, -0.68 + j * 0.055, -0.7025 + i * 0.0975, -0.625 + j * 0.055, WHITE, false, 0.0)
	for i in 5:
		_dot(-0.42 + i * 0.2, -0.41, 0.075, RED if i < 3 else Color("63c25a"))
		_dot(-0.44 + i * 0.2, -0.435, 0.02, WHITE, false, 0.0)
	_flag(-0.7, -0.72, 0.32)
	_flag(0.66, -0.72, 0.32)

static func _ferris_wheel() -> void:
	_base()
	var cy := -0.3
	var cols := [RED, GOLD, Color("3f9fb8"), Color("5aa05a"), Color("ef8d5a"), Color("c96a86")]
	var o := _g.randi() % 6
	_p([-0.08, cy, 0.08, cy, 0.52, 0.72, 0.4, 0.72, 0, cy + 0.16, -0.4, 0.72, -0.52, 0.72], WHITE.darkened(0.1))
	var ring := []
	var inner := []
	var sp := []
	for i in 37:
		ring.append_array([cos(TAU * i / 36) * 0.8, cy + sin(TAU * i / 36) * 0.8])
		inner.append_array([cos(TAU * i / 36) * 0.66, cy + sin(TAU * i / 36) * 0.66])
	for i in 12:
		sp.append_array([0, cy, cos(TAU * i / 12) * 0.8, cy + sin(TAU * i / 12) * 0.8])
	_ml(sp, INK, 0.04)
	_ml(sp, WHITE, 0.02)
	_l(ring, INK, 0.1)
	_l(ring, RED, 0.06)
	_l(inner, INK, 0.055)
	_l(inner, WHITE, 0.03)
	for i in 12:
		var x := cos(TAU * i / 12) * 0.8
		var y := cy + sin(TAU * i / 12) * 0.8 + 0.07
		_p([x - 0.09, y - 0.02, x + 0.09, y - 0.02, x + 0.06, y + 0.09, x - 0.06, y + 0.09], cols[(i + o) % 6])
		_p([x - 0.1, y - 0.03, x, y - 0.12, x + 0.1, y - 0.03], WHITE)
	_dot(0, cy, 0.1, GOLD, true)
	_block(-0.24, 0.6, 0.2, 0.78, 0.1, cols[(o + 1) % 6])
