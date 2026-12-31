extends "res://menu_art.gd"
## Pictures for the Steam library, painted with the game's own pieces: tools/steam_art.sh puts them on the Deck. -- folder
const PICS = {               # name: size in pixels, how many of them one drawing unit is
	"p": [Vector2(600, 900), 1.0], "": [Vector2(920, 430), 1.0], "_hero": [Vector2(3840, 1240), 2.0],
	"_logo": [Vector2(1280, 620), 2.0], "_icon": [Vector2(256, 256), 1.0]}
const FINE = 2              # painted larger, then made smaller: smooth edges

func _ready() -> void:
	var vps := {}
	for id in PICS:
		var vp := SubViewport.new()
		vp.size = Vector2i(PICS[id][0]) * FINE
		vp.disable_3d = true
		vp.transparent_bg = id == "_logo"
		add_child(vp)
		vp.canvas_transform = Transform2D(0.0, Vector2.ONE * PICS[id][1] * FINE, 0.0, Vector2.ZERO)
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		var l := Node2D.new()
		l.draw.connect(_paint.bind(l, id))
		vp.add_child(l)
		vps[id] = vp
	for k in 4: await RenderingServer.frame_post_draw
	for id in vps:
		var im: Image = vps[id].get_texture().get_image()
		im.resize(int(PICS[id][0].x), int(PICS[id][0].y), Image.INTERPOLATE_LANCZOS)
		im.save_png(OS.get_cmdline_user_args()[0].path_join("art%s.png" % id))
	get_tree().quit()

func _paint(ci: Node2D, id: String) -> void:
	var size: Vector2 = PICS[id][0] / PICS[id][1]
	match id:
		"p":
			_cloth(ci, size, 75.0)
			_road(ci, [Vector2(-120, 850), Vector2(130, 800), Vector2(330, 640), Vector2(480, 460), Vector2(740, 400)], 215.0)
			_things(ci, [["waffles", 85, 455, 118], ["strawberry", 235, 440, 32], ["blueberry", 262, 492, 18], ["butterdish", 520, 800, 82], ["blueberry", 385, 842, 18], ["cheese", 575, 650, 44]])
			_cars(ci, [[500, 478, -0.62, 3.2, 0, 0], [372, 575, -0.9, 2.9, 1, 1], [262, 715, -0.75, 2.9, 2, 3], [98, 800, -0.35, 2.7, 3, 7]])
			_title(ci, Vector2(300, 190), 112.0, 0.76)
		"":
			_cloth(ci, size, 60.0)
			_road(ci, [Vector2(-100, 350), Vector2(250, 345), Vector2(520, 315), Vector2(760, 190), Vector2(1040, 130)], 150.0)
			_things(ci, [["waffles", 870, 385, 88], ["strawberry", 745, 372, 26], ["blueberry", 705, 398, 14], ["milkjug", 640, 40, 60], ["blueberry", 735, 40, 15]])
			_cars(ci, [[790, 172, -0.42, 3.0, 0, 0], [655, 285, -0.5, 2.8, 1, 1], [475, 330, -0.2, 2.6, 2, 3], [310, 340, -0.06, 2.3, 3, 7]])
			_title(ci, Vector2(290, 128), 100.0, 0.76)
		"_hero":   # Steam lays the logo over the lower left
			_cloth(ci, size, 80.0)
			_road(ci, [Vector2(-150, 170), Vector2(400, 130), Vector2(850, 200), Vector2(1250, 390), Vector2(1600, 330), Vector2(2080, 130)], 200.0)
			_things(ci, [["napkin", 70, 420, 90], ["waffles", 1790, 520, 120], ["strawberry", 1610, 540, 36], ["blueberry", 1560, 575, 19], ["blueberry", 1655, 590, 19], ["butterdish", 1290, 80, 80], ["cheese", 1040, 560, 62], ["tomato", 1130, 90, 38],
				["milkjug", 560, 10, 74], ["saltshaker", 1880, 40, 46], ["cucumber", 860, 480, 34], ["blueberry", 1000, 60, 19]])
			_cars(ci, [[1640, 270, -0.42, 3.7, 0, 0], [1470, 415, -0.12, 3.5, 1, 1], [1260, 370, 0.24, 3.5, 2, 3], [1065, 330, 0.42, 3.2, 3, 7]])
		"_logo": _title(ci, size * 0.5, 100.0, 1.0)
		"_icon":
			_cloth(ci, size, 64.0)
			_road(ci, [Vector2(-60, 230), Vector2(70, 185), Vector2(185, 75), Vector2(320, 20)], 150.0)
			_cars(ci, [[128, 128, -0.72, 3.5, 0, 0]])

