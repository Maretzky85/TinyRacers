extends Node2D
## Practice: one car, no opponents, no end. Counts laps and shows the best lap as a ghost car (user://ghosts).
const EVERY = 3               # physics ticks between two ghost points
static var best := {}         # track key: {"t": seconds, "p": [x, y, heading, ...]}
var race
var key := ""
var keep := true              # write to disk
var lap := 0
var t := 0.0                  # this lap
var last := 0.0
var tick := 0
var rec: Array = []
var note := ""
var note_t := 9.0
var base := 0                 # progress at the start line

func setup() -> void:
	key = String(race.trk.key).md5_text()
	if not best.has(key):
		var f := "user://ghosts/%s.json" % key
		if race.trk.own and not FileAccess.file_exists(f) and race.Tracks.names().count(race.trk.name) == 1:   # up to 0.5 they were kept by name
			f = "user://ghosts/%s.json" % (String(race.trk.name) + ("+cuts" if String(race.trk.key).ends_with("+cuts") else "")).md5_text()
		var j = JSON.parse_string(FileAccess.get_file_as_string(f)) if FileAccess.file_exists(f) else null
		if j is Dictionary and j.get("p") is Array and float(j.get("t", 0)) > 1.0 and j.p.size() >= 6: best[key] = {"t": float(j.t), "p": j.p}
	Painter.make(self, _draw_ghost, 2)

func go(start: int) -> void:
	base = start
	lap = 1
	_new_lap()

func _new_lap() -> void:
	t = 0.0
	tick = 0
	rec = []

func step(dt: float) -> void:
	t += dt
	note_t += dt
	var c: Car = race.racers[0].car
	if tick % EVERY == 0: rec.append_array([snappedf(c.position.x, 0.1), snappedf(c.position.y, 0.1), snappedf(c.heading, 0.01)])
	tick += 1
	if race.racers[0].prog < base + lap * race.road.np: return
	last = t
	lap += 1
	note_t = 0.0
	if not best.has(key) or t < float(best[key].t):
		note = "FIRST LAP: %s" % clock(t) if not best.has(key) else "NEW BEST!  -%.2f s" % (float(best[key].t) - t)
		best[key] = {"t": t, "p": rec}
		Sfx.play("win", -5)
		race.puff(c.position, 30, Color("ffcf3a"), 420)
		if keep:
			DirAccess.make_dir_recursive_absolute("user://ghosts")
			var f := FileAccess.open("user://ghosts/%s.json" % key, FileAccess.WRITE)
			if f: f.store_string(JSON.stringify({"name": race.trk.name, "t": t, "p": rec}))
	else:
		note = "+%.2f s" % (t - float(best[key].t))
		Sfx.play("go", -6)
	_new_lap()

static func clock(s: float) -> String:
	return "%d:%05.2f" % [int(s) / 60, fmod(s, 60.0)]

func _draw_ghost(ci: Node2D) -> void:
	if lap == 0 or not best.has(key): return
	var p: Array = best[key].p
	var x := t * 60.0 / EVERY
	var k := int(x) * 3
	if k + 5 >= p.size(): return
	var f := x - int(x)
	var pos := Vector2(p[k], p[k + 1]).lerp(Vector2(p[k + 3], p[k + 4]), f)
	ci.draw_set_transform(pos, lerp_angle(p[k + 2], p[k + 5], f))
	ci.draw_circle(Vector2.ZERO, 34.0, Color(1, 1, 1, 0.16))
	CarModels.box(ci, Rect2(-29, -15, 58, 30), Color(1, 1, 1, 0.45), 9)
	CarModels.box(ci, Rect2(-14, -11, 26, 22), Color(0.3, 0.35, 0.5, 0.5), 6)
	ci.draw_set_transform(Vector2.ZERO)

func hud(ci: Node2D) -> void:
	ci.draw_rect(Rect2(480, 0, 960, 96), Color(0.07, 0.06, 0.13, 0.85))
	Minigame.text(ci, Vector2(610, 47), "LAP %d" % maxi(lap, 1), 46)
	Minigame.text(ci, Vector2(900, 47), clock(t), 66, Color("ffe66b"))
	Minigame.text(ci, Vector2(1250, 28), "BEST  " + (clock(best[key].t) if best.has(key) else "-"), 32, Color("7dffa0"))
	Minigame.text(ci, Vector2(1250, 68), "LAST  " + (clock(last) if last > 0.0 else "-"), 32, Color("c9d4ff"))
	if note_t < 2.2: Minigame.text(ci, Vector2(960, 220), note, 90, Color("ff9a8a") if note.begins_with("+") else Color("ffcf3a"))
	Hint.row(ci, Vector2(960, 1046), [["start", "pause and quit"]], Hint.who(Players.devices()), 26)
