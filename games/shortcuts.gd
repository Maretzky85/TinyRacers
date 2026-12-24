extends RefCounted
## Narrow trails that cut a corner. find() runs while a track is built, before the scenery, so nothing stands on them.
## One is {i: road sample where it leaves, n: road samples it skips, pts: its centre line, len}
const WIDE = 88.0
const PAL = {   # edge, surface, marks
	breakfast = ["b98a4a", "f0d49a", "c49a5c"], workshop = ["3b3f48", "8d96a3", "5d6572"], christmas = ["7a3f1c", "c47a3c", "fff4e0"],
	desk = ["8a8f9c", "f4f2ea", "8db4e8"], garden = ["6d4f2c", "c2a06a", "8f6f42"], darkroom = ["1c1210", "6b4a40", "c98a70"],
	kids = ["3f7fd0", "8cc4ff", "ffffff"], bath = ["3f8fa8", "d8f3fa", "7cc6da"], pool = ["17522f", "8fd0a0", "eaffef"], map = ["6b5a3e", "c9b083", "8f7b55"]}

static func find(t: Dictionary, crossing: Dictionary) -> Array:
	var pts: PackedVector2Array = t.pts
	var m := pts.size()
	var half := float(t.width) * 0.5
	var inner: Rect2 = (t.table as Rect2).grow(-90.0)
	var cand: Array = []
	for i in range(0, m, 5):
		for l in range(30, mini(110, m / 3), 5):
			var a := pts[i]
			var b := pts[(i + l) % m]
			var d := a.distance_to(b)
			if d < 420.0 or l * 20.0 - d < 170.0 or l * 20.0 - d > 620.0: continue
			var da := (pts[(i + 1) % m] - pts[posmod(i - 1, m)]).normalized()
			var db := (pts[(i + l + 1) % m] - pts[(i + l - 1) % m]).normalized()
			var ab := (b - a) / d
			if da.dot(ab) < 0.5 or db.dot(ab) < 0.5: continue
			if not crossing.is_empty() and (_in(crossing.mid, i - 25, l + 50, m) or _in(crossing.under, i - 25, l + 50, m)): continue
			var c := PackedVector2Array()
			for k in 25: c.append(a.bezier_interpolate(a + da * d * 0.34, b - db * d * 0.34, b, k / 24.0))
			var ln := 0.0
			for k in 24: ln += c[k].distance_to(c[k + 1])
			var save := l * 20.0 - ln
			if save < 150.0 or save > 480.0: continue
			var ok := true
			var clear := 0
			for p in c:
				var near := INF
				for k in range(0, m, 2):
					var q := p.distance_squared_to(pts[k])
					if q < near: near = q
					if q < pow(half + 75.0, 2) and not _in(k, i - 14, l + 28, m):
						ok = false
						break
				if not ok: break
				if near > pow(half + WIDE * 0.5 + 12.0, 2): clear += 1
				if not inner.has_point(p): ok = false
			if not ok or clear < 9: continue
			for o in t.keep + t.obstacles.filter(func(q): return q.get("kind", "") == "poi"):
				for k in 24:
					if Geometry2D.get_closest_point_to_segment(c[k], o.a, o.b).distance_to(c[k]) < float(o.r) + WIDE * 0.5 + 8.0:
						ok = false
						break
				if not ok: break
			if ok: cand.append({"i": i, "n": l, "pts": c, "len": ln, "score": clear * 12.0 + save * 0.4})
	cand.sort_custom(func(x, y): return x.score > y.score)
	var out: Array = []
	for c in cand:
		if out.size() == 2: break
		if out.all(func(o): return not _in(c.i, o.i - 40 - c.n, o.n + 80 + c.n, m)): out.append(c)
	for c in out:
		for k in 24: t.keep.append({"a": c.pts[k], "b": c.pts[k + 1], "r": WIDE * 0.5 + 14.0})
	return out

static func _in(k: int, from: int, count: int, m: int) -> bool:
	return posmod(k - from, m) <= count

## Where on the trail is p? Returns [fraction 0..1, distance].
static func at(c: Dictionary, p: Vector2) -> Array:
	var bd := INF
	var f := 0.0
	for k in 24:
		var q := Geometry2D.get_closest_point_to_segment(p, c.pts[k], c.pts[k + 1])
		var d := q.distance_squared_to(p)
		if d < bd:
			bd = d
			f = (k + q.distance_to(c.pts[k]) / maxf(1.0, c.pts[k].distance_to(c.pts[k + 1]))) / 24.0
	return [f, sqrt(bd)]

