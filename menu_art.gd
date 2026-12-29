extends Node
## Main menu and race menu: photos of the games on a breakfast table. main.gd does the choosing, this only draws.
## The photos are painted by the games' own drawing code, once, into textures; only the toys on the chosen one move.
const Tracks = preload("res://games/tracks.gd")
const TrackArt = preload("res://games/track_art.gd")
const Nature = preload("res://games/nature.gd")
const Props = preload("res://games/props.gd")
const Builder = preload("res://games/builder.gd")
const SHARP = 1.5                       # texture pixels per menu pixel
const PHOTO = Vector2(468, 270)
const BIG = Vector2(900, 573)
const VIEW = {                          # which part of the game's world is on the photo: middle, width
	"racers": [Vector2(2130, 2500), 900.0], "football": [Vector2(500, 585), 860.0], "sumo": [Vector2(960, 560), 1180.0],
	"balloons": [Vector2(960, 600), 900.0], "bombtag": [Vector2(960, 600), 860.0]}
const KEEP = 8                          # track pictures kept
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
	for id in ["football", "sumo", "balloons", "bombtag"]:
		var g = load("res://games/%s.gd" % id).new()
		games[id] = g
		_shot(id, PHOTO, VIEW[id][0], VIEW[id][1], {"football": ["_draw_pitch", "_draw_under"], "sumo": ["_draw_bg", "_draw_cake"], "balloons": ["_draw_table"], "bombtag": ["_draw_bg", "_draw_obstacles"]}[id].map(func(f): return Callable(g, f)))
	_track_shot("racers", Builder.Features.decorate(Tracks.get_track(0)), PHOTO, VIEW.racers[0], VIEW.racers[1])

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
	var art := TrackArt.new()
	art.track = trk
	vp.add_child(art)
	if Nature.wanted(trk):
		var nat := Nature.new()
		nat.track = trk
		vp.add_child(nat)
	for f: Callable in [Builder.Features.draw_jumps, Builder.Features.draw_deck_shadow, Builder.Features.draw_deck]:
		var l := Node2D.new()
		l.draw.connect(func(): f.call(l, trk))
		vp.add_child(l)

## The whole track from above; null while it is not painted yet. Made when somebody stays on it for a moment.
func track(i: int) -> Texture2D:
	var id: String = "track:" + Tracks.names()[i]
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
	var i := Tracks.names().find(next.trim_prefix("track:"))
	if i >= 0:
		# From a copy, and not through Tracks.get_track(): its store belongs to the race.
		var def: Dictionary = Tracks.defs()[i].duplicate(true)
		var out: Array = []
		job_out = out
		job_id = next
		job = WorkerThreadPool.add_task(func(): out.append(Builder.Features.decorate(Tracks._build(def))))
	wish.erase(next)

# ---------------------------------------------------------------- pieces
func _draw_table(ci: Node2D) -> void:
	ci.draw_rect(Rect2(0, 0, 1920, 1080), Color("eef5fb"))
	for x in range(0, 1920, 160): ci.draw_rect(Rect2(x, 0, 80, 1080), Color(0.33, 0.6, 0.86, 0.33))
	for y in range(0, 1080, 160): ci.draw_rect(Rect2(0, y, 1920, 80), Color(0.33, 0.6, 0.86, 0.33))
	for q in [["napkin", 60, 70, 120], ["waffles", 1880, 80, 135], ["strawberry", 175, 190, 34], ["tomato", 1745, 205, 44], ["blueberry", 1690, 175, 20], ["blueberry", 225, 215, 20],
			["cheese", 35, 540, 90], ["saltshaker", 1880, 500, 48], ["strawberry", 1885, 640, 34], ["blueberry", 95, 690, 20], ["blueberry", 60, 725, 22], ["cucumber", 1890, 900, 40], ["milkjug", 30, 975, 96], ["blueberry", 1850, 960, 20]]:
		Props.draw(ci, q[0], Vector2(q[1], q[2]), Vector2(q[1], q[2]), q[3], int(q[1]))

func _box(ci: Node2D, r: Rect2, c: Color, rad: int, bw := 0, bc := Color.WHITE) -> void:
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
		_box(ci, Rect2(r.position + Vector2(6, 10), r.size), Color(0.1, 0.1, 0.25, 0.28), 16)
		_box(ci, r, col, 16, 6, col.darkened(0.28))
		ink(ci, Vector2(0, 2), s[k], int(size * 0.72), Color.WHITE)
	ci.draw_set_transform(Vector2.ZERO)

