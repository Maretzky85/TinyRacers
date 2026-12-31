class_name CarModels
## Toy car bodies, seen from above, nose to the right (+x), about 58 x 32 px. draw() works in the caller's transform.
const LIST = [["racer", "RACER"], ["galant", "GALANT VR-4"], ["mini", "MINI"], ["hotrod", "HOT ROD"], ["pickup", "PICKUP"],
	["bus", "BUS"], ["tractor", "TRACTOR"], ["duck", "RUBBER DUCK"], ["cheese", "CHEESE"], ["ufo", "UFO"]]
## Small differences only, so any car can win: top speed, acceleration, grip, steering, weight, one word for the lobby.
const FEEL = {"racer": [1.0, 1.0, 1.0, 1.0, 1.0, "balanced"], "galant": [1.02, 1.0, 1.12, 0.98, 1.1, "grippy"],
	"mini": [0.98, 1.12, 1.08, 1.1, 0.8, "nimble"], "hotrod": [1.05, 1.15, 0.78, 1.0, 1.0, "wild"],
	"pickup": [1.0, 0.95, 0.92, 0.98, 1.3, "sturdy"], "bus": [1.0, 0.82, 1.05, 0.93, 1.8, "heavy"],
	"tractor": [0.97, 1.05, 1.2, 1.0, 1.5, "off-road"], "duck": [0.99, 1.0, 0.85, 1.08, 0.75, "slippery"],
	"cheese": [1.01, 1.05, 0.95, 1.04, 0.85, "crumbly"], "ufo": [1.02, 1.0, 0.7, 1.15, 0.8, "floaty"]}
const GLASS = Color("20283a")
const TYRE = Color("1c1c22")
const LAMP = Color("fff6c8")

