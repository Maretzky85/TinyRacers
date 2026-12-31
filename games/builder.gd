extends Node2D
## Drive your own track: the car lays road behind it. Come back to the start and everybody can race on it.
## main.gd sets `theme` before add_child and listens to `done` ("" = left without a track, else the saved file).
signal done(path: String)
const Tracks = preload("res://games/tracks.gd")
const TrackPicture = preload("res://games/track_picture.gd")
const THEMES = ["breakfast", "workshop", "christmas", "desk", "garden", "darkroom", "kids", "bath", "pool"]
const LABELS = {"breakfast": "BREAKFAST TABLE", "workshop": "WORKSHOP", "christmas": "CHRISTMAS", "desk": "DESK", "garden": "GARDEN", "darkroom": "DARKROOM", "kids": "KIDS' ROOM", "bath": "BATHROOM", "pool": "POOL TABLE"}
const LOOK = {   # table, road, edge
	"breakfast": ["cfe0f5", "5b3a2a", "f2b134"], "workshop": ["c98f55", "3a3f47", "ffd23c"], "christmas": ["1f6b4a", "e8f0fb", "d2333c"],
	"desk": ["b98a5e", "39414f", "ffffff"], "garden": ["6cb04a", "7a5c48", "d8d2c4"], "darkroom": ["5a1410", "3b3836", "f3d9bd"],
	"kids": ["f3dfa6", "5b4a80", "ff7ac8"], "bath": ["bcdfe2", "393d4b", "14a3b4"],
	"pool": ["2f9a5e", "37333f", "d8372f"]}
const WORDS = [["WILD", "WOBBLY", "CRAZY", "SPICY", "SLEEPY", "GOLDEN", "SNEAKY", "DIZZY", "GRUMPY", "TURBO", "FLYING", "LOST"],
	["SPAGHETTI", "PIEROGI", "NOODLE", "PRETZEL", "SNAKE", "BANANA", "SHOELACE", "KANGAROO", "PICKLE", "HEDGEHOG", "WAFFLE", "SAUSAGE"]]
const TABLE = Rect2(0, 0, 4400, 2800)
const START = Vector2(2000, 2470)
const SPEED = 780.0
const RADIUS = 235.0       # tightest corner the car can drive
const APART = 305.0        # between two pieces of road
const EDGE = 190.0
const STEP = 20.0
const LEAST = 330          # samples before the lap may close (6.6 m of toy road)
const MOST = 1050
const TURN_TIME = 7.0      # seconds until the next player takes over

var theme := "breakfast"
var folder := "user://tracks"
var trail: PackedVector2Array = []
var pos := START
var heading := 0.0
var humans: Array = []
var pen := 0
var pen_t := TURN_TIME
var lock := 0.0            # px still to drive straight ahead over the bridge
var bridge := -1           # sample where the crossing began, -1 = still to be had
var under := -1            # sample of the road below it
var back_t := 0.0          # rewinding after a bump
var ghost: PackedVector2Array = []
var note := ""
var note_t := 0.0
var def := {}
var preview: TrackPicture
var state := "drive"       # drive | show
var t := 0.0
var script_path: PackedVector2Array = []   # tools only: drive along these points
var cam: Camera2D

func _ready() -> void:
	humans = range(Players.roster.size()).filter(func(i): return not Players.is_bot(i))
	if humans.is_empty(): humans = [0]
	trail = PackedVector2Array([START])
	Painter.make(self, _draw_world)
	cam = Camera2D.new()
	cam.position = TABLE.get_center() + Vector2(0, -90)
	cam.zoom = Vector2.ONE * 0.345
	add_child(cam)
	cam.make_current()
	var hud := CanvasLayer.new()
	add_child(hud)
	Painter.make(hud, _draw_hud)

func _say(s: String) -> void:
	note = s
	note_t = 1.8