func _car(ci: Node2D, base: Transform2D, p: Vector2, ang: float, s: float, i: int, t: float, model := -1) -> void:
	var col := Color(Players.PALETTE[i][1])
	var m: int = [0, 2, 3, 4][i % 4] if model < 0 else model
	ci.draw_set_transform_matrix(base * Transform2D(ang, Vector2.ONE * s, 0.0, p))
	CarModels.shadow(ci, m)
	CarModels.draw(ci, m, col, t)

## What moves on the photo. base: from the game's world to the screen. t stands still unless the photo is chosen.
func _toys(ci: Node2D, id: String, base: Transform2D, t: float) -> void:
	var g = games.get(id)
	match id:
		"racers":
			for k in 4: _car(ci, base, Vector2([2330, 2240, 2120, 1950][k] + 45.0 * sin(t * (1.1 + k * 0.23) + k * 2.0), [2508, 2608, 2505, 2612][k] + 8.0 * sin(t * 1.7 + k)), 0.05 * sin(t * 2.0 + k), 1.5, k, t)
		"football":
			g.ball = Vector2(420 + 70 * sin(t * 1.3), 580 + 46 * sin(t * 2.1))
			g.roll = Vector2(t * 2.0 * cos(t * 1.3), 0.8 * cos(t * 2.1))
			ci.draw_set_transform_matrix(base)
			g._draw_ball(ci)
			for k in 4:
				var p: Vector2 = [Vector2(560, 470), Vector2(270, 560), Vector2(610, 700), Vector2(790, 560)][k] + Vector2(24 * sin(t * 1.5 + k), 18 * cos(t * 1.2 + k * 2.0))
				_car(ci, base, p, (g.ball - p).angle(), 1.7, k, t)
		"sumo":
			for k in 4:
				var a := k * TAU / 4.0 + 0.5 + t * 0.35
				var r := 185.0 + 60.0 * sin(t * 1.9 + k * 1.6)
				_car(ci, base, Vector2(960, 552) + Vector2.from_angle(a) * r * Vector2(1.35, 0.85), a + PI + 0.35, 2.1, k, t)
		"balloons":
			for k in 4:
				var p: Vector2 = [Vector2(740, 500), Vector2(1160, 675), Vector2(1170, 500), Vector2(765, 680)][k] + Vector2(26 * sin(t * 1.3 + k), 20 * cos(t * 1.1 + k * 2.0))
				var a := (Vector2(960, 600) - p).angle() + 0.3 * sin(t + k)
				var fwd := Vector2.from_angle(a)
				ci.draw_set_transform_matrix(base)
				for q in 3:
					var b := p - fwd * 118.0 + fwd.orthogonal() * (q - 1) * 56.0 + Vector2(0, 7 * sin(t * 2.6 + q + k)) - fwd * (22.0 if q == 1 else 0.0)
					ci.draw_line(p - fwd * 34.0, b, Color(0.25, 0.2, 0.3, 0.7), 3.0)
					g._balloon(ci, b, 30.0, Color(Players.PALETTE[k][1]))
				ci.draw_line(p + fwd * 40.0, p + fwd * 95.0, Color("4a4c56"), 14.0)
				ci.draw_line(p + fwd * 40.0, p + fwd * 95.0, Color.WHITE, 6.0)
				_car(ci, base, p, a, 1.75, k, t)
		"bombtag":
			for k in 4:
				var p: Vector2 = [Vector2(790, 690), Vector2(730, 460), Vector2(1140, 450), Vector2(1180, 730)][k] + Vector2(30 * sin(t * 1.4 + k), 20 * cos(t * 1.8 + k * 2.0))
				if k == 0:
					ci.draw_set_transform_matrix(base)
					ci.draw_circle(p, 100 + 16 * sin(t * 9.0), Color(1, 0.25, 0.1, 0.35))
				_car(ci, base, p, 0.4 + 0.3 * sin(t) if k == 0 else (p - Vector2(790, 690)).angle(), 1.8, k, t)
				if k == 0:
					ci.draw_set_transform_matrix(base)
					g._draw_bomb(ci, p + Vector2(0, -62 - 6 * absf(sin(t * 6.0))), 1.5, 0.5 + 0.5 * sin(t * 9.0))
	ci.draw_set_transform_matrix(Transform2D())