func _cloth(ci: Node2D, size: Vector2, step: float) -> void:
	ci.draw_rect(Rect2(Vector2.ZERO, size), Color("eef5fb"))
	for x in range(0, int(size.x / step) + 1, 2): ci.draw_rect(Rect2(x * step, 0, step, size.y), Color(0.33, 0.6, 0.86, 0.4))
	for y in range(0, int(size.y / step) + 1, 2): ci.draw_rect(Rect2(0, y * step, size.x, step), Color(0.33, 0.6, 0.86, 0.4))

func _road(ci: Node2D, at: Array, w: float) -> void:
	var c := Curve2D.new()
	c.bake_interval = 6.0
	for k in at.size():
		var dir: Vector2 = (at[mini(k + 1, at.size() - 1)] - at[maxi(k - 1, 0)]) / 6.0
		c.add_point(at[k], -dir, dir)
	var p := c.get_baked_points()
	var side := []
	for s in [-1.0, 1.0]:
		var e := PackedVector2Array()
		for k in p.size(): e.append(p[k] + (p[mini(k + 1, p.size() - 1)] - p[maxi(k - 1, 0)]).normalized().orthogonal() * s * w * 0.5)
		side.append(e)
	var shade := PackedVector2Array()
	for q in p: shade.append(q + Vector2(6, 12))
	ci.draw_polyline(shade, Color(0.1, 0.1, 0.25, 0.25), w + 16.0)
	ci.draw_polyline(p, Color("54392d"), w)
	ci.draw_polyline(p, Color("5e4134"), w * 0.62)
	for e: PackedVector2Array in side:
		ci.draw_polyline(e, Color("fff3d6"), w * 0.075)
		for k in range(0, e.size() - 5, 9): ci.draw_polyline(e.slice(k, k + 5), Color("f0b352"), w * 0.075)
	for k in range(0, p.size() - 6, 14): ci.draw_polyline(p.slice(k, k + 7), Color("ffe9bf"), w * 0.035)

func _things(ci: Node2D, list: Array) -> void:
	for q in list: Props.draw(ci, q[0], Vector2(q[1], q[2]), Vector2(q[1], q[2]), q[3], int(q[1]))

## x, y, angle, size, colour, model
func _cars(ci: Node2D, list: Array) -> void:
	for q in list:
		var d := Vector2.from_angle(q[2])
		for k in 5: ci.draw_circle(Vector2(q[0], q[1]) - d * q[3] * (24.0 + k * 5.0) + d.orthogonal() * (9.0 * sin(k * 2.4)), q[3] * (4.5 - k * 0.6), Color(1, 0.96, 0.88, 0.5 - k * 0.08))
	for q in list: CarModels.toy(ci, Transform2D(), Vector2(q[0], q[1]), q[2], q[3], q[4], 0.0, q[5])
	ci.draw_set_transform_matrix(Transform2D())

func _title(ci: Node2D, mid: Vector2, size: float, k: float) -> void:
	size *= k if k < 0.99 else 0.96
	blocks(ci, mid - Vector2(size * 0.0, size * 0.62), "TINY", size * 1.16, 0.0)
	blocks(ci, mid + Vector2(0, size * 0.62), "RACERS", size, 0.7)
