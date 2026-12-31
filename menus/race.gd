extends MenuScreen
## What to do with the cars: one race, Grand Prix, practice or an own track. Left/right picks the track.
const Tracks = preload("res://games/tracks.gd")
const Builder = preload("res://games/builder.gd")
const MODES = [["racers", "SINGLE RACE"], ["gp", "GRAND PRIX"], ["practice", "PRACTICE"], ["build", "DRIVE YOUR OWN TRACK"]]
const ABOUT = {"racers": "One track, everybody at once", "gp": "The last one picks the next track", "practice": "Alone against your own ghost", "build": "You draw the road by driving it"}
const GPS = [3, 5, 7]
var sel := 0
var track_sel := 0          # 0 = surprise, then the tracks
var trial_sel := 0
var gp_sel := 1
var theme_sel := 0
var ask_remove := false     # own track: the button must be pressed twice

## Is this one of the things to pick here?
func has(id: String) -> bool:
	return MODES.any(func(q): return q[0] == id)

## What was picked, ready to play.
func match_for(id: String, rules: Dictionary) -> Match:
	match id:
		"practice": return Match.single("racers", {"trial": 1, "track": trial_sel, "weather": "none", "night": 0})
		"gp": return Match.grand_prix(GPS[gp_sel], Tracks.count(), rules)
	return Match.single("racers", {"track": track_sel - 1}, rules)

func theme() -> String: return Builder.THEMES[theme_sel]

## A track was just built: it is the last one.
func pick_newest() -> void:
	Tracks.reload()
	track_sel = Tracks.count()
	sel = 0

func step(_dt: float) -> void:
	if main.t < 0.2: return
	for dev in main.devs():
		var s := Players.get_state(dev)
		var id: String = MODES[sel][0]
		if s.ny_just != 0: sel = posmod(sel + int(s.ny_just), MODES.size())
		elif s.nx_just != 0:
			match id:
				"racers": track_sel = posmod(track_sel + int(s.nx_just), Tracks.count() + 1)
				"practice": trial_sel = posmod(trial_sel + int(s.nx_just), Tracks.count())
				"gp": gp_sel = posmod(gp_sel + int(s.nx_just), GPS.size())
				"build": theme_sel = posmod(theme_sel + int(s.nx_just), Builder.THEMES.size())
		if s.nx_just != 0 or s.ny_just != 0:
			ask_remove = false
			Sfx.play("bump", -8)
		if s.start_just and id == "racers" and Tracks.own_file(track_sel - 1) != "":
			if ask_remove and Tracks.remove_own(track_sel - 1):
				track_sel = 0
				Sfx.play("splat")
			ask_remove = not ask_remove and track_sel > 0
		if s.back_just:
			ask_remove = false
			Sfx.play("splat", -8)
			main.go("menu")
			return
		if s.action_just:
			ask_remove = false
			Sfx.play("pick")
			main.chooser = dev
			main.enter_setup(id)
			return

func draw(ci: Node2D) -> void:
	art.ground(ci)
	art.blocks(ci, Vector2(960, 80), "RACE", 100.0, main.t)
	for k in MODES.size():
		var on: bool = k == sel
		var r := Rect2(90, 225 + k * 180, 700, 150).grow(8 if on else 0)
		art.box(ci, Rect2(r.position + Vector2(7, 10), r.size), Color(0.1, 0.1, 0.25, 0.28), 18)
		art.box(ci, r, Color("ff3f92") if on else Color("fffdf6"), 18, 5, Color.WHITE if on else Color("2a2350"))
		var col := Color.WHITE if on else Color("2a2350")
		art.ink(ci, r.get_center() + Vector2(0, -24), MODES[k][1], 48, col)
		art.ink(ci, r.get_center() + Vector2(0, 36), ABOUT[MODES[k][0]], 30, col)
	var id: String = MODES[sel][0]
	picture(ci, id, Vector2(1345, 560), 1.0, true)
	var own: bool = id == "racers" and Tracks.own_file(track_sel - 1) != ""
	var dev: String = main.hint_dev()
	if ask_remove: Hint.row(ci, Vector2(960, 1005), [["start", "press again to throw this track away"]], dev, 34, true, Color("ff9a9a"))
	else: Hint.row(ci, Vector2(960, 1005), [["ok", "go"], ["lr", {"gp": "how many", "build": "table"}.get(id, "track")], ["back", "back"]] + ([["start", "remove"]] if own else []), dev, 34)

