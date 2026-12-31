extends MenuScreen
## Everybody picks a car. The rules are in lobby.gd.
const STYLE_SAYS = ["Point the stick where you want to go", "Easy, and help when you are behind", "Super easy, hardly ever falls", "Steer yourself, gas and brake"]

func step(dt: float) -> void:
	if main.t < 0.2: return
	match main.lobby.step(dt):
		"back": main.leave_lobby()
		"go":
			if main.lobby.sides: main.go("versus")
			else: main.start(main.pending)

func draw(ci: Node2D) -> void:
	art.ground(ci)
	var solo: bool = main.lobby.solo
	var sides: bool = main.lobby.sides
	var who: Array = main.lobby.team_list()
	art.blocks(ci, Vector2(960, 72), "YOUR CAR" if solo else "WHO PLAYS", 84.0, main.t)
	for i in 1 if solo else 4:
		var r := Rect2(745 if solo else 60 + i * 455, 150, 430, 760)
		var col: Color = Players.COLORS[i]
		if i < main.lobby.joined.size(): _card(ci, r, i, solo, sides, who)
		elif i < main.lobby.total or sides:
			art.sheet(ci, r, Color(art.PAPER, 0.75), col, 5)
			art.box(ci, Rect2(r.position + Vector2(18, 18), Vector2(r.size.x - 36, 270)), col.lightened(0.62), 14)
			art.toy(ci, r.position + Vector2(215, 130 if sides else 153), 3.5 if sides else 4.4, col.lerp(Color("b9bfd0"), 0.45), -0.25, 0, 0, 0.0)
			art.ink(ci, r.position + Vector2(215, 345), "BOT", 60, col.darkened(0.25))
			if sides: _team_band(ci, r, i, who)
			_invite(ci, r.position + Vector2(215, 480))
		else:
			art.box(ci, r, Color(1, 1, 1, 0.35), 18, 4, Color(1, 1, 1, 0.7))
			art.ink(ci, r.get_center(), "EMPTY", 44, Color(art.INK, 0.4))
	if main.lobby.full_t > 0.0 and sides: art.tape(ci, Vector2(960, 960), "THAT TEAM IS FULL: PICK THE OTHER ONE", 38, Color("ff9a9a"))
	else: Hint.row(ci, Vector2(960, 985), [["ud", "line"], ["lr", "change"], ["ok", "ready"], ["back", "back" if main.lobby.joined.size() < 2 else "leave"]], main.hint_dev(), 34)

## Who can still join, and with which button: only devices that are not in yet, each with its own mapping.
func _invite(ci: Node2D, at: Vector2) -> void:
	var free: Array = Players.devices().filter(func(d): return not main.lobby.joined.any(func(j): return j.dev == d))
	if free.is_empty(): return
	art.ink(ci, at, "WANT TO PLAY?", 34)
	var pads := free.filter(func(d): return d.begins_with("pad"))
	var kbs := free.filter(func(d): return d.begins_with("kb"))
	if not pads.is_empty(): Hint.draw(ci, at + Vector2(0, 95), Hint.who(pads), "ok", 92, fmod(main.t, 1.0) > 0.65)
	for k in kbs.size(): Hint.draw(ci, at + Vector2((k - (kbs.size() - 1) * 0.5) * 144, 95 if pads.is_empty() else 205), kbs[k], "ok", 50)

func _team_band(ci: Node2D, r: Rect2, i: int, who: Array) -> void:
	var team: int = who[i]
	var mate := ""
	for q in 4:
		if q != i and who[q] == team: mate = Players.NAMES[q]
	art.box(ci, Rect2(r.position + Vector2(18, 240), Vector2(r.size.x - 36, 50)), Players.TEAM_COL[team], 12)
	Players.team_sign(ci, r.position + Vector2(48, 265), team, 20.0)
	art.ink(ci, r.position + Vector2(r.size.x * 0.5 + 24, 265), "WITH " + mate if mate != "" else Players.TEAM_NAME[team], 30)

