extends RefCounted
## Jumps, gaps and overpasses. tracks.gd adds them to every track; the draw functions paint them.
## jumps: {kind, pos (lip, centre), dir, gap (hole length in px), off (sideways), w (ramp or plank width), i (index), after (samples to clear it)}
##   plank also has style: "straight" | "diagonal" (off -> off2) | "twin" (two thin ones at +-off) | "slide" (moves sideways)
##   kind: "gap" = jump the hole, "ramp" = just for fun, "plank" = narrow ruler across a long hole, "bumps" = pencils across the road
## over: {} or {from, to, mid, under} centreline index range of the bridge deck, and the index passing underneath
const RAMP = 90.0
const GAP = 110.0
const PLANKS = {   # style: [hole length, plank width, off, off2]
	"straight": [310.0, 116.0, 50.0, 50.0], "diagonal": [280.0, 140.0, -34.0, 34.0],
	"twin": [260.0, 94.0, 66.0, 66.0], "slide": [240.0, 136.0, 0.0, 0.0]}
const SLIDE = 62.0   # how far a sliding plank moves
const BUMPS = [0.0, 95.0, 190.0]
const DECK = 15       # samples each side of the crossing
const WOOD = {
	breakfast = ["d9a066", "8a5a2b", "fff3d6"], workshop = ["9aa3b0", "4a505a", "ffd23c"], christmas = ["c98744", "7a4a22", "ffffff"],
	desk = ["f0d264", "9c7c1e", "2b2f3a"], garden = ["b98d5a", "6b4a2a", "f7e6bf"], darkroom = ["8c7a70", "3a2c28", "f3d9bd"],
	kids = ["ff9f45", "a3541a", "ffffff"], bath = ["e3b57c", "8a5a32", "ffffff"], pool = ["c9793f", "5e2a12", "ffe6a8"], map = ["f2b632", "4a4e57", "2b2f38"]}

static func _dir(pts: PackedVector2Array, k: int) -> Vector2:
	var m := pts.size()
	return (pts[posmod(k + 1, m)] - pts[posmod(k - 1, m)]).normalized()

static func _near(a: int, b: int, m: int) -> int:
	var d := absi(posmod(a, m) - posmod(b, m))
	return mini(d, m - d)

## Last step of building a track, see tracks.gd: needs t.over, t.cuts, t.items and everything that lies about.
static func add_jumps(t: Dictionary) -> void:
	var pts: PackedVector2Array = t.pts
	var m := pts.size()
	if not t.over.is_empty():
		for mid in [t.over.mid, t.over.under]:
			_clean(t, mid, DECK + 5)
	var circuit: bool = t.get("map", {}).get("style", "") == "circuit"
	var city: bool = t.get("map", {}).get("style", "") == "city"
	var want: Array = ["ramp", "bumps"] if circuit else (["plank", "plank", "ramp", "bumps"] if city else ["plank", "gap", "plank", "bumps", "ramp"])
	var styles: Array = PLANKS.keys()
	var first := absi(String(t.name).hash()) % 4
	var made := 0
	t.jumps = []
	var cand: Array = []
	for k in range(30, m - 44):
		var ok := true
		for it in t.items:
			ok = ok and _near(k + 5, it, m) > 13
		for c in t.get("cuts", []):   # leave the mouths of a shortcut alone
			ok = ok and _near(k + 6, c.i, m) > 20 and _near(k + 6, c.i + c.n, m) > 20
		if ok and not t.over.is_empty():
			ok = _near(k, t.over.mid, m) > 44 and _near(k, t.over.under, m) > 44
		if not ok: continue
		var d := _dir(pts, k)
		var s := minf(d.dot(_dir(pts, k - 9)), minf(d.dot(_dir(pts, k + 12)), d.dot(_dir(pts, k + 24))))
		if s > 0.93: cand.append([k, s])
	cand.sort_custom(func(a, b): return a[1] > b[1])
	for kind: String in want:
		for c in cand:
			var k: int = c[0]
			var free := true
			for j in t.jumps:
				free = free and _near(k, j.i, m) > m / 7
			if not free: continue
			var side := 1.0 if k % 2 == 0 else -1.0
			var style: String = styles[(first + made * 3) % 4] if kind == "plank" else ""
			if kind == "plank": made += 1
			var pl: Array = PLANKS.get(style, [0.0, 0.0, 0.0, 0.0])
			var gap: float = GAP if kind == "gap" else pl[0]
			t.jumps.append({"kind": kind, "i": k, "pos": pts[k], "dir": _dir(pts, k), "gap": gap, "after": 5 + int(maxf(gap, 60.0) / 20.0),
				"style": style, "seed": k,
				"off": side * (48.0 if kind == "ramp" else pl[2]), "off2": side * pl[3],
				"w": {"ramp": 124.0, "plank": pl[1]}.get(kind, float(t.width) - 12.0)})
			_clean(t, k + 8, 20)
			break

