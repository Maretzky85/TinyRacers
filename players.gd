extends Node
## Input devices + who is playing. Devices: "kb1" (arrows), "kb2" (WASD), "pad<N>", "bot".
const PALETTE = [["RED", "ff4a4a"], ["BLUE", "38a0ff"], ["YELLOW", "ffc928"], ["GREEN", "3fd673"], ["ORANGE", "ff8a1f"],
	["PINK", "ff7ac8"], ["PURPLE", "a566ff"], ["TURQUOISE", "2fe0d0"], ["WHITE", "f4f4f8"], ["LIME", "b8f02c"]]
var COLORS: Array = [Color("ff4a4a"), Color("38a0ff"), Color("ffc928"), Color("3fd673")]   # per player, chosen in the lobby
var NAMES: Array = ["RED", "BLUE", "YELLOW", "GREEN"]
const EMPTY = {"dir": Vector2.ZERO, "action": false, "alt": false, "start": false, "back": false,
	"action_just": false, "alt_just": false, "start_just": false, "back_just": false,
	"gas": false, "brake": false, "nx": 0, "ny": 0, "nx_just": 0, "ny_just": 0}
var roster: Array = []   # [{dev:String, classic:bool, ...}]; points are in match.gd
var st: Dictionary = {}
const TEAM_COL = [Color("ffe66b"), Color("c38bff")]
const TEAM_NAME = ["TEAM SUN", "TEAM MOON"]
var standin := false     # during a game: a bot drives for a player whose controller is gone
var pads := {}           # connected in the last frame
var fake = null          # tools/padtest.gd: list of pad numbers instead of real ones
var fake_down := {}      # and the buttons they hold: {pad number: [button]}
## Buttons of one pad: what it does -> button. 104 and 105 are the triggers. Changed on the CONTROLLERS screen.
const KEYS = {"ok": 0, "back": 1, "alt": 2, "gas": 105, "brake": 104, "start": 6}
## Named by place, because the letters differ between makers.
const BUTTONS = {0: "BOTTOM BUTTON", 1: "RIGHT BUTTON", 2: "LEFT BUTTON", 3: "TOP BUTTON", 4: "SELECT / VIEW", 6: "START / MENU", 7: "LEFT STICK CLICK", 8: "RIGHT STICK CLICK", 9: "LEFT SHOULDER", 10: "RIGHT SHOULDER", 104: "LEFT TRIGGER", 105: "RIGHT TRIGGER"}
var keys := {}           # "pad0": like KEYS
var slot := {}           # "pad0": name under which its keys are saved
var last := ""           # device that did something last
var hush := {}           # pads that must let go of all buttons first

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
	for d in slot.keys():
		if not now.has(d):
			slot.erase(d)
			keys.erase(d)
	for d: String in now:
		if slot.has(d) or not d.begins_with("pad"): continue
		var k := 0   # two of the same model: first, second...
		var id := Input.get_joy_guid(int(d.substr(3))) if fake == null else "test"
		if id == "": id = "pad"
		while slot.values().has("%s_%d" % [id, k]): k += 1
		slot[d] = "%s_%d" % [id, k]
		keys[d] = KEYS.duplicate()
		var kept: Dictionary = Opt.pads.get(slot[d], {})
		for q in kept:
			if KEYS.has(q) and BUTTONS.has(kept[q]): keys[d][q] = kept[q]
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
		if hush.has(dev):   # the button that was just chosen must not do anything yet
			if down_now(dev).is_empty(): hush.erase(dev)
			else:
				for k in ["action", "alt", "start", "back"]:
					s[k] = true
					prev[k] = true
		for k in ["action", "alt", "start", "back"]:
			s[k + "_just"] = s[k] and not prev.get(k, true)
		s["nx"] = int(signf(s.dir.x)) if absf(s.dir.x) > 0.5 else 0
		s["ny"] = int(signf(s.dir.y)) if absf(s.dir.y) > 0.5 else 0
		s["nx_just"] = s.nx if s.nx != prev.get("nx", 0) else 0
		s["ny_just"] = s.ny if s.ny != prev.get("ny", 0) else 0
		if s.action or s.back or s.start or s.nx != 0 or s.ny != 0: last = dev
		fresh[dev] = s
	st = fresh

func _key(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)

func _pressed(id: int, b: int) -> bool:
	if fake != null: return fake_down.get(id, []).has(b)
	if b >= 100: return Input.get_joy_axis(id, (b - 100) as JoyAxis) > 0.35
	return Input.is_joy_button_pressed(id, b as JoyButton)