static func point(c: Dictionary, f: float) -> Vector2:
	var x := clampf(f, 0.0, 1.0) * 24.0
	var k := mini(int(x), 23)
	return (c.pts[k] as Vector2).lerp(c.pts[k + 1], x - k)

static func draw(ci: CanvasItem, t: Dictionary) -> void:
	var pal: Array = PAL.get(t.theme, PAL.map)
	var half := float(t.width) * 0.5
	for c in t.cuts:
		var p := PackedVector2Array()   # only the part outside the road, plus a little of the kerb
		for k in 97:
			var q := point(c, k / 96.0)
			var near := INF
			for s in range(-4, int(c.n) + 5): near = minf(near, q.distance_to(t.pts[posmod(int(c.i) + s, t.pts.size())]))
			if near > half - 14.0: p.append(q)
		if p.size() < 4: continue
		var sh := p.duplicate()
		for k in sh.size(): sh[k] += Vector2(4, 7)
		ci.draw_polyline(sh, Color(0, 0, 0, 0.22), WIDE + 12.0)
		ci.draw_polyline(p, Color(pal[0]), WIDE + 10.0)
		ci.draw_polyline(p, Color(pal[1]), WIDE - 4.0)
		var rng := RandomNumberGenerator.new()
		rng.seed = int(c.i)
		for k in range(2, p.size() - 2):
			var d := (p[k + 1] - p[k - 1]).normalized()
			for z in 2: ci.draw_circle(p[k] + d.orthogonal() * rng.randf_range(-34, 34), rng.randf_range(2, 5), Color(pal[2], 0.7))
			if k % 9 == 5:
				var s := d.orthogonal()
				ci.draw_polyline(PackedVector2Array([p[k] - d * 11 + s * 17, p[k] + d * 9, p[k] - d * 11 - s * 17]), Color(pal[0]), 8.0)

## Where the barrier stands: {p: middle, d: direction of the trail}
static func gate(c: Dictionary, t: Dictionary) -> Dictionary:
	var m: int = t.pts.size()
	for k in range(4, 60):
		var q := point(c, k / 96.0)
		var near := INF
		for s in range(-4, int(c.n) + 5): near = minf(near, q.distance_to(t.pts[posmod(int(c.i) + s, m)]))
		if near > float(t.width) * 0.5 + 34.0: return {"p": q, "d": (point(c, (k + 1) / 96.0) - point(c, (k - 1) / 96.0)).normalized()}
	return {"p": point(c, 0.3), "d": (point(c, 0.32) - point(c, 0.28)).normalized()}

## shut: 0 = open (boom along the trail) .. 1 = across it
static func draw_gate(ci: CanvasItem, g: Dictionary, shut: float, closing: bool, time: float) -> void:
	var side: Vector2 = (g.d as Vector2).orthogonal()
	var a: Vector2 = g.p + side * (WIDE * 0.5 + 16.0)
	var b: Vector2 = g.p - side * (WIDE * 0.5 + 16.0)
	var dir := (-side).slerp(g.d, 1.0 - shut) if shut < 1.0 else -side
	var ln := WIDE + 34.0
	ci.draw_line(a + Vector2(6, 10), a + dir * ln + Vector2(6, 10), Color(0, 0, 0, 0.3), 13.0)
	ci.draw_line(a, a + dir * ln, Color("fbfbfd"), 14.0)
	for k in 4: ci.draw_line(a + dir * (12.0 + k * 30.0), a + dir * (27.0 + k * 30.0), Color("e0272f"), 14.0)
	for p in [a, b]:
		ci.draw_circle(p + Vector2(4, 6), 19.0, Color(0, 0, 0, 0.3))
		ci.draw_circle(p, 19.0, Color("23262f"))
		var lit := not closing or fmod(time, 0.4) < 0.25
		var col := Color("ff2b36") if closing else Color("35e06a")
		if lit: ci.draw_circle(p, 34.0, Color(col, 0.28))
		ci.draw_circle(p, 12.0, col if lit else col.darkened(0.6))
