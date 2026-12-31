extends "res://menu_art.gd"
## All other screens, on the same breakfast table: setup, cars, extras, controllers, pause, update, results. Only drawing.
const INK = Color("2a2350")
const PAPER = Color("fffdf6")
const PINK = Color("ff3f92")
const STYLE = ["EASY", "LUCKY CHARM", "PRINCESS", "PRO"]
const STYLE_SAYS = ["Point the stick where you want to go", "Easy, and help when you are behind", "Super easy, hardly ever falls", "Steer yourself, gas and brake"]

func sheet(ci: Node2D, r: Rect2, col := PAPER, border := Color.TRANSPARENT, bw := 0) -> void:
	_box(ci, Rect2(r.position + Vector2(7, 11), r.size), Color(0.1, 0.1, 0.25, 0.28), 18)
	_box(ci, r, col, 18, bw, border)

## A line one can stand on: pink when chosen.
func _line(ci: Node2D, r: Rect2, on: bool) -> Color:
	if on: _box(ci, r, PINK, int(minf(18.0, r.size.y * 0.3)), 3, Color.WHITE)
	return Color.WHITE if on else INK

func _side_arrows(ci: Node2D, r: Rect2, t: float, s := 13.0) -> void:
	for d in [-1.0, 1.0]:
		var p := Vector2(r.get_center().x + d * (r.size.x * 0.5 - s * 1.9 + 2.0 * sin(t * 6.0)), r.get_center().y)
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(d * s, 0), p + Vector2(-d * s * 0.6, -s), p + Vector2(-d * s * 0.6, s)]), Color.WHITE)

func _fit(s: String, size: int, room: float) -> int:
	var w := ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	return size if w <= room else int(size * room / w)

func _toy(ci: Node2D, p: Vector2, s: float, col: Color, ang: float, model: int, hat: int, t: float) -> void:
	ci.draw_set_transform(p, ang, Vector2(s, s))
	if Opt.on("models"): CarModels.shadow(ci, model)
	CarModels.draw(ci, model if Opt.on("models") else 0, col, t)
	if Opt.on("hats"): Hats.draw(ci, hat, col, t)
	ci.draw_set_transform(Vector2.ZERO)

# ---------------------------------------------------------------- setup
func draw_setup(ci: Node2D, m: Node) -> void:
	_ground(ci)
	var id: String = m.pending
	blocks(ci, Vector2(960, 80), {"gp": "GRAND PRIX", "mix": "MIX"}.get(id, NAMES.get(id, id)), 92.0, m.t)
	if MODES.any(func(q): return q[0] == id): race_photo(ci, m, id, Vector2(480, 500), 0.8, false)
	else: _photo(ci, id, Vector2(480, 500), 0, true, m.t, 1.5)
	var qs: Array = Opt.SETUP[id]
	var h := 165.0
	var y := 500.0 - qs.size() * h * 0.5
	for k in qs.size():
		var on: bool = k == m.setup_row
		var r := Rect2(930, y + k * h, 890, h - 22).grow(6 if on else 0)
		sheet(ci, r, PINK if on else PAPER, Color.WHITE if on else INK, 5)
		var col := Color.WHITE if on else INK
		var at: int = Opt.pick(id, qs[k])
		ink(ci, r.get_center() + Vector2(0, -44), qs[k][1], 28, Color(col, 0.8))
		ink(ci, r.get_center() + Vector2(0, 4), qs[k][2][at], _fit(qs[k][2][at], 48, 720), col)
		for q in qs[k][2].size():   # how many answers there are, and which one this is
			ci.draw_circle(r.get_center() + Vector2((q - (qs[k][2].size() - 1) * 0.5) * 26, 50), 7.0 if q == at else 4.5, col if q == at else Color(col, 0.4))
		if on: _side_arrows(ci, r, m.t, 22.0)
	Hint.row(ci, Vector2(960, 985), [["ok", "on to the cars"], ["ud", "question"], ["lr", "answer"], ["back", "back"]], m.hint_dev(), 34)