## Take puddles, item rows and things lying on the road out of the way.
static func _clean(t: Dictionary, k: int, reach: int) -> void:
	var pts: PackedVector2Array = t.pts
	var m := pts.size()
	t.items = t.items.filter(func(it): return _near(it, k, m) > reach)
	t.puddles = t.puddles.filter(func(p): return p.pos.distance_to(pts[posmod(k, m)]) > reach * 20.0 + 40.0)
	t.obstacles = t.obstacles.filter(func(o):
		if o.a.distance_to(pts[posmod(k, m)]) > reach * 20.0 + 40.0: return true
		for s in range(-reach - 2, reach + 3):
			if o.a.distance_to(pts[posmod(k + s, m)]) < float(t.width) * 0.5 + float(o.r): return false
		return true)

## Where the road crosses over itself, {} if it does not.
static func crossing(pts: PackedVector2Array) -> Dictionary:
	var m := pts.size()
	for i in range(0, m, 2):
		for j in range(i + 40, m - 2, 2):
			if pts[i].distance_squared_to(pts[j]) > 1700.0 or _near(i, j, m) < 40: continue
			if Geometry2D.segment_intersects_segment(pts[i], pts[(i + 2) % m], pts[j], pts[(j + 2) % m]) != null:
				return {"mid": j, "under": i, "from": j - DECK, "to": j + DECK}
	return {}

static func on_deck(t: Dictionary, k: int) -> bool:
	return not t.over.is_empty() and _near(k, t.over.mid, t.pts.size()) <= DECK

## Sideways centres of the plank(s) at distance x into the hole. y grows to the right of the driving direction.
static func plank_lanes(j: Dictionary, x: float, time: float) -> Array:
	var f := clampf(x / float(j.gap), 0.0, 1.0)
	match j.style:
		"twin": return [-absf(j.off), absf(j.off)]
		"slide": return [sin(time * 1.5 + j.seed) * SLIDE]
	return [lerpf(j.off, j.off2, f)]

