extends Node
## The drawing kit of the menu: the breakfast table, paper, tape, toy blocks, and photos of the games and tracks.
## Every screen in menus/ draws with it.
## The photos are painted by the games' own drawing code, once, into textures; only the toys on the chosen one move.
const Tracks = preload("res://games/tracks.gd")
const TrackPicture = preload("res://games/track_picture.gd")
const Props = preload("res://games/props.gd")
const SHARP = 1.5                       # texture pixels per menu pixel
const PHOTO = Vector2(468, 270)
const BIG = Vector2(900, 573)
const ARENAS = ["football", "sumo", "balloons", "bombtag"]   # these paint their own photo, see games/arena_game.gd
const ROAD = [Vector2(2130, 2500), 900.0]   # which part of the first track is on the photo: middle, width
const KEEP = 8                          # track pictures kept
const INK = Color("2a2350")
const PAPER = Color("fffdf6")
const PINK = Color("ff3f92")
const NAMES = {"racers": "RACE", "mix": "MINIGAME MIX", "football": "FOOTBALL", "sumo": "SUMO", "balloons": "BALLOONS", "bombtag": "BOMB TAG",
	"music": "JUKEBOX", "extras": "EXTRAS", "pads": "CONTROLLERS", "update": "UPDATE", "quit": "QUIT"}
var games := {}                         # id: a game that never runs, only for its drawing
var shots := {}                         # name: SubViewport
var order: Array = []                   # track pictures, oldest first
var lift := {}                          # id: 0..1, how far the photo is picked up
var wish := {}                          # track pictures to make: {name: [seconds on the screen, frame it was last asked for]}
var job := -1                           # a track is being worked out beside the game (up to half a second)
var job_id := ""
var job_out: Array = []
var real := DisplayServer.get_name() != "headless"

func _ready() -> void:
	if not real: return
	_shot("table", Vector2(1920, 1080), Vector2(960, 540), 1920.0, [_draw_table])
	for id in ARENAS:
		var g: ArenaGame = load("res://games/%s.gd" % id).new()
		games[id] = g
		_shot(id, PHOTO, g.photo_view()[0], g.photo_view()[1], [g.draw_photo])
	_track_shot("racers", Tracks.get_track(0), PHOTO, ROAD[0], ROAD[1])

func _exit_tree() -> void:
	if job >= 0: WorkerThreadPool.wait_for_task_completion(job)
	job = -1
	for id in games: games[id].free()
	games = {}

func _shot(id: String, size: Vector2, mid: Vector2, wide: float, draws: Array) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(size * SHARP)
	vp.disable_3d = true
	vp.gui_disable_input = true
	var k := vp.size.x / wide
	add_child(vp)
	vp.canvas_transform = Transform2D(0.0, Vector2.ONE * k, 0.0, Vector2(vp.size) * 0.5 - mid * k)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	for f: Callable in draws:
		var l := Node2D.new()
		l.draw.connect(f.bind(l))
		vp.add_child(l)
	shots[id] = vp
	return vp

func _track_shot(id: String, trk: Dictionary, size: Vector2, mid: Vector2, wide: float) -> void:
	var vp := _shot(id, size, mid, wide, [])
	var picture := TrackPicture.new()
	picture.track = trk
	vp.add_child(picture)

func _track_id(i: int) -> String:
	return "track:" + Tracks.key(i)

## The whole track from above; null while it is not painted yet. Made when somebody stays on it for a moment.
func track(i: int) -> Texture2D:
	var id := _track_id(i)
	if shots.has(id): return shots[id].get_texture()
	if not wish.has(id): wish[id] = [0.0, 0]
	wish[id][1] = Engine.get_process_frames()
	return null

func _process(dt: float) -> void:
	if job >= 0:
		if not WorkerThreadPool.is_task_completed(job): return
		WorkerThreadPool.wait_for_task_completion(job)
		job = -1
		while order.size() >= KEEP:
			var old: String = order.pop_front()
			shots[old].queue_free()
			shots.erase(old)
		_track_shot(job_id, job_out[0], BIG, Tracks.TABLE.get_center(), Tracks.TABLE.size.x - 40.0)
		order.append(job_id)
	if not real: return
	var next := ""
	for id: String in wish.keys():
		wish[id][0] += dt
		if shots.has(id) or Engine.get_process_frames() - wish[id][1] > 3: wish.erase(id)
		elif next == "" and wish[id][0] > 0.12: next = id
	if next == "": return
	var i := range(Tracks.count()).map(_track_id).find(next)
	if i >= 0:
		var build := Tracks.later(i)
		var out: Array = []
		job_out = out
		job_id = next
		job = WorkerThreadPool.add_task(func(): out.append(build.call()))
	wish.erase(next)