func _die(ci: Node2D, base: Transform2D, p: Vector2, ang: float, size: float, n: int) -> void:
	ci.draw_set_transform_matrix(base * Transform2D(ang, p))
	_box(ci, Rect2(Vector2.ONE * -size * 0.5 + Vector2(5, 8), Vector2.ONE * size), Color(0, 0, 0, 0.3), int(size * 0.2))
	_box(ci, Rect2(Vector2.ONE * -size * 0.5, Vector2.ONE * size), Color.WHITE, int(size * 0.2), 3, Color("c9ccd8"))
	var a := size * 0.26
	for q in {1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [1, 1], [1, -1], [-1, 1]], 5: [[-1, -1], [1, 1], [1, -1], [-1, 1], [0, 0]], 6: [[-1, -1], [1, 1], [1, -1], [-1, 1], [-1, 0], [1, 0]]}[n]:
		ci.draw_circle(Vector2(q[0], q[1]) * a, size * 0.1, Color("e23b52"))

## White card with a picture and a name. base: middle of the card, turned and scaled.
func _paper(ci: Node2D, base: Transform2D, size: Vector2, on: float) -> void:
	ci.draw_set_transform_matrix(base)
	var r := Rect2(-size * 0.5, size)
	_box(ci, Rect2(r.position + Vector2(8, 12) * (1.0 + on * 1.6), r.size), Color(0.1, 0.1, 0.25, 0.3 - 0.08 * on), 12)
	if on > 0.02: _box(ci, r.grow(11.0 * on), Color("ff3f92"), 20)
	_box(ci, r, Color("fffdf6"), 10)

func _photo(ci: Node2D, id: String, mid: Vector2, k: int, on: bool, t: float, size := 1.0) -> void:
	var up: float = lerpf(lift.get(id, 0.0), 1.0 if on else 0.0, 0.25)
	lift[id] = up
	var tilt: float = [-0.035, 0.02, 0.04, 0.03, -0.025, -0.04][k % 6]
	var base := Transform2D(tilt * (1.0 - up), Vector2.ONE * (0.96 + 0.1 * up) * size, 0.0, mid + Vector2(0, -6.0 * up))
	_paper(ci, base, Vector2(500, 356), up if size == 1.0 else 0.0)
	var pic := Rect2(-234, -162, 468, 270)
	var clock := t if on else 0.0
	if id == "mix":
		var from := ["football", "sumo", "balloons", "bombtag"]
		for q in 4:
			if shots.has(from[q]): ci.draw_texture_rect(shots[from[q]].get_texture(), Rect2(pic.position + Vector2(q % 2, q / 2) * pic.size * 0.5, pic.size * 0.5).grow(-2), false)
		var mid2 := pic.get_center()
		_die(ci, base, mid2 + Vector2(-62, 12), -0.25 + 0.5 * sin(clock * 2.0), 104, 1 + int(clock * 1.5 + 4) % 6)
		_die(ci, base, mid2 + Vector2(66, -10), 0.3 + 0.5 * sin(clock * 2.3 + 1.0) - 0.42, 104, 1 + int(clock * 1.2 + 2) % 6)
	elif shots.has(id):
		ci.draw_texture_rect(shots[id].get_texture(), pic, false)
		var z: float = pic.size.x / VIEW[id][1]
		_toys(ci, id, base * Transform2D(0.0, Vector2.ONE * z, 0.0, pic.get_center() - VIEW[id][0] * z), clock)
	ci.draw_set_transform_matrix(base)
	ink(ci, Vector2(0, 143), NAMES.get(id, id), 40)
	ci.draw_set_transform_matrix(Transform2D())

func _ground(ci: Node2D) -> void:
	if shots.has("table"): ci.draw_texture_rect(shots.table.get_texture(), Rect2(0, 0, 1920, 1080), false)
	else: ci.draw_rect(Rect2(0, 0, 1920, 1080), Color("cfe2f3"))

## A strip of dark tape with a line of text.
func tape(ci: Node2D, mid: Vector2, s: String, size: int, col := Color.WHITE) -> void:
	var w := ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x + 70.0
	_box(ci, Rect2(mid - Vector2(w * 0.5, size * 0.85), Vector2(w, size * 1.7)), Color("2a2350"), 12)
	ink(ci, mid, s, size, col)