# ---------------------------------------------------------------- cars
func draw_lobby(ci: Node2D, m: Node) -> void:
	_ground(ci)
	var solo: bool = m.pending == "practice"
	var sides: bool = m.teamed()
	var who: Array = m.team_list()
	blocks(ci, Vector2(960, 72), "YOUR CAR" if solo else "WHO PLAYS", 84.0, m.t)
	for i in 1 if solo else 4:
		var r := Rect2(745 if solo else 60 + i * 455, 150, 430, 760)
		var col: Color = Players.COLORS[i]
		if i < m.joined.size(): _player_card(ci, m, r, i, solo, sides, who)
		elif i < m.total or sides:
			sheet(ci, r, Color(PAPER, 0.75), col, 5)
			_box(ci, Rect2(r.position + Vector2(18, 18), Vector2(r.size.x - 36, 270)), col.lightened(0.62), 14)
			_toy(ci, r.position + Vector2(215, 130 if sides else 153), 3.5 if sides else 4.4, col.lerp(Color("b9bfd0"), 0.45), -0.25, 0, 0, 0.0)
			ink(ci, r.position + Vector2(215, 345), "BOT", 60, col.darkened(0.25))
			if sides: _team_band(ci, r, i, who)
			ink(ci, r.position + Vector2(215, 480), "WANT TO PLAY?", 34)
			var x := r.position.x + 215
			Hint.draw(ci, Vector2(x, r.position.y + 575), "pad?", "ok", 92, fmod(m.t, 1.0) > 0.65)
			Hint.draw(ci, Vector2(x - 72, r.position.y + 685), "kb1", "ok", 50)
			Hint.draw(ci, Vector2(x + 72, r.position.y + 685), "kb2", "ok", 50)
		else:
			_box(ci, r, Color(1, 1, 1, 0.35), 18, 4, Color(1, 1, 1, 0.7))
			ink(ci, r.get_center(), "EMPTY", 44, Color(INK, 0.4))
	if m.full_t > 0.0 and sides: tape(ci, Vector2(960, 960), "THAT TEAM IS FULL: PICK THE OTHER ONE", 38, Color("ff9a9a"))
	else: Hint.row(ci, Vector2(960, 985), [["ud", "line"], ["lr", "change"], ["ok", "ready"], ["back", "back" if m.joined.size() < 2 else "leave"]], m.hint_dev(), 34)

func _team_band(ci: Node2D, r: Rect2, i: int, who: Array) -> void:
	var team: int = who[i]
	var mate := ""
	for q in 4:
		if q != i and who[q] == team: mate = Players.NAMES[q]
	_box(ci, Rect2(r.position + Vector2(18, 240), Vector2(r.size.x - 36, 50)), Players.TEAM_COL[team], 12)
	Players.team_sign(ci, r.position + Vector2(48, 265), team, 20.0)
	ink(ci, r.position + Vector2(r.size.x * 0.5 + 24, 265), "WITH " + mate if mate != "" else Players.TEAM_NAME[team], 30)

## Before a 2 v 2 starts: both couples.
func draw_versus(ci: Node2D, m: Node) -> void:
	_ground(ci)
	blocks(ci, Vector2(960, 80), "2 AGAINST 2", 88.0, m.t)
	for k in 2:
		var slide := pow(1.0 - clampf(m.t * 2.5, 0.0, 1.0), 2.0) * (-900.0 if k == 0 else 900.0)
		var r := Rect2(90 + k * 930 + slide, 190, 810, 640)
		sheet(ci, r, PAPER, Players.TEAM_COL[k], 14)
		_box(ci, Rect2(r.position + Vector2(24, 24), Vector2(762, 104)), Players.TEAM_COL[k], 14)
		Players.team_sign(ci, r.position + Vector2(90, 76), k, 40.0)
		ink(ci, r.position + Vector2(430, 76), Players.TEAM_NAME[k], 58)
		var two := range(Players.roster.size()).filter(func(i): return Players.team(i) == k)
		for q in two.size():
			var i: int = two[q]
			var c := r.position + Vector2(215 + q * 380, 330)
			var col: Color = Players.COLORS[i]
			_box(ci, Rect2(c - Vector2(165, 170), Vector2(330, 330)), col.lightened(0.62), 16)
			_toy(ci, c, 4.4, col, -0.25 + 0.1 * sin(m.t * 4.0 + i), int(Players.roster[i].get("model", 0)), Hats.of(i), m.t)
			ink(ci, c + Vector2(0, 205), Players.NAMES[i], 50, col.darkened(0.3))
			ink(ci, c + Vector2(0, 258), "BOT" if Players.is_bot(i) else {"kb1": "ARROWS", "kb2": "WASD"}.get(Players.roster[i].dev, Players.dev_name(Players.roster[i].dev)), 32)
		ink(ci, r.position + Vector2(405, 330), "+", 60)
	Hint.row(ci, Vector2(960, 940), [["ok", "start"]], m.hint_dev(), 42)