# ---------------------------------------------------------------- drawing
## Uneven hole: you look down at the floor (or water) far below.
static func _hole(ci: CanvasItem, t: Dictionary, j: Dictionary, h: float, pal: Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = j.seed
	var near := PackedVector2Array()
	var far := PackedVector2Array()
	var sides := 34.0
	var y := -h - sides
	var k := 0
	while y <= h + sides + 1.0:   # straight on the road, ragged outside it
		var out := absf(y) > h - 8.0
		near.append(Vector2(rng.randf_range(10, 34) if out else 0.0, y))
		far.append(Vector2(j.gap - (rng.randf_range(10, 34) if out else rng.randf_range(0, 7)), y))
		y += 15.0
		k += 1
	var poly := near.duplicate()
	var back := far.duplicate()
	back.reverse()
	poly.append_array(back)
	var rim := PackedVector2Array(poly)
	rim.append(poly[0])
	var deep: Color = {"garden": Color("2f6f9e"), "map": Color("2b3038"), "darkroom": Color("0b0706"), "kids": Color("5b3f28"), "bath": Color("173f54"), "pool": Color("1d1612"), "christmas": Color("2a1712")}.get(t.theme, Color("35261d"))
	ci.draw_colored_polygon(poly, deep)
	if t.theme == "garden":        # ditch with water
		for q in 7: ci.draw_arc(Vector2(rng.randf_range(40, j.gap - 40), rng.randf_range(-h, h)), 13.0, PI * 1.15, PI * 1.85, 8, Color("8fd0f0"), 4.0)
	elif t.theme == "map":         # road works: pipes and earth
		ci.draw_line(Vector2(j.gap * 0.62, -h - 14), Vector2(j.gap * 0.62, h + 14), Color("6a7686"), 26.0)
		ci.draw_line(Vector2(j.gap * 0.62 - 6, -h - 14), Vector2(j.gap * 0.62 - 6, h + 14), Color("93a1b3"), 7.0)
		for q in 16: ci.draw_circle(Vector2(rng.randf_range(34, j.gap - 24), rng.randf_range(-h, h)), rng.randf_range(4, 11), Color("5a4636"))
	elif t.theme == "bath":        # broken tiles: a dripping copper pipe under the floor
		for q in 5: ci.draw_arc(Vector2(rng.randf_range(34, j.gap - 30), rng.randf_range(-h, h)), 15.0, PI * 1.15, PI * 1.85, 8, Color("5fb8dc"), 4.0)
		var px: float = j.gap * 0.6
		ci.draw_line(Vector2(px, -h - 12), Vector2(px, h + 12), Color("6e3517"), 32.0)
		ci.draw_line(Vector2(px - 3, -h - 12), Vector2(px - 3, h + 12), Color("c9733c"), 22.0)
		ci.draw_line(Vector2(px - 8, -h - 12), Vector2(px - 8, h + 12), Color("f3b583"), 6.0)
		for jy: float in [-h * 0.55, h * 0.4]:
			ci.draw_line(Vector2(px, jy - 13), Vector2(px, jy + 13), Color("6e3517"), 42.0)
			ci.draw_line(Vector2(px - 2, jy - 9), Vector2(px - 2, jy + 9), Color("dd8a50"), 34.0)
		for q in 9: ci.draw_circle(Vector2(rng.randf_range(30, j.gap - 24), rng.randf_range(-h, h)), rng.randf_range(4, 9), Color("8fdcf7"))
	elif t.theme == "pool":        # torn cloth: the wooden gutter with lost balls
		var gx: float = j.gap * 0.55
		ci.draw_rect(Rect2(gx - 36, -h - 8, 72, 2 * h + 16), Color("5a3018"))
		ci.draw_rect(Rect2(gx - 27, -h - 8, 54, 2 * h + 16), Color("371b0d"))
		for x in [gx - 36, gx + 36]: ci.draw_line(Vector2(x, -h - 8), Vector2(x, h + 8), Color("8a5230"), 6.0)
		for q in 3:
			var bp := Vector2(gx, -h * 0.72 + q * h * 0.66)
			ci.draw_circle(bp, 23.0, Color(["c98f1a", "a32626", "4a2c78"][q]))
			ci.draw_circle(bp + Vector2(-2, -3), 10.0, Color("d8d0c0"))
			ci.draw_circle(bp + Vector2(-9, -11), 4.0, Color(1, 1, 1, 0.6))
	else:                          # floorboards a long way down, small and dim
		for q in int(j.gap / 30.0):
			ci.draw_line(Vector2(20 + q * 30, -h), Vector2(20 + q * 30, h), deep.lightened(0.09), 3.0)
	var shade := near.duplicate()  # shadow of the near edge falls into the hole
	for q in range(near.size() - 1, -1, -1): shade.append(near[q] + Vector2(30, 0))
	ci.draw_colored_polygon(shade, Color(0, 0, 0, 0.45))
	ci.draw_polyline(rim, Color(pal[1]).darkened(0.2), 7.0)
	ci.draw_polyline(rim, Color(pal[1]).lightened(0.15), 2.5)

static func draw_jumps(ci: CanvasItem, t: Dictionary) -> void:
	var pal: Array = WOOD.get(t.theme, WOOD.breakfast)
	var half := float(t.width) * 0.5
	for j in t.jumps:
		ci.draw_set_transform(j.pos, (j.dir as Vector2).angle())
		if j.kind == "bumps":
			for x: float in BUMPS: _stick(ci, t.theme, x, half - 4.0, pal)
			continue
		if j.gap > 0.0:   # a hole: dark, with a lit far edge
			_hole(ci, t, j, half + 4.0, pal)
		if j.kind == "plank":
			if j.style != "slide": _planks(ci, t, j, 0.0, pal)
			continue
		var w: float = j.w
		var y: float = j.off - w * 0.5
		ci.draw_rect(Rect2(-RAMP + 8, y + 9, RAMP + 6, w + 4), Color(0, 0, 0, 0.3))
		for s in 6:       # gets lighter towards the lip
			ci.draw_rect(Rect2(-RAMP + s * 15, y, 15.5, w), Color(pal[0]).darkened(0.32 - s * 0.055))
		for s in 2:
			var x := -RAMP + 14 + s * 34
			var c: float = j.off
			ci.draw_polyline(PackedVector2Array([Vector2(x, c - 32), Vector2(x + 24, c), Vector2(x, c + 32)]), Color(pal[2]), 11.0)
		ci.draw_rect(Rect2(-7, y, 7, w), Color(pal[2]))
		ci.draw_rect(Rect2(-RAMP, y, RAMP, w), Color(pal[1]), false, 5.0)
	ci.draw_set_transform(Vector2.ZERO)

static func _strip(t: Dictionary, half: float, grow := 0) -> PackedVector2Array:
	var pts: PackedVector2Array = t.pts
	var l := PackedVector2Array()
	var r := PackedVector2Array()
	for k in range(t.over.from - grow, t.over.to + grow + 1):
		var p := pts[posmod(k, pts.size())]
		var nn := _dir(pts, k).orthogonal() * half
		l.append(p + nn)
		r.append(p - nn)
	r.reverse()
	l.append_array(r)
	return l

static func draw_deck_shadow(ci: CanvasItem, t: Dictionary) -> void:
	if t.over.is_empty(): return
	ci.draw_set_transform(Vector2(26, 40))
	ci.draw_colored_polygon(_strip(t, float(t.width) * 0.5 + 14.0), Color(0, 0, 0, 0.38))
	ci.draw_set_transform(Vector2.ZERO)

static func draw_deck(ci: CanvasItem, t: Dictionary) -> void:
	if t.over.is_empty(): return
	var pal: Array = WOOD.get(t.theme, WOOD.breakfast)
	var pts: PackedVector2Array = t.pts
	var m := pts.size()
	var half := float(t.width) * 0.5
	ci.draw_colored_polygon(_strip(t, half + 12.0), Color(pal[1]))
	for k in range(t.over.from, t.over.to):   # planks
		var a := pts[posmod(k, m)]
		var b := pts[posmod(k + 1, m)]
		var na := _dir(pts, k).orthogonal() * (half - 2.0)
		var nb := _dir(pts, k + 1).orthogonal() * (half - 2.0)
		var rise := 1.0 - absf(k - t.over.mid) / float(DECK)
		ci.draw_colored_polygon(PackedVector2Array([a + na, b + nb, b - nb, a - na]), Color(pal[0]).darkened(0.30 - rise * 0.2 + (0.05 if k % 2 else 0.0)))
	for s in [1.0, -1.0]:                      # railings with posts
		var line := PackedVector2Array()
		for k in range(t.over.from, t.over.to + 1):
			line.append(pts[posmod(k, m)] + _dir(pts, k).orthogonal() * (half + 3.0) * s)
		ci.draw_polyline(line, Color(pal[1]).darkened(0.3), 17.0)
		ci.draw_polyline(line, Color(pal[2]), 8.0)
		for k in range(0, line.size(), 3):
			ci.draw_circle(line[k], 10.0, Color(pal[1]))
			ci.draw_circle(line[k], 6.0, Color(pal[2]))
	if t.theme in ["kids", "desk"]:
		for k in range(t.over.from * 2, t.over.to * 2):
			var p := pts[posmod(k / 2, m)].lerp(pts[posmod(k / 2 + 1, m)], 0.5 * (k % 2))
			var nn := _dir(pts, k / 2).orthogonal()
			ci.draw_line(p + nn * (half - 14.0), p + nn * (half - (62.0 if k % 10 == 0 else 36.0)), Color(0.15, 0.1, 0.12, 0.8), 4.0)
	if t.theme == "pool":   # polished rail: grain and diamonds
		for y: float in [-0.62, -0.3, 0.34, 0.66]:
			var gr := PackedVector2Array()
			for k in range(t.over.from, t.over.to + 1): gr.append(pts[posmod(k, m)] + _dir(pts, k).orthogonal() * half * (y + 0.03 * sin(k * 0.9 + y * 9.0)))
			ci.draw_polyline(gr, Color(0.36, 0.15, 0.06, 0.45), 5.0)
		for k in range(t.over.from + 3, t.over.to - 1, 6):
			for s: float in [-1.0, 1.0]:
				var q := pts[posmod(k, m)] + _dir(pts, k).orthogonal() * (half - 26.0) * s
				var u := _dir(pts, k)
				ci.draw_colored_polygon(PackedVector2Array([q - u * 22, q - u.orthogonal() * 11, q + u * 22, q + u.orthogonal() * 11]), Color("fff3d6"))
	if t.theme == "bath":   # wooden duckboard
		for k in range(t.over.from + 1, t.over.to, 2):
			var nn := _dir(pts, k).orthogonal() * (half - 10.0)
			ci.draw_line(pts[posmod(k, m)] + nn, pts[posmod(k, m)] - nn, Color(pal[1]).darkened(0.35), 7.0)
	for k in [t.over.mid - 9, t.over.mid + 5]:   # direction chevrons
		ci.draw_set_transform(pts[posmod(k, m)], _dir(pts, k).angle())
		ci.draw_polyline(PackedVector2Array([Vector2(-14, -36), Vector2(16, 0), Vector2(-14, 36)]), Color(pal[2]), 13.0)
	ci.draw_set_transform(Vector2.ZERO)

static func draw_sliding(ci: CanvasItem, t: Dictionary, time: float) -> void:
	for j in t.jumps:
		if j.kind == "plank" and j.style == "slide":
			ci.draw_set_transform(j.pos, (j.dir as Vector2).angle())
			_planks(ci, t, j, time, WOOD.get(t.theme, WOOD.breakfast))
	ci.draw_set_transform(Vector2.ZERO)

static func _planks(ci: CanvasItem, t: Dictionary, j: Dictionary, time: float, pal: Array) -> void:
	var a := plank_lanes(j, 0.0, time)
	var b := plank_lanes(j, j.gap, time)
	var ang := (j.dir as Vector2).angle()
	for q in a.size():
		var v := Vector2(j.gap, b[q] - a[q])
		ci.draw_set_transform(j.pos + Vector2(0, a[q]).rotated(ang), ang + v.angle())
		_plank(ci, t.theme, v.length(), j.w, pal, int(j.seed) + q)
	ci.draw_set_transform(j.pos, ang)

## Something long and thin lying across the road at x (local coordinates).
static func _stick(ci: CanvasItem, theme: String, x: float, h: float, pal: Array) -> void:
	var c: Array = {"desk": ["f4b62c", "d98f12"], "kids": ["b35be0", "8a3cb5"], "christmas": ["ffffff", "d92b3a"], "workshop": ["c9d1dc", "8b94a2"],
		"garden": ["8f6a42", "6b4a2a"], "breakfast": ["f0dcae", "caa05c"], "darkroom": ["d8c8ba", "93857a"], "bath": ["ff7f9c", "c23f62"], "pool": ["f0cf98", "a06a34"], "map": ["f2c832", "24262c"]}.get(theme, [pal[0], pal[1]])
	ci.draw_line(Vector2(x + 8, -h + 8), Vector2(x + 8, h + 8), Color(0, 0, 0, 0.35), 20.0)
	ci.draw_line(Vector2(x, -h), Vector2(x, h), Color(c[1]), 20.0)
	ci.draw_line(Vector2(x - 3, -h), Vector2(x - 3, h), Color(c[0]), 11.0)
	match theme:
		"desk", "kids":   # pencil / crayon: tip and rubber
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 10, h), Vector2(x + 10, h), Vector2(x, h + 30)]), Color("f3d9b0"))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x - 4, h + 19), Vector2(x + 4, h + 19), Vector2(x, h + 31)]), Color("2b2b33") if theme == "desk" else Color(c[1]))
			ci.draw_line(Vector2(x, -h - 14), Vector2(x, -h), Color("e8808c") if theme == "desk" else Color(c[1]), 20.0)
			ci.draw_line(Vector2(x, -h), Vector2(x, -h + 9), Color("aab3c0"), 20.0)
		"christmas", "map":   # candy cane / speed bump stripes
			var y := -h
			while y < h - 12.0:
				ci.draw_line(Vector2(x, y), Vector2(x, y + 13.0), Color(c[1]), 20.0)
				y += 32.0
		"workshop":           # screwdriver handle
			ci.draw_line(Vector2(x, -h - 40), Vector2(x, -h + 34), Color("7c4fc4"), 27.0)
			ci.draw_line(Vector2(x - 5, -h - 34), Vector2(x - 5, -h + 28), Color("a57de0"), 7.0)
		"pool":               # cue: dark butt, white ferrule, chalked tip
			ci.draw_line(Vector2(x, -h - 34), Vector2(x, -h + 70), Color("4a1c10"), 25.0)
			ci.draw_line(Vector2(x - 4, -h - 30), Vector2(x - 4, -h + 66), Color("a5452a"), 10.0)
			ci.draw_line(Vector2(x, -h + 12), Vector2(x, -h + 48), Color("2b4a8c"), 25.0)
			ci.draw_line(Vector2(x, h + 4), Vector2(x, h + 16), Color("fffaf0"), 20.0)
			ci.draw_line(Vector2(x, h + 16), Vector2(x, h + 26), Color("2f86d8"), 20.0)
		"bath":               # toothbrush: grip and bristles
			ci.draw_line(Vector2(x, -h - 24), Vector2(x, -h + 74), Color(c[1]), 26.0)
			ci.draw_line(Vector2(x - 2, -h - 18), Vector2(x - 2, -h + 68), Color("ffffff"), 13.0)
			ci.draw_line(Vector2(x, h - 48), Vector2(x, h + 20), Color(c[1]), 30.0)
			for k in 5:
				for q: float in [-6.0, 6.0]: ci.draw_circle(Vector2(x + q, h - 40 + k * 13), 5.5, Color("ffffff") if k % 2 == 0 else Color("7fd4f0"))
		"garden":             # twig knots
			for k in 5: ci.draw_circle(Vector2(x + (k % 2) * 6 - 3, -h + 24 + k * 48), 7.0, Color(c[1]))