# ---------------------------------------------------------------- screens
## Where entry k is: [row, middle x]. Rows 0 and 1 are photos, 2 the small signs.
static func place(k: int, count: int) -> Array:
	if k < 6: return [k / 3, 400.0 + (k % 3) * 560.0]
	var c := count - 6
	return [2, 960.0 + (k - 6 - (c - 1) * 0.5) * minf(340.0, 1700.0 / c)]

## The entry one step away from k.
static func step(k: int, dx: int, dy: int, count: int) -> int:
	var me := place(k, count)
	var row := posmod(me[0] + dy, 3)
	var first := row * 3
	var size := 3 if row < 2 else count - 6
	if dy == 0: return first + posmod(k - first + dx, size)
	var best := first
	for q in range(first, first + size):
		if absf(place(q, count)[1] - me[1]) < absf(place(best, count)[1] - me[1]) - 1.0: best = q
	return best

func draw_menu(ci: Node2D, main: Node) -> void:
	_ground(ci)
	blocks(ci, Vector2(960, 74), "TINY RACERS", 94.0, main.t)
	var n: int = main.entries.size()
	for pass_ in 2:   # the chosen photo lies on top
		for k in mini(6, n):
			if (k == main.sel) == (pass_ == 1): _photo(ci, main.entries[k], Vector2(place(k, n)[1], 326 + (k / 3) * 378), k, k == main.sel, main.t)
	for k in range(6, n):
		var id: String = main.entries[k]
		var on: bool = k == main.sel
		var s: String = main._entry_text(id)[0] if id == "update" else NAMES[id]
		var fs := 32 if n < 11 or s.length() < 14 else 25
		var r := Rect2(place(k, n)[1] - 158, 988, 316, 68).grow(6 if on else 0)
		_box(ci, Rect2(r.position + Vector2(4, 7), r.size), Color(0.1, 0.1, 0.25, 0.28), 16)
		_box(ci, r, Color("ff3f92") if on else Color("2fae5d") if id == "update" else Color("fffdf6"), 16, 4, Color.WHITE if on else Color("2a2350"))
		ink(ci, r.get_center(), s, fs, Color.WHITE if on or id == "update" else Color("2a2350"))
	tape(ci, Vector2(960, 933), main._entry_text(main.entries[main.sel])[1] if main.entries[main.sel] != "quit" else "See you at the next race", 34)
	var at := place(main.sel, n)   # the button to press, on the corner of what is chosen
	Hint.draw(ci, Vector2(at[1] + 214, 478 + at[0] * 378) if at[0] < 2 else Vector2(at[1] + 146, 992), main.hint_dev(), "ok", 74 if at[0] < 2 else 58, fmod(main.t, 1.2) > 0.9)
	_box(ci, Rect2(10, 1022, 98, 46), Color("2a2350"), 12)   # on the left: the frame counter is on the right
	ink(ci, Vector2(59, 1045), "v" + Updater.mine(), 30 if Updater.mine().length() < 5 else 22, Color.WHITE)

const MODES = [["racers", "SINGLE RACE"], ["gp", "GRAND PRIX"], ["practice", "PRACTICE"], ["build", "DRIVE YOUR OWN TRACK"]]
const ABOUT = {"racers": "One track, everybody at once", "gp": "The last one picks the next track", "practice": "Alone against your own ghost", "build": "You draw the road by driving it"}

func draw_race(ci: Node2D, main: Node) -> void:
	_ground(ci)
	blocks(ci, Vector2(960, 80), "RACE", 100.0, main.t)
	for k in MODES.size():
		var on: bool = k == main.race_sel
		var r := Rect2(90, 225 + k * 180, 700, 150).grow(8 if on else 0)
		_box(ci, Rect2(r.position + Vector2(7, 10), r.size), Color(0.1, 0.1, 0.25, 0.28), 18)
		_box(ci, r, Color("ff3f92") if on else Color("fffdf6"), 18, 5, Color.WHITE if on else Color("2a2350"))
		var col := Color.WHITE if on else Color("2a2350")
		ink(ci, r.get_center() + Vector2(0, -24), MODES[k][1], 48, col)
		ink(ci, r.get_center() + Vector2(0, 36), ABOUT[MODES[k][0]], 30, col)
	var id: String = MODES[main.race_sel][0]
	race_photo(ci, main, id, Vector2(1345, 560), 1.0, true)
	var own: bool = id == "racers" and Tracks.own_file(main.track_sel - 1) != ""
	var dev: String = main.hint_dev()
	if main.ask_remove: Hint.row(ci, Vector2(960, 1005), [["start", "press again to throw this track away"]], dev, 34, true, Color("ff9a9a"))
	else: Hint.row(ci, Vector2(960, 1005), [["ok", "go"], ["lr", {"gp": "how many", "build": "table"}.get(id, "track")], ["back", "back"]] + ([["start", "remove"]] if own else []), dev, 34)