func _player_card(ci: Node2D, m: Node, r: Rect2, i: int, solo: bool, sides: bool, who: Array) -> void:
	var j: Dictionary = m.joined[i]
	var col: Color = Players.COLORS[i]
	var mid := r.position.x + r.size.x * 0.5
	sheet(ci, r.grow(8.0) if j.ready else r, PAPER, Color("35c46a") if j.ready else col, 14 if j.ready else 9)
	_box(ci, Rect2(r.position + Vector2(18, 18), Vector2(r.size.x - 36, 270)), col.lightened(0.62), 14)
	for k in 3: ci.draw_circle(Vector2(mid, r.position.y + 150), 118.0 - k * 34.0, Color(1, 1, 1, 0.22))
	_toy(ci, Vector2(mid, r.position.y + (142 if sides else 162) - (14.0 * absf(sin(m.t * 6.0)) if j.ready else 0.0)), 3.3 if sides else 4.1, col, -0.25 + 0.06 * sin(m.t * 3.0 + i), j.model, j.hat, m.t)
	if j.princess: Players.tiara(ci, Vector2(mid, r.position.y + 78), 1.7)
	ink(ci, Vector2(mid - 105, r.position.y + 42), {"kb1": "ARROWS", "kb2": "WASD"}.get(j.dev, Players.dev_name(j.dev)), 28, col.darkened(0.45))
	var w := int(Opt.wins.get(Players.NAMES[i], 0))
	if w > 0 and Opt.on("records"):
		Podium._trophy(ci, r.position + Vector2(352, 48), 0.26)
		ink(ci, r.position + Vector2(390, 48), str(w), 28)
	if sides: _team_band(ci, r, i, who)
	var style := 3 if j.classic else 2 if j.princess else 1 if j.charm else 0
	var feel: String = CarModels.FEEL[CarModels.LIST[j.model][0]][5]
	var rows := [["COLOUR", Players.NAMES[i]], ["CAR" + ("  (%s)" % feel if Opt.on("handling") else ""), CarModels.LIST[j.model][1] if Opt.on("models") else "(car models are off)"],
		["HAT", Hats.LIST[j.hat] if Opt.on("hats") else "(hats are off)"], ["DRIVING", STYLE[style]], ["TEAM", Players.TEAM_NAME[who[i]]] if sides else ["OTHER CARS", "%d BOTS" % (m.total - m.joined.size())]]
	for k in 4 if solo else 5:
		var on: bool = int(j.row) == k and not j.ready
		var b := Rect2(r.position.x + 20, r.position.y + 298 + k * 73, r.size.x - 40, 69)
		var c := _line(ci, b, on)
		ink(ci, Vector2(mid, b.position.y + 17), rows[k][0], 19, Color(c, 0.75))
		if k == 0:   # all colours, so one sees what comes next
			for q in Players.PALETTE.size():
				var p := Vector2(mid + (q - 4.5) * 31.0, b.position.y + 46)
				var mine: bool = q == j.color
				ci.draw_circle(p, 16.0 if mine else 10.0, c)
				ci.draw_circle(p, 12.5 if mine else 8.5, Color(Players.PALETTE[q][1]))
		else:
			ink(ci, Vector2(mid, b.position.y + 46), rows[k][1], _fit(rows[k][1], 33, 300), c)
			if on: _side_arrows(ci, b, m.t)
	if j.ready:
		ci.draw_set_transform(Vector2(mid, r.position.y + 712), -0.05)
		_box(ci, Rect2(-150, -36, 300, 72), Color("35c46a"), 16, 5, Color.WHITE)
		ink(ci, Vector2.ZERO, "READY!", 50, Color.WHITE)
		ci.draw_set_transform(Vector2.ZERO)
	elif int(j.row) == 3: ink(ci, Vector2(mid, r.position.y + 712), STYLE_SAYS[style], _fit(STYLE_SAYS[style], 26, 390))
	else: Hint.row(ci, Vector2(mid, r.position.y + 712), [["ok", "ready?"]], j.dev, 36, false, INK)