## Ruler (or its local cousin) across a hole, from x = 0 to x = gap.
static func _plank(ci: CanvasItem, theme: String, gap: float, w: float, pal: Array, look: int) -> void:
	var a := -34.0
	var l := gap + 76.0
	var h := w * 0.5
	ci.draw_rect(Rect2(a, -h + 12, l, w), Color(0, 0, 0, 0.45))
	var body: String = {"desk": "ffd94f", "kids": "ff8a5c", "workshop": "c3cbd6", "breakfast": "e2b06c", "christmas": "b9743a", "garden": "b38a5c", "darkroom": "2a2426", "map": "8d96a5", "bath": "59c2cc", "pool": "c9793f"}.get(theme, pal[0])
	if theme in ["desk", "kids", "workshop", "breakfast"]:   # not always the same ruler
		body = {"desk": ["ffd94f", "7fd0e8", "d9a566", "f2f2ee"], "kids": ["ff8a5c", "8ed16f", "b98cf0", "ffd94f"], "workshop": ["c3cbd6", "f0c23a", "9aa3b0", "d9a566"], "breakfast": ["e2b06c", "c98a4a", "f0dcae", "b5743a"]}[theme][look % 4]
	ci.draw_rect(Rect2(a, -h, l, w), Color(body).darkened(0.35))
	ci.draw_rect(Rect2(a + 3, -h + 3, l - 6, w - 6), Color(body))
	match theme:
		"darkroom":           # film strip
			for k in int(l / 22.0):
				for y: float in [-h + 7.0, h - 19.0]: ci.draw_rect(Rect2(a + 6 + k * 22, y, 12, 12), Color("f3d9bd"))
			for k in 3: ci.draw_rect(Rect2(a + 14 + k * l / 3.0, -h + 27, l / 3.0 - 18, w - 54), Color("8a4a34"))
		"christmas":          # gingerbread with icing
			for s: float in [-1.0, 1.0]:
				var zig := PackedVector2Array()
				for k in int(l / 14.0): zig.append(Vector2(a + 8 + k * 14, s * (h - 13) + (5 if k % 2 else -5)))
				ci.draw_polyline(zig, Color.WHITE, 6.0)
		"garden":
			for k in 3: ci.draw_line(Vector2(a + 6, -h + 32 + k * 32), Vector2(a + l - 6, -h + 32 + k * 32), Color(body).darkened(0.25), 4.0)
		"pool":               # a piece of the rail, with diamonds
			ci.draw_rect(Rect2(a + 3, h - 24, l - 6, 21), Color("2f9a5e"))
			ci.draw_line(Vector2(a + 3, h - 25), Vector2(a + l - 3, h - 25), Color("5e2a12"), 5.0)
			for k in 4: ci.draw_line(Vector2(a + 12 + k * 17, -h + 14 + k * 15), Vector2(a + l * 0.72 + k * 17, -h + 16 + k * 15), Color(0.42, 0.18, 0.08, 0.4), 4.0)
			for k in 3:
				var q := Vector2(a + l * (k * 2 + 1) / 6.0, -12.0)
				ci.draw_colored_polygon(PackedVector2Array([q - Vector2(15, 0), q - Vector2(0, 9), q + Vector2(15, 0), q + Vector2(0, 9)]), Color("fff3d6"))
		"bath":               # a big comb
			ci.draw_rect(Rect2(a + 10, -h + 9, l - 20, 9), Color(1, 1, 1, 0.45))
			for k in int((l - 30.0) / 13.0): ci.draw_line(Vector2(a + 18 + k * 13, -h + w * 0.42), Vector2(a + 18 + k * 13, h - 4), Color("1b6a76"), 5.0)
			ci.draw_line(Vector2(a + 10, -h + w * 0.36), Vector2(a + l - 10, -h + w * 0.36), Color(body).darkened(0.2), 4.0)
		"map":                # steel temporary bridge
			for k in int(l / 26.0): ci.draw_line(Vector2(a + 10 + k * 26, -h + 5), Vector2(a + 10 + k * 26, h - 5), Color(body).darkened(0.2), 5.0)
			for s: float in [-1.0, 1.0]: ci.draw_line(Vector2(a, s * (h - 5)), Vector2(a + l, s * (h - 5)), Color("f2c832"), 9.0)
		_:                    # a proper ruler
			for k in int(l / 9.0):
				var len_ := 30.0 if k % 10 == 0 else (20.0 if k % 5 == 0 else 12.0)
				ci.draw_line(Vector2(a + 8 + k * 9, -h + 4), Vector2(a + 8 + k * 9, -h + 4 + len_), Color(0.12, 0.1, 0.12, 0.85), 2.5)
				if k % 10 == 0:
					ci.draw_string(ThemeDB.fallback_font, Vector2(a + 12 + k * 9, -h + 52), str(k / 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.12, 0.1, 0.12, 0.85))