## The big picture of what is chosen: a track, the cup, or the table for an own road.
func picture(ci: Node2D, id: String, mid: Vector2, size: float, arrows: bool) -> void:
	var base := Transform2D(0.012, Vector2.ONE * size, 0.0, mid)
	art.paper(ci, base, Vector2(950, 730), 0.0)
	var pic := Rect2(Vector2(-450, -340), art.BIG)
	var name: String = ""
	match id:
		"racers", "practice":
			var i: int = track_sel - 1 if id == "racers" else trial_sel % Tracks.count()
			name = "SURPRISE" if i < 0 else Tracks.names()[i]
			if i >= 0:
				var tex := art.track(i)
				if tex: ci.draw_texture_rect(tex, pic, false)
				else:
					ci.draw_rect(pic, Color("dfe6ef"))
					art.ink(ci, pic.get_center(), "one moment...", 44, Color("8a93b8"))
			else:
				ci.draw_rect(pic, Color("5b4bb0"))
				for k in 24: art.ink(ci, pic.position + Vector2(75 + (k % 6) * 150, 72 + (k / 6) * 143), "?", 80, Color(1, 1, 1, 0.13))
				ci.draw_set_transform_matrix(base * Transform2D(0.1 * sin(main.t * 2.0), pic.get_center()))
				art.ink(ci, Vector2.ZERO, "?", 360, Color("ffd23c"))
				ci.draw_set_transform_matrix(base)
		"gp":
			name = "%d RACES" % GPS[gp_sel]
			ci.draw_rect(pic, Color("2c6e73"))
			for x in range(0, 900, 100): ci.draw_rect(Rect2(pic.position + Vector2(x, 0), Vector2(50, art.BIG.y)), Color(1, 1, 1, 0.07))
			ci.draw_circle(pic.get_center(), 235, Color("ffe08a"))
			ci.draw_circle(pic.get_center(), 215, Color("3b8a8f"))
			for k in GPS[gp_sel]:
				var a: float = -PI * 0.5 + (k + 0.5) * TAU / GPS[gp_sel]
				CarModels.toy(ci, base, pic.get_center() + Vector2.from_angle(a + main.t * 0.4) * Vector2(330, 225), a + main.t * 0.4 + PI * 0.5, 2.3, k, main.t, k)
			Podium._trophy(ci, base * pic.get_center(), 2.0 * size)
			ci.draw_set_transform_matrix(base)
		"build":
			var th: String = Builder.THEMES[theme_sel]
			name = Builder.LABELS[th]
			var look: Array = Builder.LOOK[th]
			ci.draw_rect(pic, Color(look[0]))
			var road := PackedVector2Array()
			for k in 40: road.append(pic.position + Vector2(90 + k * 13.5, 300 + 135 * sin(k * 0.17 + 0.4)))
			ci.draw_polyline(road, Color(look[2]), 104.0, true)
			ci.draw_polyline(road, Color(look[1]), 86.0, true)
			for k in 7: ci.draw_circle(road[-1] + Vector2(75 + k * 34, -30.0 * k + 26.0 * sin(k * 0.9)), 8.0, Color(look[2]))
			CarModels.toy(ci, base, road[-1], (road[-1] - road[-3]).angle(), 2.5, 0, main.t)
			ci.draw_set_transform_matrix(base)
	art.ink(ci, Vector2(0, 300), name, 50 if name.length() < 22 else 38)
	for s in [-1.0, 1.0] if arrows else []:   # arrows: left and right change it
		var p := Vector2(s * (425.0 + 5.0 * sin(main.t * 5.0)), 300)
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(s * 24, 0), p + Vector2(-s * 14, -28), p + Vector2(-s * 14, 28)]), Color("ff3f92"))
	ci.draw_set_transform_matrix(Transform2D())