# ---------------------------------------------------------------- extras
func draw_extras(ci: Node2D, m: Node) -> void:
	_ground(ci)
	blocks(ci, Vector2(960, 72), "EXTRAS", 84.0, m.t)
	for g in Opt.GROUPS.size():
		var r := Rect2(40 + g * 464, 145, 448, 730)
		sheet(ci, r, PAPER, INK, 4)
		ink(ci, r.position + Vector2(224, 40), Opt.GROUPS[g][0], 32, PINK)
		for k in Opt.GROUPS[g][1].size():
			var d: Array = Opt.def(Opt.GROUPS[g][1][k])
			var here: bool = g == m.extra_col and k == m.extra_row
			var b := Rect2(r.position + Vector2(10, 74 + k * 71), Vector2(428, 65))
			var c := _line(ci, b, here)
			var on: bool = Opt.on(d[0])
			ink(ci, Vector2(b.position.x + 166, b.get_center().y), d[1], _fit(d[1], 28, 300), c if on or here else Color(INK, 0.45))
			var s := Rect2(b.end.x - 98, b.get_center().y - 21, 82, 42)
			_box(ci, s, Color("35c46a") if on else Color("b9bfd0"), 21, 3, Color.WHITE)
			ci.draw_circle(Vector2(s.end.x - 21 if on else s.position.x + 21, s.get_center().y), 15.0, Color.WHITE)
	var id: String = m.extra_id()
	tape(ci, Vector2(960, 925), Opt.def(id)[2], 34, Color("ffe66b"))
	Hint.row(ci, Vector2(960, 1015), [["move", "choose"], ["ok", "on or off"], ["back", "back"]], m.hint_dev(), 32)

# ---------------------------------------------------------------- controllers
func _pad_picture(ci: Node2D, mid: Vector2, dev: String) -> void:
	var down: Array = Players.down_now(dev)
	var body := Color("4b4680")
	for s in [-1.0, 1.0]:
		ci.draw_circle(mid + Vector2(s * 112, 34), 48.0, body)
		_box(ci, Rect2(mid + Vector2(s * 104 - 44, -74), Vector2(88, 34)), Color("ffc928") if down.has(9 if s < 0 else 10) or down.has(104 if s < 0 else 105) else Color("7d79a8"), 14)
	_box(ci, Rect2(mid + Vector2(-152, -58), Vector2(304, 104)), body, 46)
	var dir: Vector2 = Players.get_state(dev).dir
	ci.draw_circle(mid + Vector2(-92, -8), 32.0, INK)
	ci.draw_circle(mid + Vector2(-92, -8) + dir * 12.0, 21.0, Color.WHITE if dir != Vector2.ZERO else Color("b9bfd0"))
	for q in [[4, -22.0], [6, 22.0]]: ci.draw_circle(mid + Vector2(q[1], -14), 9.0, Color("ffc928") if down.has(q[0]) else Color("b9bfd0"))
	var lit := {}
	for what in ["alt", "back", "ok"]: lit[Players.keys[dev][what]] = Color("8fd8ff") if what == "alt" else Hint.LIT[what]
	Hint.diamond(ci, mid + Vector2(92, -8), 92.0, lit, down)

func draw_pads(ci: Node2D, m: Node) -> void:
	_ground(ci)
	blocks(ci, Vector2(960, 72), "CONTROLLERS", 84.0, m.t)
	var con: RefCounted = m.controllers
	var pads := Players.devices().filter(func(d): return d.begins_with("pad"))
	if pads.is_empty(): tape(ci, Vector2(960, 520), "NO CONTROLLER CONNECTED", 56, Color("ff9a9a"))
	var n := mini(pads.size(), 4)
	for k in n:
		var dev: String = pads[k]
		if not con.cards.has(dev): continue
		var c: Dictionary = con.cards[dev]
		var r := Rect2(960 + (k - n * 0.5) * 464 + 8, 145, 448, 790)
		var mid := r.get_center().x
		sheet(ci, r, PAPER, Color("35c46a") if c.wait > 0.0 else INK, 8 if c.wait > 0.0 else 4)
		ink(ci, Vector2(mid, 178), Players.dev_name(dev), 34, PINK)
		_pad_picture(ci, Vector2(mid, 290), dev)
		ci.draw_circle(Vector2(mid - 78, 402), 10, Hint.LIT.ok)
		ink(ci, Vector2(mid - 40, 402), "OK", 24)
		ci.draw_circle(Vector2(mid + 28, 402), 10, Hint.LIT.back)
		ink(ci, Vector2(mid + 78, 402), "BACK", 24)
		for q in con.ROWS.size():
			var id: String = con.ROWS[q][0]
			var b := Rect2(r.position.x + 12, 426 + q * 55, r.size.x - 24, 52)
			var bound: bool = Players.keys[dev].has(id)
			var lit: bool = bound and Players.is_down(dev, id)
			var col := _line(ci, b, q == c.row)
			if lit and q != c.row: _box(ci, b, Color("bdf0cf"), 14)
			if not bound:
				ink(ci, b.get_center(), con.ROWS[q][1], 28, col)
			elif q == c.row and c.wait > 0.0: ink(ci, b.get_center(), "PRESS THE NEW BUTTON  %d" % ceili(c.wait), 27, col)
			else:
				ink(ci, Vector2(b.position.x + 168, b.get_center().y), con.ROWS[q][1], _fit(con.ROWS[q][1], 26, 290), col)
				Hint.draw(ci, Vector2(b.end.x - 58, b.get_center().y), dev, id, 46, lit)
	tape(ci, Vector2(960, 1015), "Everybody on their own card.  Up/Down: line      Right: change      Finished: DONE", 30)