## The wheel goes to the next player whose controller is there.
func _pass_on() -> void:
	for k in range(1, humans.size()):
		var next := (pen + k) % humans.size()
		if not Players.devices().has(Players.roster[humans[next]].dev): continue
		pen = next
		pen_t = TURN_TIME
		_say("%s DRIVES!" % Players.NAMES[humans[pen]])
		Sfx.play("go", -4, 1.3)
		return

func _physics_process(dt: float) -> void:
	t += dt
	note_t = maxf(0.0, note_t - dt)
	if state == "show":
		if t > 0.6 and Players.any_just("back"): done.emit("")
		elif t > 0.6 and Players.any_just("action"): done.emit(_save())
		return
	if Players.any_just("back"):
		done.emit("")
		return
	if lock <= 0.0 and not Players.devices().has(Players.roster[humans[pen]].dev): _pass_on()   # the controller is gone
	var who: int = humans[pen]
	var inp: Dictionary
	var undo := false
	if not script_path.is_empty(): inp = _scripted()
	else:
		inp = Players.drive_input(who, heading)
		undo = Players.get_state(Players.roster[who].dev).action
	if back_t > 0.0 or undo:
		back_t = maxf(0.0, back_t - dt)
		_rewind(int(ceil(SPEED * 1.3 * dt / STEP)))
		return
	if lock <= 0.0 and inp.throttle <= 0.0: return
	if humans.size() > 1 and Opt.on("relay") and lock <= 0.0:
		pen_t -= dt
		if pen_t <= 0.0: _pass_on()
	var ds := SPEED * dt
	if lock > 0.0: lock -= ds
	else: heading = wrapf(heading + clampf(inp.turn, -1.0, 1.0) * ds / RADIUS, -PI, PI)
	pos += Vector2.from_angle(heading) * ds
	while trail[-1].distance_to(pos) >= STEP: trail.append(trail[-1].move_toward(pos, STEP))
	if lock <= 0.0: _check()
	if state == "drive" and trail.size() > LEAST: _try_close()

func _rewind(k: int) -> void:
	ghost.clear()
	lock = 0.0
	var m := maxi(1, trail.size() - k)
	trail.resize(m)
	if bridge >= m: bridge = -1
	elif bridge >= 0 and m < bridge + 38:   # never stop in the middle of the bridge
		m = maxi(1, bridge - 2)
		trail.resize(m)
		bridge = -1
	pos = trail[-1]
	heading = 0.0 if m < 4 else (trail[-1] - trail[-4]).angle()

## Nearest older piece of road: [distance, index].
func _old(p: Vector2, upto: int) -> Array:
	var d := INF
	var at := -1
	for k in range(0, upto, 2):
		var q := p.distance_squared_to(trail[k])
		if q < d:
			d = q
			at = k
	return [sqrt(d), at]

func _check() -> void:
	var inside := TABLE.grow(-EDGE)
	if not inside.has_point(pos):
		_bump("THAT'S THE EDGE!")
		return
	if trail.size() > MOST:
		_bump("OUT OF ROAD! BACK TO THE START")
		return
	var o := _old(pos, trail.size() - 34)
	if o[1] < 0 or o[0] >= APART: return
	if bridge >= 0 and trail.size() < bridge + 60 and absi(o[1] - under) < 34 and o[0] > 255.0: return   # just off the bridge
	if trail.size() > LEAST and o[1] < 30: return     # coming home
	if bridge < 0 and _can_cross(o[1]):
		bridge = trail.size()
		_say("BRIDGE!")
		Sfx.play("boost", -3)
		return
	_bump("TOO CLOSE!" if bridge < 0 else "ONLY ONE BRIDGE!")

func _bump(s: String) -> void:
	_say(s)
	back_t = 0.4
	Sfx.play("bump", -2, 0.7)

