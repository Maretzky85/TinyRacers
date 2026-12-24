class_name Hats
## Hats for the cars, seen from above, front = +x. Only looks; the leader of a match wears the crown.
const LIST = ["NO HAT", "TOP HAT", "PARTY HAT", "SANTA HAT", "COWBOY", "PROPELLER", "CHEF", "CAT EARS", "VIKING", "SOMBRERO", "FLOWER"]

static func of(i: int) -> int:
	return int(Players.roster[i].get("hat", 0)) if Opt.on("hats") and i < Players.roster.size() else 0

static func star(ci: CanvasItem, r: float, r2: float, n: int, c: Color, a0 := 0.0) -> void:
	var p := PackedVector2Array()
	for k in n * 2: p.append(Vector2.from_angle(a0 + k * PI / n) * (r if k % 2 == 0 else r2))
	ci.draw_colored_polygon(p, c)

static func crown(ci: CanvasItem) -> void:
	ci.draw_circle(Vector2(2, 3), 16.0, Color(0, 0, 0, 0.3))
	star(ci, 19.0, 12.0, 7, Color("b97a08"))
	star(ci, 17.0, 11.5, 7, Color("ffcf3a"))
	ci.draw_circle(Vector2.ZERO, 9.5, Color("c0283c"))
	for k in 7: ci.draw_circle(Vector2.from_angle(k * TAU / 7) * 15.5, 2.6, [Color("ff5f7a"), Color("6fd0ff")][k % 2])

static func draw(ci: CanvasItem, h: int, col: Color, t := 0.0) -> void:
	if h <= 0: return
	if not h in [7, 8]: ci.draw_circle(Vector2(2, 3), 16.0, Color(0, 0, 0, 0.25))
	match LIST[h]:
		"TOP HAT":
			ci.draw_circle(Vector2.ZERO, 17.0, Color("15131c"))
			ci.draw_circle(Vector2.ZERO, 15.5, Color("2c2838"))
			ci.draw_circle(Vector2.ZERO, 11.5, col.lightened(0.15))
			ci.draw_circle(Vector2(-1.5, -1.5), 9.5, Color("3d384d"))
		"PARTY HAT":
			for k in 10: ci.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(k * TAU / 10) * 16, Vector2.from_angle((k + 1) * TAU / 10) * 16]), Color("ff5fa2") if k % 2 else Color("ffe66b"))
			star(ci, 8.0, 4.0, 7, Color.WHITE, t)
		"SANTA HAT":
			ci.draw_circle(Vector2.ZERO, 16.5, Color("f6f3ee"))
			ci.draw_circle(Vector2.ZERO, 12.0, Color("d2333c"))
			ci.draw_line(Vector2.ZERO, Vector2(-17, 7 + 3 * sin(t * 6.0)), Color("b3232d"), 11.0)
			ci.draw_circle(Vector2(-20, 8 + 4 * sin(t * 6.0)), 6.0, Color.WHITE)
		"COWBOY", "SOMBRERO":
			var big: bool = LIST[h] == "SOMBRERO"
			for q in [[17.0, "e0b04a", "7a4a24"], [14.5, "d2453c", "9a6234"], [12.0, "e8c063", "9a6234"], [8.5, "5a3418", "5a3418"], [7.0, "f0d080", "b57a45"]]:
				var p := PackedVector2Array()
				for k in 24: p.append(Vector2.from_angle(k * TAU / 24) * Vector2(q[0], q[0] * 1.3))
				ci.draw_colored_polygon(p, Color(q[1] if big else q[2]))
		"PROPELLER":
			for k in 6: ci.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2.from_angle(k * TAU / 6) * 14, Vector2.from_angle((k + 0.5) * TAU / 6) * 14.5, Vector2.from_angle((k + 1) * TAU / 6) * 14]), [Color("ff4f4f"), Color("ffd23c"), Color("3fa7ff")][k % 3])
			var d := Vector2.from_angle(t * 14.0) * 20.0
			ci.draw_line(-d, d, Color("f4f4f8"), 6.0)
			ci.draw_circle(Vector2.ZERO, 3.5, Color("d2333c"))
		"CHEF":
			for k in 7: ci.draw_circle(Vector2.from_angle(k * TAU / 7) * 10, 8.0, Color("d9dce6"))
			for k in 7: ci.draw_circle(Vector2.from_angle(k * TAU / 7) * 9, 7.0, Color.WHITE)
			ci.draw_circle(Vector2.ZERO, 8.0, Color("f1f3f8"))
		"CAT EARS":
			for y in [-1.0, 1.0]:
				ci.draw_colored_polygon(PackedVector2Array([Vector2(-7, 4 * y), Vector2(9, 5 * y), Vector2(-3, 21 * y)]), Color("2a2430"))
				ci.draw_colored_polygon(PackedVector2Array([Vector2(-4, 7 * y), Vector2(5, 7 * y), Vector2(-2, 17 * y)]), Color("ff9ec0"))
		"VIKING":
			for y in [-1.0, 1.0]:
				ci.draw_polyline(PackedVector2Array([Vector2(0, 9 * y), Vector2(2, 18 * y), Vector2(9, 23 * y), Vector2(17, 23 * y)]), Color("8a7a58"), 8.0)
				ci.draw_polyline(PackedVector2Array([Vector2(0, 9 * y), Vector2(2, 18 * y), Vector2(9, 23 * y), Vector2(16, 23 * y)]), Color("f3e8cc"), 5.0)
			ci.draw_circle(Vector2.ZERO, 13.0, Color("6d7684"))
			ci.draw_circle(Vector2(-1, -1), 10.5, Color("a9b3c2"))
			ci.draw_line(Vector2(-12, 0), Vector2(12, 0), Color("c98f12"), 4.0)
		"FLOWER":
			for k in 6: ci.draw_circle(Vector2.from_angle(k * TAU / 6 + 0.3 * sin(t * 2.0)) * 11, 7.5, Color("ff8fc4") if k % 2 else Color("ffb3d9"))
			ci.draw_circle(Vector2.ZERO, 7.0, Color("ffd23c"))