# ---------------------------------------------------------------- pause
func draw_pause(ci: Node2D, m: Node) -> void:
	ci.draw_rect(Rect2(0, 0, 1920, 1080), Color(0.08, 0.06, 0.16, 0.6))
	var guide: bool = m.game_id == "racers"
	var r := Rect2(140, 40, 1640, 1000) if guide else Rect2(360, 220, 1200, 640)
	sheet(ci, r, PAPER, INK, 6)
	var top := r.position.y
	blocks(ci, Vector2(960, top + 90), "PAUSED", 96.0, m.ticks())
	Hint.row(ci, Vector2(960, top + 205), [["ok", "go on"], ["back", "quit to the menu"]], Hint.who(Players.devices()), 44, false, INK)
	if guide:
		var presents = load("res://games/presents.gd")   # not at the start: it brings the whole race with it
		var k := 0
		for id: String in presents.ITEMS:
			var p := Vector2(235 + (k % 3) * 520, 380 + (k / 3) * 165)
			ci.draw_circle(p, 41.0, Color("e4e9f5"))
			presents.icon(ci, id, p, 1.8)
			ci.draw_set_transform(Vector2.ZERO)
			ci.draw_string(ThemeDB.fallback_font, p + Vector2(56, -3), presents.ITEMS[id][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 32, PINK)
			ci.draw_string(ThemeDB.fallback_font, p + Vector2(56, 28), presents.ITEMS[id][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, INK)
			k += 1
	var dev := Hint.who(Players.devices())
	for q in 2:
		var id: String = ["Music", "Effects"][q]
		var y := r.end.y - 62.0 if guide else r.end.y - 230.0 + q * 100.0
		var x := 260.0 + q * 740.0 if guide else 600.0
		Hint.draw(ci, Vector2(x, y), dev, ["lr", "ud"][q], 58)
		ink(ci, Vector2(x + 115, y), id.to_upper(), 32)
		for v in 10: ci.draw_rect(Rect2(x + 215 + v * 34, y + 14 - v * 2.4 - 14, 26, 20 + v * 2.4), Color("35c46a") if v < Opt.volume[id] else Color("d5daE8"))

# ---------------------------------------------------------------- update
func draw_update(ci: Node2D, m: Node) -> void:
	_ground(ci)
	var p: Array = m.update_page()
	blocks(ci, Vector2(960, 80), "TINY RACERS", 84.0, m.t)
	sheet(ci, Rect2(250, 170, 1420, 750), PAPER, INK, 5)
	ink(ci, Vector2(960, 255), p[0], _fit(p[0], 72, 1300), PINK)
	for k in p[1].size(): ink(ci, Vector2(960, 350 + k * 58), p[1][k], _fit(p[1][k], 36, 1340))
	for k in p[2].size():
		var on: bool = k == m.update_sel
		var r := Rect2(520, 480 + k * 135, 880, 112).grow(6 if on else 0)
		sheet(ci, r, PINK if on else Color("e4e9f5"), Color.WHITE if on else INK, 4)
		ink(ci, r.get_center(), p[2][k][0], 46, Color.WHITE if on else INK)
	Hint.row(ci, Vector2(960, 990), [["ud", "choose"], ["ok", "OK"], ["back", str(p[2][-1][0]).to_lower()]], m.hint_dev(), 34)

# ---------------------------------------------------------------- results
func draw_result(ci: Node2D, m: Node) -> void:
	var series: Match = m.series
	var order := series.standings()
	var last: bool = m.finished()
	var win := series.winner()
	var team: bool = m.teamed() and (m.game_id != "bombtag" or last)
	var champ: String = Players.TEAM_NAME[Players.team(win)] if team else Players.NAMES[win]
	var again := [["ok", "PLAY AGAIN"], ["start", "change rules or teams"], ["back", "menu"]]
	if last and Opt.on("podium"):
		Podium.draw(ci, order, m.t, champ + (" WINS THE GRAND PRIX!" if series.kind == "gp" else " WINS!"))
		if series.is_series() and m.t > 2.0:
			for k in order.size(): Minigame.text(ci, Vector2([960, 600, 1320, 1690][k], 990), "%d points" % series.points[order[k]], 25)
		if m.t > 1.0: Hint.row(ci, Vector2(960, 1043), again, m.hint_dev(), 28)
		return
	_ground(ci)
	var pick: bool = m.choosing()
	var head: String = champ + (" WINS!" if last else " WINS RACE %d!" % (series.at + 1) if series.kind == "gp" else " TAKES " + NAMES.get(m.game_id, "IT") + "!")
	tape(ci, Vector2(960, 90), head, _fit(head, 84, 1500), Players.COLORS[win])
	var h := 118.0 if pick else 165.0
	for k in order.size():
		var i: int = order[k]
		var slide := clampf(m.t * 3.0 - k * 0.3, 0.0, 1.0)
		var col: Color = Players.COLORS[i]
		var r := Rect2(360 + (1.0 - slide) * 1700.0, (180 if pick else 200) + k * h, 1200, h - 16)
		sheet(ci, r, PAPER, col, 8)
		var y := r.get_center().y
		_box(ci, Rect2(r.position, Vector2(110, r.size.y)), col, 18)
		ink(ci, Vector2(r.position.x + 55, y), str(k + 1), 64, Color.WHITE)
		_toy(ci, Vector2(r.position.x + 215, y), 2.2, col, sin(m.t * 8.0) * 0.2 if k == 0 else 0.0, Players.roster[i].get("model", 0), Hats.of(i), m.t)
		ink(ci, Vector2(r.position.x + 540, y), Players.NAMES[i] + (" (bot)" if Players.is_bot(i) else ""), 50, col.darkened(0.35))
		if series.is_series():
			if m.teamed(): Players.team_sign(ci, Vector2(r.position.x + 790, y), Players.team(i), 26.0)   # the leading team is on top
			ink(ci, Vector2(r.position.x + 1090, y), str(series.points[i]), 64)
			if series.gain[i] > 0: ink(ci, Vector2(r.position.x + 930, y), "+%d" % series.gain[i], 48, Color("2fa85a"))
	if pick: _draw_offer(ci, m)
	elif last: Hint.row(ci, Vector2(960, 960), again, m.hint_dev(), 36)
	else:
		var next: String = series.games[series.at + 1]
		Hint.row(ci, Vector2(960, 950), [["ok", "next (%d of %d): %s%s" % [series.at + 2, series.games.size(), NAMES.get(next, next), "   DOUBLE POINTS!" if m.series.doubled_next() else ""]]], m.hint_dev(), 42)

func _draw_offer(ci: Node2D, m: Node) -> void:
	var col: Color = Players.COLORS[m.series.picker]
	var dev: String = Players.roster[m.series.picker].dev
	Hint.row(ci, Vector2(960, 690), [["lr", "%s PICKS THE NEXT TRACK%s" % [Players.NAMES[m.series.picker], " (DOUBLE POINTS!)" if m.series.doubled_next() else ""]], ["ok", "go"]], dev, 34, true, col)
	for k in m.series.offer.size():
		var on: bool = k == m.offer_sel
		var base := Transform2D([-0.03, 0.02, 0.035][k % 3] if not on else 0.0, Vector2.ONE * (1.05 if on else 0.95), 0.0, Vector2(440 + k * 520, 898))
		_paper(ci, base, Vector2(470, 310), 1.0 if on else 0.0)
		var pic := Rect2(-191, -143, 382, 243)
		var tex := track(m.series.offer[k])
		if tex: ci.draw_texture_rect(tex, pic, false)
		else: ci.draw_rect(pic, Color("dfe6ef"))
		var name: String = Tracks.names()[m.series.offer[k]]
		ink(ci, Vector2(0, 128), name, _fit(name, 32, 430))
		ci.draw_set_transform_matrix(Transform2D())
