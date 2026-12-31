extends MenuScreen
## The first screen: six photos of games, below them the small signs.
const Tracks = preload("res://games/tracks.gd")
const ABOUT = {"football": "2 against 2 or all for all", "sumo": "Knock everyone off the arena", "balloons": "Pop theirs, guard yours", "bombtag": "Don't be holding it",
	"extras": "switch things on and off", "pads": "Switch pad: swap A and B here", "quit": "See you at the next race"}
var entries: Array = ["racers", "football", "sumo", "balloons", "bombtag", "mix", "music", "extras", "pads", "quit"]
var sel := 0
var calm := 0.0             # seconds since anybody pressed anything

func open() -> void:
	calm = 0.0

func _follow_update(dt: float) -> void:
	var there := entries.has("update")
	if Updater.me.shows() != there:
		var id: String = entries[sel]
		if there: entries.erase("update")
		else: entries.insert(entries.size() - 1, "update")
		sel = maxi(0, entries.find(id))
	var busy := Players.devices().any(func(d):
		var s := Players.get_state(d)
		return s.nx != 0 or s.ny != 0 or s.action or s.back or s.start)
	calm = 0.0 if busy else calm + dt
	if calm > 1.0 and Updater.me.asks(): main.go("update")

func step(dt: float) -> void:
	_follow_update(dt)
	if main.t < 0.2 or main.state != "menu": return
	for dev in main.devs():
		var s := Players.get_state(dev)
		if s.nx_just != 0 or s.ny_just != 0:
			sel = beside(sel, int(s.nx_just), int(s.ny_just), entries.size())
			Sfx.play("bump", -8)
		if s.action_just:
			Sfx.play("pick")
			main.chooser = dev
			match entries[sel]:
				"quit": main.get_tree().quit()
				"racers": main.go("race")
				"extras": main.go("extras")
				"update":
					if Updater.me.state != "loading": main.go("update")
				"pads": main.go("pads")
				"music": Sfx.juke_step(1)
				_: main.enter_setup(entries[sel])
			return

## The line below the photos.
func about(id: String) -> String:
	match id:
		"racers": return "%d tracks, Grand Prix, practice, or your own road" % Tracks.count()
		"mix": return "%d games, the last one counts double" % Opt.answers("mix").games
		"music": return "next song      (now: %s)" % Sfx.juke_name()
		"update":
			var u := Updater.me
			return "It is fetched while you play" if u.state == "loading" else "Choose for more" if u.state == "failed" else "Version %s is %s" % [u.news.get("version", ""), "here" if u.state == "ready" else "out"]
	return ABOUT[id]

func update_line() -> String:
	return {"loading": "UPDATE: %d%%" % Updater.me.percent(), "ready": "RESTART TO UPDATE", "failed": "UPDATE FAILED"}.get(Updater.me.state, "UPDATE")

## Where entry k is: [row, middle x]. Rows 0 and 1 are photos, 2 the small signs.
static func place(k: int, count: int) -> Array:
	if k < 6: return [k / 3, 400.0 + (k % 3) * 560.0]
	var c := count - 6
	return [2, 960.0 + (k - 6 - (c - 1) * 0.5) * minf(340.0, 1700.0 / c)]

## The entry one step away from k.
static func beside(k: int, dx: int, dy: int, count: int) -> int:
	var me := place(k, count)
	var row := posmod(me[0] + dy, 3)
	var first := row * 3
	var size := 3 if row < 2 else count - 6
	if dy == 0: return first + posmod(k - first + dx, size)
	var best := first
	for q in range(first, first + size):
		if absf(place(q, count)[1] - me[1]) < absf(place(best, count)[1] - me[1]) - 1.0: best = q
	return best

func draw(ci: Node2D) -> void:
	art.ground(ci)
	art.blocks(ci, Vector2(960, 74), "TINY RACERS", 94.0, main.t)
	var n: int = entries.size()
	for pass_ in 2:   # the chosen photo lies on top
		for k in mini(6, n):
			if (k == sel) == (pass_ == 1): art.photo(ci, entries[k], Vector2(place(k, n)[1], 326 + (k / 3) * 378), k, k == sel, main.t)
	for k in range(6, n):
		var id: String = entries[k]
		var on: bool = k == sel
		var s: String = update_line() if id == "update" else art.NAMES[id]
		var fs := 32 if n < 11 or s.length() < 14 else 25
		var r := Rect2(place(k, n)[1] - 158, 988, 316, 68).grow(6 if on else 0)
		art.box(ci, Rect2(r.position + Vector2(4, 7), r.size), Color(0.1, 0.1, 0.25, 0.28), 16)
		art.box(ci, r, Color("ff3f92") if on else Color("2fae5d") if id == "update" else Color("fffdf6"), 16, 4, Color.WHITE if on else Color("2a2350"))
		art.ink(ci, r.get_center(), s, fs, Color.WHITE if on or id == "update" else Color("2a2350"))
	art.tape(ci, Vector2(960, 933), about(entries[sel]), 34)
	var at := place(sel, n)   # the button to press, on the corner of what is chosen
	Hint.draw(ci, Vector2(at[1] + 214, 478 + at[0] * 378) if at[0] < 2 else Vector2(at[1] + 146, 992), main.hint_dev(), "ok", 74 if at[0] < 2 else 58, fmod(main.t, 1.2) > 0.9)
	art.box(ci, Rect2(10, 1022, 98, 46), Color("2a2350"), 12)   # on the left: the frame counter is on the right
	art.ink(ci, Vector2(59, 1045), "v" + Updater.mine(), 30 if Updater.mine().length() < 5 else 22, Color.WHITE)
