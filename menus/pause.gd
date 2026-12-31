extends MenuScreen
## Over the game that stands still. In the race it also explains the presents.
func step(_dt: float) -> void:
	for dev in Players.st:
		var s: Dictionary = Players.st[dev]
		if s.nx_just != 0: Opt.set_volume("Music", int(s.nx_just))
		if s.ny_just != 0:
			Opt.set_volume("Effects", -int(s.ny_just))
			Sfx.play("pick")
	if Players.any_just("back"):
		main.pause(false)
		main.to_menu()
	elif Players.any_just("start") or Players.any_just("action"): main.pause(false)

func draw(ci: Node2D) -> void:
	ci.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.08, 0.06, 0.16, 0.6))
	var guide: bool = main.game_id == "racers"
	var r := Rect2(140, 40, 1640, 1000) if guide else Rect2(360, 220, 1200, 640)
	art.sheet(ci, r, art.PAPER, art.INK, 6)
	var top := r.position.y
	art.blocks(ci, Vector2(960, top + 90), "PAUSED", 96.0, Time.get_ticks_msec() / 1000.0)
	Hint.row(ci, Vector2(960, top + 205), [["ok", "go on"], ["back", "quit to the menu"]], Hint.who(Players.devices()), 44, false, art.INK)
	if guide:
		var presents = load("res://games/presents.gd")   # not at the start: it brings the whole race with it
		var k := 0
		for id: String in presents.ITEMS:
			var p := Vector2(235 + (k % 3) * 520, 380 + (k / 3) * 165)
			ci.draw_circle(p, 41.0, Color("e4e9f5"))
			presents.icon(ci, id, p, 1.8)
			ci.draw_set_transform(Vector2.ZERO)
			ci.draw_string(ThemeDB.fallback_font, p + Vector2(56, -3), presents.ITEMS[id][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, art.PINK)
			ci.draw_string(ThemeDB.fallback_font, p + Vector2(56, 28), presents.ITEMS[id][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, art.INK)
			k += 1
	var dev := Hint.who(Players.devices())
	for q in 2:
		var id: String = ["Music", "Effects"][q]
		var y := r.end.y - 62.0 if guide else r.end.y - 230.0 + q * 100.0
		var x := 260.0 + q * 740.0 if guide else 600.0
		Hint.draw(ci, Vector2(x, y), dev, ["lr", "ud"][q], 58)
		art.ink(ci, Vector2(x + 115, y), id.to_upper(), 32)
		for v in 10: ci.draw_rect(Rect2(x + 215 + v * 34, y + 14 - v * 2.4 - 14, 26, 20 + v * 2.4), Color("35c46a") if v < Opt.volume[id] else Color("d5daE8"))