func _card(ci: Node2D, r: Rect2, i: int, solo: bool, sides: bool, who: Array) -> void:
	var j: Dictionary = main.lobby.joined[i]
	var col: Color = Players.COLORS[i]
	var mid := r.position.x + r.size.x * 0.5
	art.sheet(ci, r.grow(8.0) if j.ready else r, art.PAPER, Color("35c46a") if j.ready else col, 14 if j.ready else 9)
	art.box(ci, Rect2(r.position + Vector2(18, 18), Vector2(r.size.x - 36, 270)), col.lightened(0.62), 14)
	for k in 3: ci.draw_circle(Vector2(mid, r.position.y + 150), 118.0 - k * 34.0, Color(1, 1, 1, 0.22))
	art.toy(ci, Vector2(mid, r.position.y + (142 if sides else 162) - (14.0 * absf(sin(main.t * 6.0)) if j.ready else 0.0)), 3.3 if sides else 4.1, col, -0.25 + 0.06 * sin(main.t * 3.0 + i), j.model, j.hat, main.t)
	if j.style == 2: Players.tiara(ci, Vector2(mid, r.position.y + 78), 1.7)
	art.ink(ci, Vector2(mid - 105, r.position.y + 42), {"kb1": "ARROWS", "kb2": "WASD"}.get(j.dev, Players.dev_name(j.dev)), 28, col.darkened(0.45))
	var w := int(Opt.wins.get(Players.NAMES[i], 0))
	if w > 0 and Opt.on("records"):
		Podium._trophy(ci, r.position + Vector2(352, 48), 0.26)
		art.ink(ci, r.position + Vector2(390, 48), str(w), 28)
	if sides: _team_band(ci, r, i, who)
	var feel: String = CarModels.FEEL[CarModels.LIST[j.model][0]][5]
	var rows := [["COLOUR", Players.NAMES[i]], ["CAR" + ("  (%s)" % feel if Opt.on("handling") else ""), CarModels.LIST[j.model][1] if Opt.on("models") else "(car models are off)"],
		["HAT", Hats.LIST[j.hat] if Opt.on("hats") else "(hats are off)"], ["DRIVING", Lobby.STYLES[j.style]], ["TEAM", Players.TEAM_NAME[who[i]]] if sides else ["OTHER CARS", "%d BOTS" % (main.lobby.total - main.lobby.joined.size())]]
	for k in 4 if solo else 5:
		var on: bool = int(j.row) == k and not j.ready
		var b := Rect2(r.position.x + 20, r.position.y + 298 + k * 73, r.size.x - 40, 69)
		var c := art.line(ci, b, on)
		art.ink(ci, Vector2(mid, b.position.y + 17), rows[k][0], 19, Color(c, 0.75))
		if k == 0:   # all colours, so one sees what comes next
			for q in Players.PALETTE.size():
				var p := Vector2(mid + (q - 4.5) * 31.0, b.position.y + 46)
				var mine: bool = q == j.color
				ci.draw_circle(p, 16.0 if mine else 10.0, c)
				ci.draw_circle(p, 12.5 if mine else 8.5, Color(Players.PALETTE[q][1]))
		else:
			art.ink(ci, Vector2(mid, b.position.y + 46), rows[k][1], art.fit(rows[k][1], 33, 300), c)
			if on: art.side_arrows(ci, b, main.t)
	if j.ready:
		ci.draw_set_transform(Vector2(mid, r.position.y + 712), -0.05)
		art.box(ci, Rect2(-150, -36, 300, 72), Color("35c46a"), 16, 5, Color.WHITE)
		art.ink(ci, Vector2.ZERO, "READY!", 50, Color.WHITE)
		ci.draw_set_transform(Vector2.ZERO)
	elif int(j.row) == Lobby.STYLE: art.ink(ci, Vector2(mid, r.position.y + 712), STYLE_SAYS[j.style], art.fit(STYLE_SAYS[j.style], 26, 390))
	else: Hint.row(ci, Vector2(mid, r.position.y + 712), [["ok", "ready?"]], j.dev, 36, false, art.INK)
