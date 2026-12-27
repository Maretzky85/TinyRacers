extends Node
## Input devices + who is playing. Devices: "kb1" (arrows), "kb2" (WASD), "pad<N>", "bot".
const PALETTE = [["RED", "ff4a4a"], ["BLUE", "38a0ff"], ["YELLOW", "ffc928"], ["GREEN", "3fd673"], ["ORANGE", "ff8a1f"],
	["PINK", "ff7ac8"], ["PURPLE", "a566ff"], ["TURQUOISE", "2fe0d0"], ["WHITE", "f4f4f8"], ["LIME", "b8f02c"]]
var COLORS: Array = [Color("ff4a4a"), Color("38a0ff"), Color("ffc928"), Color("3fd673")]   # per player, chosen in the lobby
var NAMES: Array = ["RED", "BLUE", "YELLOW", "GREEN"]
const EMPTY = {"dir": Vector2.ZERO, "action": false, "alt": false, "start": false, "back": false,
	"action_just": false, "alt_just": false, "start_just": false, "back_just": false,
	"gas": false, "brake": false, "nx": 0, "ny": 0, "nx_just": 0, "ny_just": 0}
var roster: Array = []   # [{dev:String, classic:bool, score:int}]
var st: Dictionary = {}
const TEAM_COL = [Color("ffe66b"), Color("c38bff")]
const TEAM_NAME = ["TEAM SUN", "TEAM MOON"]
var standin := false     # during a game: a bot drives for a player whose controller is gone
var pads := {}           # connected in the last frame
var fake = null          # tools/padtest.gd: list of pad numbers instead of real ones

## picks: palette index per player.
func set_colors(picks: Array) -> void:
	for i in picks.size():
		NAMES[i] = PALETTE[picks[i]][0]
		COLORS[i] = Color(PALETTE[picks[i]][1])

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100

func devices() -> Array:
	var d: Array = ["kb1", "kb2"]
	for id in (Input.get_connected_joypads() if fake == null else fake):
		d.append("pad%d" % id)
	return d

## Controller lost: roster[i].lost remembers it and the player becomes a bot. The same controller, or one that
## has just appeared (a pad may come back under another number), takes the car back.
func _check_pads() -> void:
	var now := {}
	for d in devices(): now[d] = true
	for r in roster:
		if standin and r.dev != "bot" and not now.has(r.dev):
			r["lost"] = r.dev
			r.dev = "bot"
	for r in roster:
		if not r.has("lost"): continue
		var back := ""
		if now.has(r.lost): back = r.lost
		else:
			for d in now:
				if not pads.has(d) and not pads.is_empty() and not roster.any(func(q): return q.dev == d or q.get("lost", "") == d): back = d
		if back != "":
			r.dev = back
			r.erase("lost")
	pads = now

func _physics_process(_dt: float) -> void:
	_check_pads()
	var fresh := {}
	for dev in devices():
		var prev: Dictionary = st.get(dev, {})
		var s := _read(dev)
		for k in ["action", "alt", "start", "back"]:
			s[k + "_just"] = s[k] and not prev.get(k, true)
		s["nx"] = int(signf(s.dir.x)) if absf(s.dir.x) > 0.5 else 0
		s["ny"] = int(signf(s.dir.y)) if absf(s.dir.y) > 0.5 else 0
		s["nx_just"] = s.nx if s.nx != prev.get("nx", 0) else 0
		s["ny_just"] = s.ny if s.ny != prev.get("ny", 0) else 0
		fresh[dev] = s
	st = fresh

func _key(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)

func _axis(neg: bool, pos: bool) -> float:
	return float(pos) - float(neg)