## Straight over an older piece of road? Then lock the wheel until we are across.
func _can_cross(k: int) -> bool:
	var f := Vector2.from_angle(heading)
	var road := (trail[mini(k + 3, trail.size() - 1)] - trail[maxi(k - 3, 0)]).normalized()
	if absf(f.dot(road)) > 0.62 or k < 26: return false
	var far := APART * 2.0 / maxf(0.6, absf(f.cross(road))) + 30.0
	var end := pos + f * far
	if not TABLE.grow(-EDGE - 60.0).has_point(end): return false
	var hit = Geometry2D.segment_intersects_segment(pos, end, trail[maxi(k - 24, 0)], trail[mini(k + 24, trail.size() - 1)])
	if hit == null: return false
	for q in range(0, trail.size() - 34, 2):   # everything else must be out of the way
		if absi(q - k) > 26 and Geometry2D.get_closest_point_to_segment(trail[q], pos, end).distance_to(trail[q]) < APART: return false
	lock = far
	under = k
	return true

func _try_close() -> void:
	ghost.clear()
	var goal := trail[0]
	var d := pos.distance_to(goal)
	if d > 1100.0 or d < 60.0: return
	var best := INF
	for s: float in [0.8, 1.1, 1.5]:
		var a := pos + Vector2.from_angle(heading) * d * s / 3.0
		var b := goal - Vector2.RIGHT * d * s / 3.0
		var c := PackedVector2Array()
		var steps := maxi(8, int(d * 1.15 / STEP))
		for k in range(1, steps): c.append(pos.bezier_interpolate(a, b, goal, k / float(steps)))
		var ok := true
		var bend := 0.0
		for k in c.size():
			if k >= 3 and k < c.size() - 3:
				var u := c[k] - c[k - 3]
				var v := c[k + 3] - c[k]
				bend = maxf(bend, absf(u.angle_to(v)) / maxf(1.0, (u.length() + v.length()) * 0.5))
			if not TABLE.grow(-EDGE + 10.0).has_point(c[k]): ok = false
			for q in range(28, trail.size() - 34, 3):
				if c[k].distance_to(trail[q]) < APART - 15.0:
					ok = false
					break
			if not ok: break
		if ok and bend < 1.0 / 215.0 and bend < best:
			best = bend
			ghost = c
	if ghost.size() > 0 and d < 700.0: _finish()

func _finish() -> void:
	trail.append_array(ghost)
	var cp: Array = []
	for k in range(0, trail.size() - 5, 9): cp.append([roundi(trail[k].x), roundi(trail[k].y)])
	def = {"name": _new_name(), "theme": theme, "cp": cp, "rng": randi() % 100000}
	preview = TrackPicture.new()
	preview.track = Tracks.build_own(def)
	add_child(preview)
	state = "show"
	cam.zoom = Vector2.ONE * 0.305
	cam.position = TABLE.get_center() - Vector2(0, 45)
	t = 0.0
	Sfx.play("win")

func _save() -> String:
	DirAccess.make_dir_recursive_absolute(folder)
	var path := "%s/%d.json" % [folder, int(Time.get_unix_time_from_system() * 10.0)]
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null: return ""
	f.store_string(JSON.stringify(def))
	f.close()
	return path

func _scripted() -> Dictionary:
	var best := 0
	for k in script_path.size():
		if script_path[k].distance_to(pos) < script_path[best].distance_to(pos) and absf(angle_difference((script_path[(k + 1) % script_path.size()] - script_path[k]).angle(), heading)) < 1.2: best = k
	return Players.point_at(script_path[(best + 9) % script_path.size()] - pos, heading)