## All buttons of this pad that are held (without the cross).
func down_now(dev: String) -> Array:
	return BUTTONS.keys().filter(func(b): return _pressed(int(dev.substr(3)), b))

func is_down(dev: String, what: String) -> bool:
	return keys.has(dev) and _pressed(int(dev.substr(3)), keys[dev][what])

## Gives a button to `what`; whatever had it before gets the old one.
func bind(dev: String, what: String, b: int) -> void:
	var m: Dictionary = keys[dev]
	for q in m:
		if m[q] == b: m[q] = m[what]
	m[what] = b
	hush[dev] = true
	Opt.set_pad(slot[dev], m)

func unbind(dev: String) -> void:
	keys[dev] = KEYS.duplicate()
	hush[dev] = true
	Opt.set_pad(slot[dev], keys[dev])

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
			_axis(_pressed(id, JOY_BUTTON_DPAD_LEFT), _pressed(id, JOY_BUTTON_DPAD_RIGHT)),
			_axis(_pressed(id, JOY_BUTTON_DPAD_UP), _pressed(id, JOY_BUTTON_DPAD_DOWN)))
		if dp != Vector2.ZERO:
			v = dp
		s.dir = v
		var a := is_down(dev, "ok")
		# the right shoulder does the same, unless it was given to something else
		s.alt = is_down(dev, "alt") or _pressed(id, JOY_BUTTON_RIGHT_SHOULDER) and not keys.get(dev, KEYS).values().has(JOY_BUTTON_RIGHT_SHOULDER)
		s.action = a or s.alt
		s.start = is_down(dev, "start")
		s.back = is_down(dev, "back")
		s.gas = a or is_down(dev, "gas")
		s.brake = is_down(dev, "brake")
	s.dir = s.dir.limit_length(1.0)
	return s

func get_state(dev: String) -> Dictionary:
	return st.get(dev, EMPTY)

## Team 0 or 1, picked in the lobby. Only means something when the game was set up as 2 v 2.
func team(i: int) -> int:
	return int(roster[i].get("team", [0, 1, 1, 0][i % 4]))

## Sign of a team: a sun or a moon.
func team_sign(ci: CanvasItem, p: Vector2, k: int, r: float) -> void:
	ci.draw_circle(p, r * 1.18, Color.WHITE)
	ci.draw_circle(p, r * 1.05, Color("2a2350"))
	if k == 0:
		for q in 8: ci.draw_line(p, p + Vector2.from_angle(q * TAU / 8.0) * r * 0.86, TEAM_COL[0], r * 0.2)
		ci.draw_circle(p, r * 0.52, TEAM_COL[0])
	else:
		ci.draw_circle(p, r * 0.76, TEAM_COL[1])
		ci.draw_circle(p + Vector2(r * 0.36, -r * 0.2), r * 0.62, Color("2a2350"))

## 2 v 2, in every game: ring and sign on each car, and before the start a line between partners.
## at: where the cars are, null for one that is not there.
func team_marks(ci: CanvasItem, at: Array, s: float, start: bool) -> void:
	if start:
		for k in 2:
			var two := range(at.size()).filter(func(i): return team(i) == k and at[i] != null)
			if two.size() != 2: continue
			var a: Vector2 = at[two[0]]
			var b: Vector2 = at[two[1]]
			var steps := maxi(2, int(a.distance_to(b) / (26.0 * s)))
			for q in range(1, steps):
				ci.draw_circle(a.lerp(b, float(q) / steps), 7.0 * s, Color("2a2350"))
				ci.draw_circle(a.lerp(b, float(q) / steps), 5.0 * s, TEAM_COL[k])
	for i in at.size():
		if at[i] == null: continue
		ci.draw_arc(at[i], 38.0 * s, 0, TAU, 36, Color("2a2350"), 8.0 * s)
		ci.draw_arc(at[i], 38.0 * s, 0, TAU, 36, TEAM_COL[team(i)], 5.0 * s)
		team_sign(ci, at[i] + Vector2(0, 41) * s, team(i), 14.0 * s)

## The easiest way to play (lobby: driving style). Always comes with the Lucky Charm.
func princess(i: int) -> bool:
	return roster[i].get("princess", false)

## Has the Lucky Charm: every game is a little kinder to this one.
func charm(i: int) -> bool:
	return roster[i].get("charm", false)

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