func _read(dev: String) -> Dictionary:
	var s: Dictionary = EMPTY.duplicate()
	if dev == "kb1":
		s.dir = Vector2(_axis(_key(KEY_LEFT), _key(KEY_RIGHT)), _axis(_key(KEY_UP), _key(KEY_DOWN)))
		s.action = _key(KEY_ENTER) or _key(KEY_KP_0) or _key(KEY_KP_ENTER)
		s.alt = s.action
		s.start = _key(KEY_ESCAPE)
		s.back = _key(KEY_BACKSPACE)
		s.gas = s.dir.y < 0
		s.brake = s.dir.y > 0
	elif dev == "kb2":
		s.dir = Vector2(_axis(_key(KEY_A), _key(KEY_D)), _axis(_key(KEY_W), _key(KEY_S)))
		s.action = _key(KEY_SPACE)
		s.alt = s.action
		s.back = _key(KEY_Q)
		s.gas = s.dir.y < 0
		s.brake = s.dir.y > 0
	else:
		var id := int(dev.substr(3))
		var v := Vector2(Input.get_joy_axis(id, JOY_AXIS_LEFT_X), Input.get_joy_axis(id, JOY_AXIS_LEFT_Y))
		if v.length() < 0.25:
			v = Vector2.ZERO
		var dp := Vector2(
			_axis(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_LEFT), Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_RIGHT)),
			_axis(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_UP), Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_DOWN)))
		if dp != Vector2.ZERO:
			v = dp
		s.dir = v
		var a := Input.is_joy_button_pressed(id, JOY_BUTTON_A)
		s.alt = Input.is_joy_button_pressed(id, JOY_BUTTON_X) or Input.is_joy_button_pressed(id, JOY_BUTTON_RIGHT_SHOULDER)
		s.action = a or s.alt
		s.start = Input.is_joy_button_pressed(id, JOY_BUTTON_START)
		s.back = Input.is_joy_button_pressed(id, JOY_BUTTON_B)
		s.gas = a or Input.get_joy_axis(id, JOY_AXIS_TRIGGER_RIGHT) > 0.3
		s.brake = Input.get_joy_axis(id, JOY_AXIS_TRIGGER_LEFT) > 0.3
	s.dir = s.dir.limit_length(1.0)
	return s

func get_state(dev: String) -> Dictionary:
	return st.get(dev, EMPTY)

## Team 0 or 1, picked in the lobby. Only means something when the game was set up as 2 v 2.
func team(i: int) -> int:
	return int(roster[i].get("team", [0, 1, 1, 0][i % 4]))

## The easiest way to play (lobby: driving style). Always comes with the Lucky Charm.
func princess(i: int) -> bool:
	return roster[i].get("princess", false)

## Small golden crown with pink stones that floats over the car.
func tiara(ci: CanvasItem, p: Vector2, s := 1.0) -> void:
	p.y += 3.0 * sin(Time.get_ticks_msec() / 260.0)
	var pts := PackedVector2Array([Vector2(-19, 9), Vector2(-22, -8), Vector2(-10, 0), Vector2(0, -16), Vector2(10, 0), Vector2(22, -8), Vector2(19, 9)])
	for k in pts.size(): pts[k] = p + pts[k] * s
	ci.draw_colored_polygon(pts, Color("ffd23c"))
	pts.append(pts[0])
	ci.draw_polyline(pts, Color("a86a00"), 2.5 * s)
	for q in [Vector2(-22, -9), Vector2(0, -17), Vector2(22, -9), Vector2(0, 2)]: ci.draw_circle(p + q * s, 4.2 * s, Color("ff5fb0"))

func is_bot(i: int) -> bool:
	return roster[i].dev == "bot"

func any_just(what: String) -> bool:
	for dev in st:
		if st[dev].get(what + "_just", false):
			return true
	return false

func dev_name(dev: String) -> String:
	match dev:
		"kb1": return "ARROWS + ENTER"
		"kb2": return "WASD + SPACE"
		"bot": return "BOT"
	return "PAD %d" % (int(dev.substr(3)) + 1)

## Human input -> {turn:-1..1, throttle:-1..1, item:bool} for a car with this heading.
func drive_input(i: int, heading: float) -> Dictionary:
	var r: Dictionary = roster[i]
	var s := get_state(r.dev)
	if r.classic:
		var thr := 0.0
		if s.gas: thr = 1.0
		if s.brake: thr = -0.6
		return {"turn": s.dir.x, "throttle": thr, "item": s.alt_just}
	return point_at(s.dir, heading, s.action_just)

## "Point the stick where you want to go" steering. Also what bots use.
func point_at(dir: Vector2, heading: float, item := false) -> Dictionary:
	if dir.length() < 0.2:
		return {"turn": 0.0, "throttle": 0.0, "item": item}
	var diff := angle_difference(heading, dir.angle())
	return {"turn": clampf(diff * 3.5, -1.0, 1.0), "throttle": 1.0 if absf(diff) < 1.9 else 0.55, "item": item}