# ---------------------------------------------------------------- drawing
func _draw_world(ci: Node2D) -> void:
	if state == "show": return
	var c: Array = LOOK[theme]
	ci.draw_rect(TABLE.grow(2500), Color("241f38"))
	ci.draw_rect(Rect2(TABLE.position + Vector2(26, 34), TABLE.size), Color(0, 0, 0, 0.35))
	ci.draw_rect(TABLE.grow(24), Color(c[0]).darkened(0.35))
	ci.draw_rect(TABLE, Color(c[0]))
	for x in range(200, 4400, 200): ci.draw_line(Vector2(x, 0), Vector2(x, 2800), Color(1, 1, 1, 0.1), 5.0)
	for y in range(200, 2800, 200): ci.draw_line(Vector2(0, y), Vector2(4400, y), Color(1, 1, 1, 0.1), 5.0)
	var road := trail.duplicate()
	road.append(pos)
	for part: Array in [[264.0, Color(c[2])], [240.0, Color(c[1])]]:
		for e in [road[0], road[-1]]: ci.draw_circle(e, part[0] * 0.5, part[1])
		if road.size() > 2: ci.draw_polyline(road, part[1], part[0])
	if bridge >= 0 and bridge < trail.size():
		var top := trail.slice(bridge + 4, mini(trail.size(), bridge + 38))
		if top.size() > 2:
			ci.draw_polyline(top, Color(0, 0, 0, 0.35), 300.0)
			ci.draw_polyline(top, Color(c[2]), 270.0)
			ci.draw_polyline(top, Color(c[1]).lightened(0.12), 236.0)
	for k in range(0, trail.size() - 3, 6): ci.draw_line(trail[k], trail[k + 3], Color(1, 1, 1, 0.45), 8.0)
	for y in 6:   # start line
		for x in 2: ci.draw_rect(Rect2(START + Vector2(-40 + x * 40, -120 + y * 40), Vector2(40, 40)), Color.WHITE if (x + y) % 2 == 0 else Color("22242b"))
	if trail.size() > LEAST:
		var r := 190.0 + 25.0 * sin(t * 6.0)
		ci.draw_arc(START, r, 0, TAU, 48, Color("7dffa0"), 18.0)
	for k in range(0, ghost.size() - 2, 4): ci.draw_line(ghost[k], ghost[k + 2], Color("7dffa0"), 22.0)
	var who: int = humans[pen]
	ci.draw_circle(pos, 105.0, Color(Players.COLORS[who], 0.35))
	CarModels.player(ci, Transform2D(heading, Vector2.ONE * 2.9, 0.0, pos), who, t)

func _draw_hud(ci: Node2D) -> void:
	if state == "show":
		ci.draw_rect(Rect2(0, 0, 1920, 116), Color(0.08, 0.06, 0.16, 0.86))
		Minigame.text(ci, Vector2(960, 58), def.name, 84, Color("ffe66b"))
		ci.draw_rect(Rect2(0, 990, 1920, 90), Color(0.08, 0.06, 0.16, 0.86))
		Hint.row(ci, Vector2(960, 1030), [["ok", "save it and race!"], ["back", "throw it away"]], Hint.who(Players.devices()), 40)
		return
	var who: int = humans[pen]
	Minigame.text(ci, Vector2(960, 48), "DRIVE YOUR OWN TRACK", 62, Color("ffe66b"))
	ci.draw_rect(Rect2(0, 982, 1920, 98), Color(0.08, 0.06, 0.16, 0.7))
	var hint := "Drive! The road grows behind you."
	if trail.size() > LEAST: hint = "Now drive back to the start line, or keep going."
	Minigame.text(ci, Vector2(960, 1010), hint, 40)
	Hint.row(ci, Vector2(960, 1046), [["ok", "hold: undo"], ["back", "leave"]], Hint.who(Players.devices()), 26)
	if humans.size() > 1 and Opt.on("relay"):
		Minigame.text(ci, Vector2(1640, 48), "%s  %d" % [Players.NAMES[who], ceili(pen_t)], 54, Players.COLORS[who])
	if note_t > 0.0: Minigame.text(ci, Vector2(960, 540), note, 110, Color("ffe66b"))

## Two words that no other track has, so that nobody mixes them up.
func _new_name() -> String:
	var used := Tracks.names()
	var out := ""
	for k in 50:
		out = "%s %s" % [WORDS[0].pick_random(), WORDS[1].pick_random()]
		if not used.has(out): break
	return out
