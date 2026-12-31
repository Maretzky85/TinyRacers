extends MenuScreen
## Who won, and what comes next. In a Grand Prix the last player picks the next track.
var offer_sel := 1

func open() -> void:
	offer_sel = 1

func _choosing() -> bool:
	return not main.series.offer.is_empty() and Opt.on("vote")

func _next() -> void:
	main.next(offer_sel if _choosing() else 0)

func step(_dt: float) -> void:
	if _choosing():
		var s := Players.get_state(Players.roster[main.series.picker].dev)
		if s.nx_just != 0:
			offer_sel = posmod(offer_sel + int(s.nx_just), main.series.offer.size())
			Sfx.play("bump", -8)
		if main.t > 1.0 and s.action_just or main.t > 20.0: _next()
		elif main.just("back") and main.t > 1.0: main.to_menu()
	elif main.t > (1.6 if main.finished() else 1.0) and main.just("action") or not main.finished() and main.t > 7.0: _next()
	elif main.just("back") and main.t > 1.0: main.to_menu()
	elif main.finished() and main.just("start") and main.t > 1.0: main.change_rules()

func draw(ci: Node2D) -> void:
	var series: Match = main.series
	var order := series.standings()
	var last: bool = main.finished()
	var win := series.winner()
	var team: bool = main.teamed() and (main.game_id != "bombtag" or last)
	var champ: String = Players.TEAM_NAME[Players.team(win)] if team else Players.NAMES[win]
	var again := [["ok", "PLAY AGAIN"], ["start", "change rules or teams"], ["back", "menu"]]
	if last and Opt.on("podium"):
		Podium.draw(ci, order, main.t, champ + (" WINS THE GRAND PRIX!" if series.kind == "gp" else " WINS!"))
		if series.is_series() and main.t > 2.0:
			for k in order.size(): Minigame.text(ci, Vector2([960, 600, 1320, 1690][k], 990), "%d points" % series.points[order[k]], 25)
		if main.t > 1.0: Hint.row(ci, Vector2(960, 1043), again, main.hint_dev(), 28)
		return
	art.ground(ci)
	var pick: bool = _choosing()
	var head: String = champ + (" WINS!" if last else " WINS RACE %d!" % (series.at + 1) if series.kind == "gp" else " TAKES " + art.NAMES.get(main.game_id, "IT") + "!")
	art.tape(ci, Vector2(960, 90), head, art.fit(head, 84, 1500), Players.COLORS[win])
	var h := 118.0 if pick else 165.0
	for k in order.size():
		var i: int = order[k]
		var slide := clampf(main.t * 3.0 - k * 0.3, 0.0, 1.0)
		var col: Color = Players.COLORS[i]
		var r := Rect2(360 + (1.0 - slide) * 1700.0, (180 if pick else 200) + k * h, 1200, h - 16)
		art.sheet(ci, r, art.PAPER, col, 8)
		var y := r.get_center().y
		art.box(ci, Rect2(r.position, Vector2(110, r.size.y)), col, 18)
		art.ink(ci, Vector2(r.position.x + 55, y), str(k + 1), 64, Color.WHITE)
		art.toy(ci, Vector2(r.position.x + 215, y), 2.2, col, sin(main.t * 8.0) * 0.2 if k == 0 else 0.0, Players.roster[i].get("model", 0), Hats.of(i), main.t)
		art.ink(ci, Vector2(r.position.x + 540, y), Players.NAMES[i] + (" (bot)" if Players.is_bot(i) else ""), 50, col.darkened(0.35))
		if series.is_series():
			if main.teamed(): Players.team_sign(ci, Vector2(r.position.x + 790, y), Players.team(i), 26.0)   # the leading team is on top
			art.ink(ci, Vector2(r.position.x + 1090, y), str(series.points[i]), 64)
			if series.gain[i] > 0: art.ink(ci, Vector2(r.position.x + 930, y), "+%d" % series.gain[i], 48, Color("2fa85a"))
	if pick: _draw_offer(ci)
	elif last: Hint.row(ci, Vector2(960, 960), again, main.hint_dev(), 36)
	else:
		var next: String = series.games[series.at + 1]
		Hint.row(ci, Vector2(960, 950), [["ok", "next (%d of %d): %s%s" % [series.at + 2, series.games.size(), art.NAMES.get(next, next), "   DOUBLE POINTS!" if main.series.doubled_next() else ""]]], main.hint_dev(), 42)

func _draw_offer(ci: Node2D) -> void:
	var col: Color = Players.COLORS[main.series.picker]
	var dev: String = Players.roster[main.series.picker].dev
	Hint.row(ci, Vector2(960, 690), [["lr", "%s PICKS THE NEXT TRACK%s" % [Players.NAMES[main.series.picker], " (DOUBLE POINTS!)" if main.series.doubled_next() else ""]], ["ok", "go"]], dev, 34, true, col)
	for k in main.series.offer.size():
		var on: bool = k == offer_sel
		var base := Transform2D([-0.03, 0.02, 0.035][k % 3] if not on else 0.0, Vector2.ONE * (1.05 if on else 0.95), 0.0, Vector2(440 + k * 520, 898))
		art.paper(ci, base, Vector2(470, 310), 1.0 if on else 0.0)
		var pic := Rect2(-191, -143, 382, 243)
		var tex := art.track(main.series.offer[k])
		if tex: ci.draw_texture_rect(tex, pic, false)
		else: ci.draw_rect(pic, Color("dfe6ef"))
		var name: String = art.Tracks.names()[main.series.offer[k]]
		art.ink(ci, Vector2(0, 128), name, art.fit(name, 32, 430))
		ci.draw_set_transform_matrix(Transform2D())