# ---------------------------------------------------------------- pieces
func _draw_table(ci: Node2D) -> void:
	ci.draw_rect(Rect2(0, 0, 1920, 1080), Color("eef5fb"))
	for x in range(0, 1920, 160): ci.draw_rect(Rect2(x, 0, 80, 1080), Color(0.33, 0.6, 0.86, 0.33))
	for y in range(0, 1080, 160): ci.draw_rect(Rect2(0, y, 1920, 80), Color(0.33, 0.6, 0.86, 0.33))
	for q in [["napkin", 60, 70, 120], ["waffles", 1880, 80, 135], ["strawberry", 175, 190, 34], ["tomato", 1745, 205, 44], ["blueberry", 1690, 175, 20], ["blueberry", 225, 215, 20],
			["cheese", 35, 540, 90], ["saltshaker", 1880, 500, 48], ["strawberry", 1885, 640, 34], ["blueberry", 95, 690, 20], ["blueberry", 60, 725, 22], ["cucumber", 1890, 900, 40], ["milkjug", 30, 975, 96], ["blueberry", 1850, 960, 20]]:
		Props.draw(ci, q[0], Vector2(q[1], q[2]), Vector2(q[1], q[2]), q[3], int(q[1]))

func box(ci: Node2D, r: Rect2, c: Color, rad: int, bw := 0, bc := Color.WHITE) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(rad)
	sb.set_border_width_all(bw)
	sb.border_color = bc
	ci.draw_style_box(sb, r)

## Plain dark text for paper; Minigame.text has a thick outline.
func ink(ci: Node2D, p: Vector2, s: String, size: int, col := Color("2a2350")) -> void:
	var f := ThemeDB.fallback_font
	var q := p + Vector2(-f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5, size * 0.36)
	ci.draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(2, size / 14), col)   # makes it bold
	ci.draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

## Wooden toy blocks.
func blocks(ci: Node2D, mid: Vector2, s: String, size: float, t: float) -> void:
	var step := size * 1.08
	for k in s.length():
		if s[k] == " ": continue
		var p := mid + Vector2((k - (s.length() - 1) * 0.5) * step, 5.0 * sin(t * 1.6 + k * 0.8))
		var col := Color(Players.PALETTE[[0, 1, 2, 3, 0, 5, 1, 3, 4, 6, 7][k % 11]][1])
		ci.draw_set_transform(p, 0.07 * sin(k * 2.3 + 0.6))
		var r := Rect2(Vector2.ONE * size * -0.5, Vector2.ONE * size)
		box(ci, Rect2(r.position + Vector2(6, 10), r.size), Color(0.1, 0.1, 0.25, 0.28), 16)
		box(ci, r, col, 16, 6, col.darkened(0.28))
		ink(ci, Vector2(0, 2), s[k], int(size * 0.72), Color.WHITE)
	ci.draw_set_transform(Vector2.ZERO)

## What moves on the photo. base: from the game's world to the screen. t stands still unless the photo is chosen.
func _toys(ci: Node2D, id: String, base: Transform2D, t: float) -> void:
	if games.has(id): games[id].draw_toys(ci, base, t)
	else:
		for k in 4: CarModels.toy(ci, base, Vector2([2330, 2240, 2120, 1950][k] + 45.0 * sin(t * (1.1 + k * 0.23) + k * 2.0), [2508, 2608, 2505, 2612][k] + 8.0 * sin(t * 1.7 + k)), 0.05 * sin(t * 2.0 + k), 1.5, k, t)
	ci.draw_set_transform_matrix(Transform2D())

func _die(ci: Node2D, base: Transform2D, p: Vector2, ang: float, size: float, n: int) -> void:
	ci.draw_set_transform_matrix(base * Transform2D(ang, p))
	box(ci, Rect2(Vector2.ONE * -size * 0.5 + Vector2(5, 8), Vector2.ONE * size), Color(0, 0, 0, 0.3), int(size * 0.2))
	box(ci, Rect2(Vector2.ONE * -size * 0.5, Vector2.ONE * size), Color.WHITE, int(size * 0.2), 3, Color("c9ccd8"))
	var a := size * 0.26
	for q in {1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [1, 1], [1, -1], [-1, 1]], 5: [[-1, -1], [1, 1], [1, -1], [-1, 1], [0, 0]], 6: [[-1, -1], [1, 1], [1, -1], [-1, 1], [-1, 0], [1, 0]]}[n]:
		ci.draw_circle(Vector2(q[0], q[1]) * a, size * 0.1, Color("e23b52"))