## The big picture of what is chosen: a track, the cup, or the table for an own road.
func race_photo(ci: Node2D, main: Node, id: String, mid: Vector2, size: float, arrows: bool) -> void:
	var base := Transform2D(0.012, Vector2.ONE * size, 0.0, mid)
	_paper(ci, base, Vector2(950, 730), 0.0)
	var pic := Rect2(Vector2(-450, -340), BIG)
	var name: String = ""
	match id:
		"racers", "practice":
			var i: int = main.track_sel - 1 if id == "racers" else main.trial_sel % Tracks.count()
			name = "SURPRISE" if i < 0 else Tracks.names()[i]
			if i >= 0:
				var tex := track(i)
				if tex: ci.draw_texture_rect(tex, pic, false)
				else:
					ci.draw_rect(pic, Color("dfe6ef"))
					ink(ci, pic.get_center(), "one moment...", 44, Color("8a93b8"))
			else:
				ci.draw_rect(pic, Color("5b4bb0"))
				for k in 24: ink(ci, pic.position + Vector2(75 + (k % 6) * 150, 72 + (k / 6) * 143), "?", 80, Color(1, 1, 1, 0.13))
				ci.draw_set_transform_matrix(base * Transform2D(0.1 * sin(main.t * 2.0), pic.get_center()))
				ink(ci, Vector2.ZERO, "?", 360, Color("ffd23c"))
				ci.draw_set_transform_matrix(base)
		"gp":
			name = "%d RACES" % main.GPS[main.gp_sel]
			ci.draw_rect(pic, Color("2c6e73"))
			for x in range(0, 900, 100): ci.draw_rect(Rect2(pic.position + Vector2(x, 0), Vector2(50, BIG.y)), Color(1, 1, 1, 0.07))
			ci.draw_circle(pic.get_center(), 235, Color("ffe08a"))
			ci.draw_circle(pic.get_center(), 215, Color("3b8a8f"))
			for k in main.GPS[main.gp_sel]:
				var a: float = -PI * 0.5 + (k + 0.5) * TAU / main.GPS[main.gp_sel]
				_car(ci, base, pic.get_center() + Vector2.from_angle(a + main.t * 0.4) * Vector2(330, 225), a + main.t * 0.4 + PI * 0.5, 2.3, k, main.t, k)
			Podium._trophy(ci, base * pic.get_center(), 2.0 * size)
			ci.draw_set_transform_matrix(base)
		"build":
			var th: String = Builder.THEMES[main.theme_sel]
			name = Builder.LABELS[th]
			var look: Array = Builder.LOOK[th]
			ci.draw_rect(pic, Color(look[0]))
			var road := PackedVector2Array()
			for k in 40: road.append(pic.position + Vector2(90 + k * 13.5, 300 + 135 * sin(k * 0.17 + 0.4)))
			ci.draw_polyline(road, Color(look[2]), 104.0, true)
			ci.draw_polyline(road, Color(look[1]), 86.0, true)
			for k in 7: ci.draw_circle(road[-1] + Vector2(75 + k * 34, -30.0 * k + 26.0 * sin(k * 0.9)), 8.0, Color(look[2]))
			_car(ci, base, road[-1], (road[-1] - road[-3]).angle(), 2.5, 0, main.t)
			ci.draw_set_transform_matrix(base)
	ink(ci, Vector2(0, 300), name, 50 if name.length() < 22 else 38)
	for s in [-1.0, 1.0] if arrows else []:   # arrows: left and right change it
		var p := Vector2(s * (425.0 + 5.0 * sin(main.t * 5.0)), 300)
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(s * 24, 0), p + Vector2(-s * 14, -28), p + Vector2(-s * 14, 28)]), Color("ff3f92"))
	ci.draw_set_transform_matrix(Transform2D())