static func box(ci: CanvasItem, r: Rect2, c: Color, rad: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(rad)
	ci.draw_style_box(sb, r)

static func wheels(ci: CanvasItem, x0: float, x1: float, y: float, s := Vector2(16, 10)) -> void:
	for p in [Vector2(x0, -y), Vector2(x1, -y), Vector2(x0, y), Vector2(x1, y)]: box(ci, Rect2(p - s * 0.5, s), TYRE, 3)

static func shadow(ci: CanvasItem, m: int) -> void:
	var c := Color(0, 0, 0, 0.3)
	match LIST[m][0]:
		"duck", "ufo": ci.draw_circle(Vector2.ZERO, 26.0, c)
		"bus": box(ci, Rect2(-34, -17, 68, 34), c, 6)
		_: box(ci, Rect2(-29, -16, 58, 32), c, 8)

## The body player i picked in the lobby (bots get a random one). EXTRAS can switch models off.
static func of(i: int) -> int:
	return int(Players.roster[i].get("model", 0)) if Opt.on("models") and i < Players.roster.size() else 0

## The car of player i with its hat, drawn at `at`. The leader wears a crown instead. hat: where it sits on the car.
static func player(ci: CanvasItem, at: Transform2D, i: int, t: float, crown := false, hat := Transform2D()) -> void:
	dressed(ci, at, of(i), Hats.of(i), Players.COLORS[i], t, crown, hat)

## The same for somebody who is not in the roster yet. Afterwards ci draws without a transform.
static func dressed(ci: CanvasItem, at: Transform2D, m: int, h: int, col: Color, t: float, crown := false, hat := Transform2D()) -> void:
	ci.draw_set_transform_matrix(at)
	draw(ci, m if Opt.on("models") else 0, col, t)
	if Opt.on("hats"):
		ci.draw_set_transform_matrix(at * hat)
		if crown: Hats.crown(ci)
		else: Hats.draw(ci, h, col, t)
	ci.draw_set_transform_matrix(Transform2D())

## A toy car on a photo: i = colour, base = from the photo's world to the screen.
static func toy(ci: CanvasItem, base: Transform2D, p: Vector2, ang: float, s: float, i: int, t: float, model := -1) -> void:
	var col := Color(Players.PALETTE[i][1])
	var m: int = [0, 2, 3, 4][i % 4] if model < 0 else model
	ci.draw_set_transform_matrix(base * Transform2D(ang, Vector2.ONE * s, 0.0, p))
	shadow(ci, m)
	draw(ci, m, col, t)

static func draw(ci: CanvasItem, m: int, col: Color, t := 0.0) -> void:
	var dark := col.darkened(0.35)
	var hi := col.lightened(0.18)
	match LIST[m][0]:
		"racer":
			wheels(ci, -18, 18, 17)
			box(ci, Rect2(-29, -15, 58, 30), dark, 9)
			box(ci, Rect2(-28, -13, 56, 26), col, 8)
			ci.draw_rect(Rect2(-28, -4, 56, 8), Color(1, 1, 1, 0.85))
			box(ci, Rect2(-14, -11, 26, 22), GLASS, 6)
			box(ci, Rect2(-10, -9, 15, 18), hi, 4)
			for y in [-9.0, 9.0]: ci.draw_circle(Vector2(26, y), 3.5, LAMP)
			ci.draw_rect(Rect2(-31, -14, 5, 28), dark)
		"galant":   # boxy saloon, bonnet scoop, small boot lip
			wheels(ci, -18, 18, 15, Vector2(14, 8))
			box(ci, Rect2(-31, -15, 62, 30), dark, 5)
			box(ci, Rect2(-30, -13, 60, 26), col, 4)
			box(ci, Rect2(-19, -12, 32, 24), GLASS, 4)
			box(ci, Rect2(-12, -10, 17, 20), hi, 2)
			ci.draw_line(Vector2(-3, -11), Vector2(-3, 11), dark, 1.5)
			box(ci, Rect2(17, -5, 7, 10), dark, 2)
			ci.draw_line(Vector2(15, -11), Vector2(29, -9), dark, 1.5)
			ci.draw_line(Vector2(15, 11), Vector2(29, 9), dark, 1.5)
			for y in [-10.0, 10.0]:
				ci.draw_rect(Rect2(28, y - 3.5, 3.5, 7), LAMP)
				ci.draw_rect(Rect2(-31.5, y - 3.5, 3.5, 7), Color("ff5a4a"))
			ci.draw_rect(Rect2(-28, -12, 3.5, 24), dark)
		"mini":
			wheels(ci, -15, 15, 15, Vector2(13, 9))
			box(ci, Rect2(-24, -16, 48, 32), dark, 12)
			box(ci, Rect2(-23, -14, 46, 28), col, 11)
			box(ci, Rect2(-19, -12, 31, 24), GLASS, 7)
			box(ci, Rect2(-15, -11, 21, 22), Color("f7f7f2"), 5)
			for k in 3: ci.draw_rect(Rect2(-15 + k * 7.0, -11 + (k % 2) * 11, 7, 11), Color("24262e"))
			for y in [-5.0, 5.0]: ci.draw_rect(Rect2(13, y - 1.5, 9, 3), Color(1, 1, 1, 0.9))
			for y in [-10.0, 10.0]: ci.draw_circle(Vector2(20, y), 4.0, LAMP)
		"hotrod":
			for y in [-1.0, 1.0]:
				box(ci, Rect2(-27, 16 * y - 7, 20, 14), TYRE, 4)
				box(ci, Rect2(15, 14 * y - 4, 13, 8), TYRE, 3)
				ci.draw_line(Vector2(20, 0), Vector2(20, 13 * y), Color("aab0bc"), 3.0)
			box(ci, Rect2(-28, -11, 34, 22), dark, 7)
			box(ci, Rect2(-27, -10, 32, 20), col, 6)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(4, -10), Vector2(30, -6), Vector2(30, 6), Vector2(4, 10)]), col)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(8, -8), Vector2(18, -5), Vector2(12, -2), Vector2(24, 0), Vector2(12, 2), Vector2(18, 5), Vector2(8, 8)]), Color("ffb52e"))
			box(ci, Rect2(7, -6, 13, 12), Color("cfd5df"), 3)
			for k in 3:
				for y in [-3.0, 3.0]: ci.draw_circle(Vector2(10 + k * 3.8, y), 1.6, Color("3a3f4a"))
			box(ci, Rect2(-18, -8, 17, 16), GLASS, 4)
			box(ci, Rect2(-15, -7, 10, 14), hi, 3)
		"pickup":
			wheels(ci, -18, 18, 17, Vector2(16, 11))
			box(ci, Rect2(-31, -15, 62, 30), dark, 5)
			box(ci, Rect2(-30, -14, 60, 28), col, 4)
			box(ci, Rect2(-27, -11, 27, 22), Color("2b2622"), 3)
			for k in 4: ci.draw_line(Vector2(-23 + k * 6.5, -10), Vector2(-23 + k * 6.5, 10), Color(1, 1, 1, 0.1), 1.5)
			box(ci, Rect2(-22, -8, 13, 11), Color("c98a4a"), 2)   # a crate
			ci.draw_line(Vector2(-22, -2.5), Vector2(-9, -2.5), Color("8a5a2a"), 1.5)
			box(ci, Rect2(2, -12, 16, 24), GLASS, 4)
			box(ci, Rect2(3, -11, 10, 22), hi, 3)
			for y in [-10.0, 10.0]: ci.draw_circle(Vector2(28, y), 3.5, LAMP)
		"bus":
			wheels(ci, -22, 22, 16, Vector2(14, 8))
			box(ci, Rect2(-35, -17, 70, 34), dark, 6)
			box(ci, Rect2(-34, -15, 68, 30), col, 5)
			box(ci, Rect2(-30, -11, 58, 22), hi, 4)
			for x in [-22.0, 0.0]: box(ci, Rect2(x, -6, 14, 12), Color(1, 1, 1, 0.75), 3)
			box(ci, Rect2(28, -13, 5, 26), GLASS, 2)
			for k in 5:
				for y in [-15.5, 12.5]: ci.draw_rect(Rect2(-29 + k * 11.5, y, 8, 3), GLASS)
			for y in [-12.0, 12.0]: ci.draw_circle(Vector2(33, y), 2.8, LAMP)
		"tractor":
			for y in [-1.0, 1.0]:
				box(ci, Rect2(-27, 15 * y - 7, 26, 14), TYRE, 5)
				for k in 4: ci.draw_line(Vector2(-23 + k * 6, 15 * y - 6), Vector2(-20 + k * 6, 15 * y + 6), Color("3d3d47"), 2.0)
				box(ci, Rect2(13, 13 * y - 4, 14, 8), TYRE, 3)
			box(ci, Rect2(-4, -8, 34, 16), dark, 4)
			box(ci, Rect2(-3, -7, 32, 14), col, 4)
			for k in 3: ci.draw_line(Vector2(8 + k * 6, -5), Vector2(8 + k * 6, 5), dark, 2.0)
			ci.draw_circle(Vector2(4, -4), 3.0, Color("33363f"))
			box(ci, Rect2(-25, -11, 23, 22), dark, 4)
			box(ci, Rect2(-23, -9, 19, 18), Color("f4f4ee"), 3)
			for y in [-5.0, 5.0]: ci.draw_circle(Vector2(28, y), 2.8, LAMP)
		"duck":   # floats on a ring in the player's colour
			ci.draw_circle(Vector2.ZERO, 25.0, dark)
			ci.draw_circle(Vector2.ZERO, 23.5, col)
			for k in 6: ci.draw_arc(Vector2.ZERO, 20.5, k * TAU / 6, k * TAU / 6 + 0.42, 6, Color(1, 1, 1, 0.8), 5.0)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(-14, -8), Vector2(-27, 0), Vector2(-14, 8)]), Color("f2b705"))
			ci.draw_circle(Vector2(-3, 0), 15.0, Color("ffd21f"))
			for y in [-1.0, 1.0]: ci.draw_arc(Vector2(-6, 7 * y), 7.0, PI * 0.15 * y, PI * 0.95 * y, 10, Color("e0a500"), 2.5)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(16, -6), Vector2(31, -4), Vector2(31, 4), Vector2(16, 6)]), Color("ff7a1f"))
			ci.draw_circle(Vector2(11, 0), 10.5, Color("ffdf4a"))
			for y in [-5.5, 5.5]: ci.draw_circle(Vector2(15, y), 2.2, Color("22222a"))
		"cheese":
			wheels(ci, -18, 12, 16, Vector2(13, 8))
			var w := PackedVector2Array([Vector2(32, 0), Vector2(-24, -17), Vector2(-28, 0), Vector2(-24, 17)])
			ci.draw_colored_polygon(w, Color("ffcf3a"))
			ci.draw_polyline(w + PackedVector2Array([w[0]]), Color("d99a12"), 3.0)
			for q in [[-15, -7, 4.5], [-3, 3, 5.5], [-18, 8, 3.5], [10, -1, 3.5], [-5, -8, 2.6]]: ci.draw_circle(Vector2(q[0], q[1]), q[2], Color("e0a51e"))
			ci.draw_line(Vector2(-10, 0), Vector2(-10, 0) + Vector2(-8, -3), Color("7a4a1e"), 2.5)   # flag in the player's colour
			box(ci, Rect2(-34, -10, 17, 14), dark, 3)
			box(ci, Rect2(-33, -9, 15, 12), col, 2)
		"ufo":
			ci.draw_circle(Vector2.ZERO, 26.0, dark)
			ci.draw_circle(Vector2.ZERO, 24.0, col)
			ci.draw_circle(Vector2.ZERO, 17.0, Color("c9d2df"))
			for k in 8:
				var a := k * TAU / 8
				ci.draw_circle(Vector2.from_angle(a) * 20.5, 2.6, LAMP if int(t * 6.0 + k) % 2 == 0 else Color(0, 0, 0, 0.35))
			ci.draw_circle(Vector2.ZERO, 11.5, Color("4fd0e8"))
			ci.draw_circle(Vector2(1, 0), 6.5, Color("7be36a"))   # the driver
			for y in [-2.8, 2.8]: ci.draw_circle(Vector2(4, y), 1.7, Color("16202a"))
			ci.draw_circle(Vector2(-4, -5), 2.6, Color(1, 1, 1, 0.8))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(24, -5), Vector2(31, 0), Vector2(24, 5)]), LAMP)