## White card with a picture and a name. base: middle of the card, turned and scaled.
func paper(ci: Node2D, base: Transform2D, size: Vector2, on: float) -> void:
	ci.draw_set_transform_matrix(base)
	var r := Rect2(-size * 0.5, size)
	box(ci, Rect2(r.position + Vector2(8, 12) * (1.0 + on * 1.6), r.size), Color(0.1, 0.1, 0.25, 0.3 - 0.08 * on), 12)
	if on > 0.02: box(ci, r.grow(11.0 * on), Color("ff3f92"), 20)
	box(ci, r, Color("fffdf6"), 10)

func photo(ci: Node2D, id: String, mid: Vector2, k: int, on: bool, t: float, size := 1.0) -> void:
	var up: float = lerpf(lift.get(id, 0.0), 1.0 if on else 0.0, 0.25)
	lift[id] = up
	var tilt: float = [-0.035, 0.02, 0.04, 0.03, -0.025, -0.04][k % 6]
	var base := Transform2D(tilt * (1.0 - up), Vector2.ONE * (0.96 + 0.1 * up) * size, 0.0, mid + Vector2(0, -6.0 * up))
	paper(ci, base, Vector2(500, 356), up if size == 1.0 else 0.0)
	var pic := Rect2(-234, -162, 468, 270)
	var clock := t if on else 0.0
	if id == "mix":
		for q in 4:
			if shots.has(ARENAS[q]): ci.draw_texture_rect(shots[ARENAS[q]].get_texture(), Rect2(pic.position + Vector2(q % 2, q / 2) * pic.size * 0.5, pic.size * 0.5).grow(-2), false)
		var mid2 := pic.get_center()
		_die(ci, base, mid2 + Vector2(-62, 12), -0.25 + 0.5 * sin(clock * 2.0), 104, 1 + int(clock * 1.5 + 4) % 6)
		_die(ci, base, mid2 + Vector2(66, -10), 0.3 + 0.5 * sin(clock * 2.3 + 1.0) - 0.42, 104, 1 + int(clock * 1.2 + 2) % 6)
	elif shots.has(id):
		ci.draw_texture_rect(shots[id].get_texture(), pic, false)
		var view: Array = games[id].photo_view() if games.has(id) else ROAD
		var z: float = pic.size.x / view[1]
		_toys(ci, id, base * Transform2D(0.0, Vector2.ONE * z, 0.0, pic.get_center() - view[0] * z), clock)
	ci.draw_set_transform_matrix(base)
	ink(ci, Vector2(0, 143), NAMES.get(id, id), 40)
	ci.draw_set_transform_matrix(Transform2D())

func ground(ci: Node2D) -> void:
	if shots.has("table"): ci.draw_texture_rect(shots.table.get_texture(), Rect2(0, 0, 1920, 1080), false)
	else: ci.draw_rect(Rect2(0, 0, 1920, 1080), Color("cfe2f3"))

## A strip of dark tape with a line of text.
func tape(ci: Node2D, mid: Vector2, s: String, size: int, col := Color.WHITE) -> void:
	var w := ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 70.0
	box(ci, Rect2(mid - Vector2(w * 0.5, size * 0.85), Vector2(w, size * 1.7)), Color("2a2350"), 12)
	ink(ci, mid, s, size, col)

func sheet(ci: Node2D, r: Rect2, col := PAPER, border := Color.TRANSPARENT, bw := 0) -> void:
	box(ci, Rect2(r.position + Vector2(7, 11), r.size), Color(0.1, 0.1, 0.25, 0.28), 18)
	box(ci, r, col, 18, bw, border)

## A line one can stand on: pink when chosen.
func line(ci: Node2D, r: Rect2, on: bool) -> Color:
	if on: box(ci, r, PINK, int(minf(18.0, r.size.y * 0.3)), 3, Color.WHITE)
	return Color.WHITE if on else INK

func side_arrows(ci: Node2D, r: Rect2, t: float, s := 13.0) -> void:
	for d in [-1.0, 1.0]:
		var p := Vector2(r.get_center().x + d * (r.size.x * 0.5 - s * 1.9 + 2.0 * sin(t * 6.0)), r.get_center().y)
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(d * s, 0), p + Vector2(-d * s * 0.6, -s), p + Vector2(-d * s * 0.6, s)]), Color.WHITE)

func fit(s: String, size: int, room: float) -> int:
	var w := ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return size if w <= room else int(size * room / w)

func toy(ci: Node2D, p: Vector2, s: float, col: Color, ang: float, model: int, hat: int, t: float) -> void:
	ci.draw_set_transform(p, ang, Vector2(s, s))
	if Opt.on("models"): CarModels.shadow(ci, model)
	CarModels.draw(ci, model if Opt.on("models") else 0, col, t)
	if Opt.on("hats"): Hats.draw(ci, hat, col, t)
	ci.draw_set_transform(Vector2.ZERO)
